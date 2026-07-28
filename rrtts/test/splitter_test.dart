import 'package:rrtts/splitter.dart';
import 'package:test/test.dart';

void main() {
  group('split (minChars=0, raw split)', () {
    test('empty text', () {
      expect(split('', minChars: 0), isEmpty);
    });

    test('Chinese punctuation', () {
      final result = split('Hello。World！Test？', minChars: 0);
      expect(result, ['Hello。', 'World！', 'Test？']);
    });

    test('English does not over-split', () {
      final result = split('Hello world. This is a test. Done.', minChars: 0);
      expect(result.length, greaterThanOrEqualTo(1));
    });

    test('mixed Chinese/English', () {
      final result = split('Chinese text。And English end. Done。', minChars: 0);
      // Splits on both 。 markers
      expect(result.length, 3);
    });

    test('newline splits', () {
      final result = split('Line one\nLine two\nLine three', minChars: 0);
      expect(result.length, 3);
    });
  });

  group('split (default merging)', () {
    test('short sentences merge', () {
      // Default minChars=12, sentences shorter than 12 chars merge
      final result = split('Hi。Hey。');
      expect(result.length, 1);
      expect(result[0], contains('Hi'));
    });

    test('long sentences stay separate', () {
      final result = split('This is a long enough sentence yes. This too is a long enough sentence here.');
      expect(result.length, 2);
    });
  });
}
