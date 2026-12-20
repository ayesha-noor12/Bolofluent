import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/auth/data/auth_route.dart';
import 'package:app/features/auth/data/auth_service.dart';
import 'package:app/features/auth/validators.dart';

void main() {
  group('Full name', () {
    final cases = <(String, bool)>[
      ('Ali', true),
      ("Mary-Jane O'Neil", true),
      ('علی رضا', true),                 // letters in any language
      ('A', false),                       // too short
      ('Ali123', false),                  // digits
      ('😀😀', false),                    // emoji
      ('  ', false),                      // empty after trim
      ("'-", false),                      // no letters
      ('A' * 51, false),                  // too long
    ];
    for (final (input, ok) in cases) {
      test('"$input" → ${ok ? 'ok' : 'error'}', () {
        expect(validateName(input) == null, ok, reason: validateName(input));
      });
    }

    test('is trimmed and double spaces collapsed', () {
      expect(normalizeName('  Mary   Jane  '), 'Mary Jane');
    });
  });

  group('Email', () {
    final cases = <(String, bool)>[
      ('a@b.co', true),
      ('UPPER@Mail.com', true),
      ('  moona@example.com  ', true),    // trimmed
      ('no-at.com', false),
      ('a@b', false),
      ('a b@c.com', false),
      ('', false),
      ('${'a' * 250}@b.co', false),       // over 254
    ];
    for (final (input, ok) in cases) {
      test('"$input" → ${ok ? 'ok' : 'error'}', () {
        expect(validateEmail(input) == null, ok, reason: validateEmail(input));
      });
    }

    test('is lowercased and trimmed before sending', () {
      expect(normalizeEmail(' UPPER@Mail.com '), 'upper@mail.com');
    });
  });

  group('Password', () {
    final cases = <(String, String?, bool)>[
      ('abc12345', null, true),
      ('abcdefgh', null, false),          // no number
      ('12345678', null, false),          // no letter
      ('short1', null, false),            // too short
      (' pass1234 ', null, false),        // spaces at the ends
      ('${'a1' * 32}x', null, false),     // 65 characters
      ('ali12345@mail.com', 'ali12345@mail.com', false),   // equals the email
      ('Ali12345', 'ali12345@mail.com', false),            // equals the name part
      ('abc12345', 'ali@mail.com', true),
    ];
    for (final (input, email, ok) in cases) {
      test('"$input"${email == null ? '' : ' (email $email)'} → ${ok ? 'ok' : 'error'}', () {
        expect(validatePassword(input, email: email) == null, ok);
      });
    }

    test('errors never repeat the password', () {
      for (final p in ['short1', ' pass1234 ', 'abcdefgh', '12345678']) {
        expect(validatePassword(p), isNot(contains(p.trim())));
      }
    });

    test('strength: weak, medium, strong', () {
      expect(passwordStrength('abc'), PasswordStrength.weak);
      expect(passwordStrength('abc12345'), PasswordStrength.medium);
      expect(passwordStrength('Learn-2026-Now'), PasswordStrength.strong);
    });
  });

  group('Confirm password', () {
    test('must match exactly', () {
      expect(validateConfirmPassword('abc12345', 'abc12345'), isNull);
      expect(validateConfirmPassword('abc12346', 'abc12345'), 'Passwords do not match.');
      expect(validateConfirmPassword('abc12345 ', 'abc12345'), 'Passwords do not match.');
      expect(validateConfirmPassword('', 'abc12345'), 'Confirm your password.');
    });
  });

  group('One-time code', () {
    final cases = <(String, bool)>[
      ('123456', true),
      (' 123 456 ', true),                // pasted with spaces
      ('12345', false),
      ('12a456', false),
      ('1234567', false),
    ];
    for (final (input, ok) in cases) {
      test('"$input" → ${ok ? 'ok' : 'error'}', () {
        expect(validateOtp(input) == null, ok);
      });
    }

    test('paste keeps only the digits', () {
      expect(cleanOtp(' 123 456 '), '123456');
    });
  });

  group('Error messages', () {
    test('map Supabase codes to friendly text, never the raw message', () {
      expect(friendlyAuthMessage('invalid_credentials'), AuthMessages.invalidCredentials);
      expect(friendlyAuthMessage('email_not_confirmed'), AuthMessages.emailNotConfirmed);
      expect(friendlyAuthMessage('user_already_exists'), AuthMessages.alreadyExists);
      expect(friendlyAuthMessage('email_exists'), AuthMessages.alreadyExists);
      expect(friendlyAuthMessage('weak_password'), AuthMessages.weakPassword);
      expect(friendlyAuthMessage('otp_expired'), AuthMessages.badCode);
      expect(friendlyAuthMessage('over_email_send_rate_limit'), AuthMessages.rateLimit);
      expect(friendlyAuthMessage('over_request_rate_limit'), AuthMessages.rateLimit);
      expect(friendlyAuthMessage(null, statusCode: '429'), AuthMessages.rateLimit);
      expect(friendlyAuthMessage('something_new'), AuthMessages.unknown);
      expect(friendlyAuthMessage(null), AuthMessages.unknown);
    });
  });

  group('Profile', () {
    test('name comes from full_name, else Google name', () {
      expect(profileName({'full_name': ' Moona ', 'name': 'G'}), 'Moona');
      expect(profileName({'name': 'Google Name'}), 'Google Name');
      expect(profileName({}), '');
    });

    test('a logged-in learner without setup_done goes to Setup, otherwise the app', () {
      expect(routeFor(hasSession: true, profileData: {}), AuthRoute.setup);
      expect(routeFor(hasSession: true, profileData: {'setup_done': true}), AuthRoute.shell);
      expect(routeFor(hasSession: false, profileData: {}), AuthRoute.loggedOut);
    });
  });
}
