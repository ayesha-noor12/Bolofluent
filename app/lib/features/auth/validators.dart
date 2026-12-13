/// Form checks shared by all auth screens (same rules as Supabase, Step 19C.2).
String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Enter a valid email.';
  return null;
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.length < 8) return 'At least 8 characters.';
  if (!RegExp(r'[A-Za-z]').hasMatch(password)) return 'Add at least one letter.';
  if (!RegExp(r'[0-9]').hasMatch(password)) return 'Add at least one number.';
  return null;
}

String? validateCode(String? value) {
  final code = value?.trim() ?? '';
  if (!RegExp(r'^\d{6}$').hasMatch(code)) return 'Enter the 6-digit code from your email.';
  return null;
}

String? validateRequired(String? value, String field) =>
    (value == null || value.trim().isEmpty) ? 'Enter your $field.' : null;