import 'package:flutter_test/flutter_test.dart';
import 'package:mamasync/core/protected_file.dart';

void main() {
  test('does not double-append the extension for a dotted file name', () {
    final file = ProtectedFile.fromPackagePath(
      '/Users/pau/Desktop/test.txt.mms',
      'txt',
    );
    expect(file.fileName, 'test');
    expect(file.fullName, 'test.txt');
  });

  test('handles a plain single-segment name', () {
    final file = ProtectedFile.fromPackagePath(
      '/Users/pau/Desktop/Agenda.xlsx.mms',
      'xlsx',
    );
    expect(file.fileName, 'Agenda');
    expect(file.fullName, 'Agenda.xlsx');
  });

  test('handles a file that originally had no extension', () {
    final file = ProtectedFile.fromPackagePath(
      '/Users/pau/Desktop/README.mms',
      '',
    );
    expect(file.fileName, 'README');
    expect(file.fullName, 'README');
  });

  test(
    'fullName stays idempotent even if fileName already carries the extension',
    () {
      const file = ProtectedFile(fileName: 'test.txt', extension: 'txt');
      expect(file.fullName, 'test.txt');
    },
  );
}
