import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/open_document.dart';

void main() {
  test('creation never modifies an existing package', () async {
    final tempDirectory = await Directory.systemTemp.createTemp(
      'mamasync-create-',
    );
    addTearDown(() => tempDirectory.delete(recursive: true));

    final package = Directory('${tempDirectory.path}/Agenda.xlsx.mms');
    await package.create();
    final sentinel = File('${package.path}/document.json');
    await sentinel.writeAsString('existing immutable content');

    await expectLater(
      OpenDocument.create(
        package,
        originalExtension: 'xlsx',
        initialContent: Uint8List.fromList([1, 2, 3]),
        author: 'Test Author',
        device: 'Test Device',
      ),
      throwsA(isA<FileSystemException>()),
    );

    expect(await sentinel.readAsString(), 'existing immutable content');
  });
}
