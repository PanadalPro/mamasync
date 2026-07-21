import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/shell_metadata.dart';

void main() {
  test('creates immutable metadata for a machine-local Windows icon', () async {
    const documentId = '019f7f21-eb4b-7620-8894-83cea4ed66ef';
    final tempDirectory = await Directory.systemTemp.createTemp(
      'mamasync-shell-',
    );
    addTearDown(() => tempDirectory.delete(recursive: true));

    await ShellMetadata.createFor(tempDirectory, documentId: documentId);

    final file = File('${tempDirectory.path}/${ShellMetadata.fileName}');
    final bytes = await file.readAsBytes();
    expect(bytes.take(2), [0xFF, 0xFE]);

    final codeUnits = <int>[
      for (var index = 2; index < bytes.length; index += 2)
        bytes[index] | (bytes[index + 1] << 8),
    ];
    expect(
      String.fromCharCodes(codeUnits),
      ShellMetadata.contentsFor(documentId),
    );
    expect(
      await tempDirectory
          .list()
          .where((entry) => entry.path.toLowerCase().endsWith('.ico'))
          .isEmpty,
      isTrue,
    );

    await expectLater(
      ShellMetadata.createFor(tempDirectory, documentId: documentId),
      throwsA(isA<FileSystemException>()),
    );
    expect(await file.readAsBytes(), bytes);
  });
}
