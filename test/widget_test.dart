import 'package:flutter_test/flutter_test.dart';
import 'package:hmma/core/validators/validators.dart';

void main() {
  group('Validators', () {
    test('accepts a valid email', () {
      expect(Validators.email('user@example.com'), isNull);
    });

    test('rejects an invalid email', () {
      expect(Validators.email('not-an-email'), 'invalidEmail');
    });

    test('rejects a short password', () {
      expect(Validators.password('short'), 'shortPassword');
    });

    test('accepts a password of eight or more characters', () {
      expect(Validators.password('longenough'), isNull);
    });
  });
}
