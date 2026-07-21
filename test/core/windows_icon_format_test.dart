import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/windows_icon_format.dart';

void main() {
  const pngSignature = <int>[0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];

  test('embeds PNG bytes directly at the ICO image offset', () {
    final ico = WindowsIconFormat.fromPng(Uint8List.fromList(pngSignature));

    expect(ico.take(6), [0, 0, 1, 0, 1, 0]);
    expect(ico.sublist(22, 30), pngSignature);
    expect(WindowsIconFormat.hasPngPayload(ico), isTrue);
  });

  test('rejects a legacy bitmap-backed ICO', () {
    final ico = Uint8List(30)
      ..setRange(0, 6, [0, 0, 1, 0, 1, 0])
      ..setRange(18, 22, [22, 0, 0, 0])
      ..setRange(22, 30, [0x28, 0, 0, 0, 0, 1, 0, 0]);

    expect(WindowsIconFormat.hasPngPayload(ico), isFalse);
  });
}
