import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/open_document.dart';
import 'package:mamasync/core/workspace.dart';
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

  test('workspace commits a stable save once the file settles', () async {
    final tempDir = await Directory.systemTemp.createTemp('mamasync_ws_smoke_');
    PathProviderPlatform.instance = _FakePathProvider(
      '${tempDir.path}/support',
    );

    final packagePath = Directory('${tempDir.path}/Agenda.xlsx.mms');
    final doc = await OpenDocument.create(
      packagePath,
      originalExtension: 'xlsx',
      initialContent: Uint8List.fromList(utf8.encode('v1')),
      author: 'pau',
      device: 'MacBook',
    );

    final workspace = await Workspace.openFor(doc);
    expect(await workspace.file.readAsString(), 'v1');

    // Simulate an app that saves atomically: delete then recreate.
    await workspace.file.delete();
    await Future.delayed(const Duration(milliseconds: 200));
    await workspace.file.writeAsString('v2');

    // Should not have committed yet: debounce window hasn't elapsed.
    await Future.delayed(const Duration(milliseconds: 500));
    var graph = await doc.loadGraph();
    expect(graph.heads.single.hash, isNot(contains('v2')));

    // After the full debounce window, the stable save should be committed.
    await Future.delayed(const Duration(seconds: 1));
    graph = await doc.loadGraph();
    final headBytes = await doc.objectStore.read(graph.heads.single.commitId);
    expect(utf8.decode(headBytes), 'v2');

    await workspace.dispose();
    await tempDir.delete(recursive: true);
  });

  test(
    'dispose flushes a save still mid-debounce instead of dropping it',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'mamasync_ws_dispose_',
      );
      PathProviderPlatform.instance = _FakePathProvider(
        '${tempDir.path}/support',
      );

      final packagePath = Directory('${tempDir.path}/Agenda.xlsx.mms');
      final doc = await OpenDocument.create(
        packagePath,
        originalExtension: 'xlsx',
        initialContent: Uint8List.fromList(utf8.encode('v1')),
        author: 'pau',
        device: 'MacBook',
      );

      final workspace = await Workspace.openFor(doc);
      await workspace.file.writeAsString('v2');

      // Give the watcher a moment to see the write and arm the debounce, but
      // dispose well before the 1s debounce window would fire on its own.
      await Future.delayed(const Duration(milliseconds: 200));
      await workspace.dispose();

      final graph = await doc.loadGraph();
      final headBytes = await doc.objectStore.read(graph.heads.single.commitId);
      expect(utf8.decode(headBytes), 'v2');

      await tempDir.delete(recursive: true);
    },
  );
}
