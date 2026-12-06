import 'package:flutter_saver/src/utils/file_naming.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('sanitizeFileName', () {
    test('keeps ordinary names untouched', () {
      expect(sanitizeFileName('photo.jpg'), 'photo.jpg');
      expect(sanitizeFileName('my file (1).txt'), 'my file (1).txt');
      expect(sanitizeFileName('تصویر.png'), 'تصویر.png');
    });

    test('keeps only the last path segment', () {
      expect(sanitizeFileName('../a/b.txt'), 'b.txt');
      expect(sanitizeFileName(r'C:\photos\cam.jpg'), 'cam.jpg');
      expect(sanitizeFileName('/etc/passwd'), 'passwd');
    });

    test('replaces characters illegal on some platform', () {
      expect(sanitizeFileName('a<b>c:d"e|f?g*h.txt'), 'a_b_c_d_e_f_g_h.txt');
      expect(sanitizeFileName('tab\there.txt'), 'tab_here.txt');
    });

    test('rejects empty and dot-only names', () {
      expect(sanitizeFileName(''), '');
      expect(sanitizeFileName('   '), '');
      expect(sanitizeFileName('.'), '');
      expect(sanitizeFileName('..'), '');
      expect(sanitizeFileName('../'), '');
    });

    test('strips trailing dots and spaces (Windows behaviour)', () {
      expect(sanitizeFileName('name.'), 'name');
      expect(sanitizeFileName('name...'), 'name');
      expect(sanitizeFileName('name. . '), 'name');
    });

    test('escapes reserved Windows device names', () {
      expect(sanitizeFileName('CON'), '_CON');
      expect(sanitizeFileName('nul.txt'), '_nul.txt');
      expect(sanitizeFileName('COM1.log'), '_COM1.log');
      expect(sanitizeFileName('CONSOLE.txt'), 'CONSOLE.txt');
    });

    test('truncates long names but keeps the extension', () {
      final name = sanitizeFileName('${'a' * 300}.png');
      expect(name.length, maxFileNameLength);
      expect(name.endsWith('.png'), true);
    });
  });
}
