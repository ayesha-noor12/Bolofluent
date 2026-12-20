import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/auth/validators.dart';

void main() {
  test('Password rules match Supabase settings', () {
    expect(validatePassword('short1'), isNotNull);        // too short
    expect(validatePassword('onlyletters'), isNotNull);   // no number
    expect(validatePassword('12345678'), isNotNull);      // no letter
    expect(validatePassword('Learn2026'), isNull);        // ok
  });

  test('Email and code checks', () {
    expect(validateEmail('moona@'), isNotNull);
    expect(validateEmail('moona@example.com'), isNull);
    expect(validateCode('12345'), isNotNull);
    expect(validateCode('482913'), isNull);
  });
}
