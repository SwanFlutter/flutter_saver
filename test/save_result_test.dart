import 'package:flutter_saver/flutter_saver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SaveResult', () {
    test('has value equality', () {
      expect(const SaveResult.ok('/a'), const SaveResult.ok('/a'));
      expect(const SaveResult.ok('/a'), isNot(const SaveResult.ok('/b')));
      expect(const SaveResult.fail('x'), const SaveResult.fail('x'));
      expect(const SaveResult.fail('x'), isNot(const SaveResult.ok('/a')));
      expect(
        const SaveResult.ok('/a').hashCode,
        const SaveResult.ok('/a').hashCode,
      );
    });

    test('exposes readable success/failure getters', () {
      expect(const SaveResult.ok(null).isSuccess, true);
      expect(const SaveResult.ok(null).isFailure, false);
      expect(const SaveResult.fail('boom').isFailure, true);
      expect(const SaveResult.fail('boom').isSuccess, false);
    });

    test('convenience constructors set the expected fields', () {
      const ok = SaveResult.ok('/tmp/a.txt');
      expect(ok.success, true);
      expect(ok.filePath, '/tmp/a.txt');
      expect(ok.error, isNull);

      const fail = SaveResult.fail('nope');
      expect(fail.success, false);
      expect(fail.filePath, isNull);
      expect(fail.error, 'nope');
    });
  });
}
