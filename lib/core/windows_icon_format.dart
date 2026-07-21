import 'dart:typed_data';

/// Creates and recognizes single-image Windows ICO files backed by a PNG.
class WindowsIconFormat {
  WindowsIconFormat._();

  static const _imageOffset = 22;
  static const _pngSignature = <int>[
    0x89,
    0x50,
    0x4e,
    0x47,
    0x0d,
    0x0a,
    0x1a,
    0x0a,
  ];

  static Uint8List fromPng(Uint8List pngBytes) {
    if (!_hasBytesAt(pngBytes, 0, _pngSignature)) {
      throw ArgumentError.value(pngBytes, 'pngBytes', 'Invalid PNG data.');
    }

    final bytes = Uint8List(_imageOffset + pngBytes.length);
    final header = ByteData.sublistView(bytes, 0, _imageOffset);

    header.setUint16(0, 0, Endian.little); // Reserved.
    header.setUint16(2, 1, Endian.little); // ICO image type.
    header.setUint16(4, 1, Endian.little); // One image.
    header.setUint8(6, 0); // Width: 0 represents 256px.
    header.setUint8(7, 0); // Height: 0 represents 256px.
    header.setUint8(8, 0); // No palette.
    header.setUint8(9, 0); // Reserved.
    header.setUint16(10, 1, Endian.little); // Color planes.
    header.setUint16(12, 32, Endian.little); // Bits per pixel.
    header.setUint32(14, pngBytes.length, Endian.little);
    header.setUint32(18, _imageOffset, Endian.little);
    bytes.setRange(_imageOffset, bytes.length, pngBytes);
    return bytes;
  }

  static bool hasPngPayload(Uint8List bytes) {
    if (bytes.length < _imageOffset ||
        bytes[0] != 0 ||
        bytes[1] != 0 ||
        bytes[2] != 1 ||
        bytes[3] != 0) {
      return false;
    }

    final imageOffset = ByteData.sublistView(
      bytes,
      18,
      _imageOffset,
    ).getUint32(0, Endian.little);
    return _hasBytesAt(bytes, imageOffset, _pngSignature);
  }

  static bool _hasBytesAt(Uint8List bytes, int offset, List<int> expected) {
    if (offset < 0 || offset + expected.length > bytes.length) {
      return false;
    }
    for (var index = 0; index < expected.length; index++) {
      if (bytes[offset + index] != expected[index]) {
        return false;
      }
    }
    return true;
  }
}
