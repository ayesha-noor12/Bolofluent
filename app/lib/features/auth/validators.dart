/// Every auth form rule in one place: pure functions used by all auth screens
/// (Sign up, Log in, Forgot password, Reset password, Verify code) and by the tests.
///
/// Each `validate…` returns null when the value is fine, or a short message for under the field.
/// Passwords are never trimmed, logged or repeated in a message.
library;

// ---------------- Full name ----------------

const int nameMinLength = 2;
const int nameMaxLength = 50;

/// "  Mary   Jane " → "Mary Jane": trimmed, double spaces collapsed. Send this to the server.
String normalizeName(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ');

final _nameChars = RegExp(r"^[\p{L}\p{M} '\-]+$", unicode: true);   // letters in any language, space, ' and -
final _letter = RegExp(r'\p{L}', unicode: true);

String? validateName(String? value) {
  final name = normalizeName(value ?? '');
  if (name.isEmpty) return 'Enter your name.';
  final length = name.runes.length;
  if (length < nameMinLength) return 'Name must be at least $nameMinLength characters.';
  if (length > nameMaxLength) return 'Name must be $nameMaxLength characters or fewer.';
  if (!_nameChars.hasMatch(name)) return "Use letters, spaces, ' and - only.";
  if (_letter.allMatches(name).length < 2) return 'Name needs at least 2 letters.';
  return null;
}

// ---------------- Email ----------------

const int emailMaxLength = 254;

/// Trimmed and lowercased: what we send to Supabase.
String normalizeEmail(String value) => value.trim().toLowerCase();

final _emailShape = RegExp(r'^[a-z0-9._%+\-]+@[a-z0-9\-]+(\.[a-z0-9\-]+)*\.[a-z]{2,}$');

String? validateEmail(String? value) {
  final email = normalizeEmail(value ?? '');
  if (email.isEmpty) return 'Enter your email.';
  if (email.length > emailMaxLength) return 'Email is too long.';
  if (email.contains(RegExp(r'\s'))) return 'Email cannot contain spaces.';
  if (!_emailShape.hasMatch(email)) return 'Enter a valid email.';
  return null;
}

// ---------------- Password ----------------

const int passwordMinLength = 8;
const int passwordMaxLength = 64;

bool hasMinLength(String password) => password.length >= passwordMinLength;
bool hasLetter(String password) => password.contains(RegExp(r'[A-Za-z]'));   // same as the Supabase setting
bool hasNumber(String password) => password.contains(RegExp(r'[0-9]'));

/// The rules for a NEW password (Sign up, Reset). Pass [email] so the password can't be the email
/// or its name part. Log in only checks that a password was typed ([validateRequired]).
String? validatePassword(String? value, {String? email}) {
  final password = value ?? '';
  if (password.isEmpty) return 'Enter a password.';
  if (password != password.trim()) return 'Remove spaces at the start or end.';
  if (!hasMinLength(password)) return 'At least $passwordMinLength characters.';
  if (password.length > passwordMaxLength) return 'At most $passwordMaxLength characters.';
  if (!hasLetter(password)) return 'Add at least one letter.';
  if (!hasNumber(password)) return 'Add at least one number.';
  if (email != null) {
    final fullEmail = normalizeEmail(email);
    final namePart = fullEmail.split('@').first;
    final lower = password.toLowerCase();
    if (fullEmail.isNotEmpty && (lower == fullEmail || (namePart.isNotEmpty && lower == namePart))) {
      return 'Password must not be your email.';
    }
  }
  return null;
}

enum PasswordStrength { weak, medium, strong }

/// For the strength bar. Anything that fails the rules is weak; a valid password is medium, and
/// strong with 12+ characters plus mixed case or a symbol (or both).
PasswordStrength passwordStrength(String password) {
  if (validatePassword(password) != null) return PasswordStrength.weak;
  var points = 0;
  if (password.length >= 12) points++;
  if (password.contains(RegExp(r'[a-z]')) && password.contains(RegExp(r'[A-Z]'))) points++;
  if (password.contains(RegExp(r'[^A-Za-z0-9]'))) points++;
  return points >= 2 ? PasswordStrength.strong : PasswordStrength.medium;
}

String? validateConfirmPassword(String? value, String password) {
  final confirm = value ?? '';
  if (confirm.isEmpty) return 'Confirm your password.';
  if (confirm != password) return 'Passwords do not match.';
  return null;
}

// ---------------- One-time code ----------------

const int otpLength = 6;

/// Pasted " 123 456 " or "Code: 123-456" → "123456".
String cleanOtp(String value) => value.replaceAll(RegExp(r'\D'), '');

String? validateOtp(String? value) =>
    cleanOtp(value ?? '').length == otpLength ? null : 'Enter the 6-digit code from your email.';

/// Older name of [validateOtp].
String? validateCode(String? value) => validateOtp(value);

// ---------------- Other ----------------

String? validateRequired(String? value, String field) =>
    (value == null || value.isEmpty) ? 'Enter your $field.' : null;
