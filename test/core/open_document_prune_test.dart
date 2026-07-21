import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/backup_policy.dart';
import 'package:mamasync/core/open_document.dart';

Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  test('commitBytes prunes automatically once today is over the limit', () async {
    final tempDir = await Directory.systemTemp.createTemp('mamasync_prune_');
    final packagePath = Directory('${tempDir.path}/Agenda.xlsx.mms');

    final doc = await OpenDocument.create(
      packagePath,
      originalExtension: 'xlsx',
      initialContent: _bytes('v0'),
      author: 'pau',
      device: 'MacBook',
    );

    await doc.backupPolicyStore.save(
      const BackupPolicy(
        enabled: true,
        maxVersionsToday: 3,
        dailyRetentionDays: 7,
        weeklyRetentionDays: 30,
      ),
    );

    var parent = (await doc.loadGraph()).heads.single.commitId;
    for (var i = 1; i <= 6; i++) {
      final commit = await doc.commitBytes(
        _bytes('v$i'),
        parentCommitIds: [parent],
        author: 'pau',
        device: 'MacBook',
      );
      parent = commit.commitId;
    }

    final graph = await doc.loadGraph();
    expect(
      graph.commits.length,
      7,
      reason: 'commit metadata is never deleted, so the graph stays connected',
    );
    expect(
      graph.heads.single.commitId,
      parent,
      reason:
          'deleting an intermediate commit must never orphan an earlier one '
          'into looking like a second head',
    );
    expect(
      graph.ancestorsOf(parent).length,
      6,
      reason:
          'the full lineage is still traceable even though most content is gone',
    );

    // Only the content (the object) is pruned, down to the configured limit.
    var survivingObjects = 0;
    for (final commit in graph.commits) {
      if (await doc.objectStore.exists(commit.commitId)) {
        survivingObjects++;
      }
    }
    expect(survivingObjects, 3);
    expect(
      await doc.objectStore.exists(parent),
      isTrue,
      reason: 'the head keeps its content',
    );

    await tempDir.delete(recursive: true);
  });

  test('a disabled policy keeps every version', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'mamasync_prune_off_',
    );
    final packagePath = Directory('${tempDir.path}/Agenda.xlsx.mms');

    final doc = await OpenDocument.create(
      packagePath,
      originalExtension: 'xlsx',
      initialContent: _bytes('v0'),
      author: 'pau',
      device: 'MacBook',
    );
    await doc.backupPolicyStore.save(
      const BackupPolicy(
        enabled: false,
        maxVersionsToday: 1,
        dailyRetentionDays: 7,
        weeklyRetentionDays: 30,
      ),
    );

    var parent = (await doc.loadGraph()).heads.single.commitId;
    for (var i = 1; i <= 5; i++) {
      final commit = await doc.commitBytes(
        _bytes('v$i'),
        parentCommitIds: [parent],
        author: 'pau',
        device: 'MacBook',
      );
      parent = commit.commitId;
    }

    final graph = await doc.loadGraph();
    expect(graph.commits.length, 6);
    for (final commit in graph.commits) {
      expect(await doc.objectStore.exists(commit.commitId), isTrue);
    }

    await tempDir.delete(recursive: true);
  });
}
