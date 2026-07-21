import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/backup_policy.dart';
import 'package:mamasync/core/document_session_manager.dart';
import 'package:mamasync/core/open_document.dart';
import 'package:mamasync/core/protection_service.dart';
import 'package:mamasync/core/shell_metadata.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.supportPath);
  final String supportPath;

  @override
  Future<String?> getApplicationSupportPath() async => supportPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('protect, recover, open read-only and unprotect round-trip', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'mamasync_protection_smoke_',
    );
    PathProviderPlatform.instance = _FakePathProvider(
      '${tempDir.path}/support',
    );

    final service = ProtectionService(DocumentSessionManager());

    // 1. protect
    final originalFile = File('${tempDir.path}/Agenda.xlsx');
    await originalFile.writeAsString('v1');

    final packagePath = await service.protect(originalFile);
    expect(
      await originalFile.exists(),
      isFalse,
      reason: 'original file should be removed',
    );
    expect(await File('${packagePath.path}/document.json').exists(), isTrue);
    expect(
      await File('${packagePath.path}/${ShellMetadata.fileName}').exists(),
      isTrue,
    );
    expect(
      await packagePath
          .list()
          .where((entry) => entry.path.toLowerCase().endsWith('.ico'))
          .isEmpty,
      isTrue,
    );

    var document = await OpenDocument.open(packagePath);
    var graph = await document.loadGraph();
    expect(graph.heads.single.isRoot, isTrue);
    final rootCommitId = graph.heads.single.commitId;

    // A second, later save.
    await document.commitBytes(
      utf8.encoder.convert('v2'),
      parentCommitIds: [rootCommitId],
      author: 'pau',
      device: 'MacBook',
    );

    // 2. list versions, newest first
    final versions = await service.listVersions(document);
    expect(versions.length, 2);
    expect(versions.first.parentCommitIds, [rootCommitId]);

    // 3. recover the root version: appends a new commit, old ones untouched
    final recovered = await service.recoverVersion(document, rootCommitId);
    graph = await document.loadGraph();
    expect(graph.commits.length, 3);
    expect(graph.heads.single.commitId, recovered.commitId);
    final recoveredBytes = await document.objectStore.read(recovered.commitId);
    expect(utf8.decode(recoveredBytes), 'v1');

    // 4. unprotect: keeps only the head content, deletes the package
    final restoredFile = await service.unprotect(packagePath);
    expect(await restoredFile.readAsString(), 'v1');
    expect(await packagePath.exists(), isFalse);

    await tempDir.delete(recursive: true);
  });

  test(
    'listVersions hides versions whose content backup pruning discarded',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'mamasync_prune_versions_',
      );
      PathProviderPlatform.instance = _FakePathProvider(
        '${tempDir.path}/support',
      );

      final service = ProtectionService(DocumentSessionManager());
      final originalFile = File('${tempDir.path}/Agenda.xlsx');
      await originalFile.writeAsString('v0');

      final packagePath = await service.protect(originalFile);
      final document = await OpenDocument.open(packagePath);
      await document.backupPolicyStore.save(
        const BackupPolicy(
          enabled: true,
          maxVersionsToday: 2,
          dailyRetentionDays: 7,
          weeklyRetentionDays: 30,
        ),
      );

      var parent = (await document.loadGraph()).heads.single.commitId;
      for (var i = 1; i <= 4; i++) {
        final commit = await document.commitBytes(
          utf8.encode('v$i'),
          parentCommitIds: [parent],
          author: 'pau',
          device: 'MacBook',
        );
        parent = commit.commitId;
      }

      final versions = await service.listVersions(document);
      expect(
        versions.length,
        2,
        reason: 'only the content that survived pruning is listed',
      );
      expect(
        versions.first.commitId,
        parent,
        reason: 'the current version is always listed',
      );

      await tempDir.delete(recursive: true);
    },
  );
}
