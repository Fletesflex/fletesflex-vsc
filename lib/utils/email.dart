/// Trims and lowercases [input]. Returns null if it isn't shaped like an email.
String? normalizeEmail(String input) {
  final email = input.trim().toLowerCase();
  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ? email : null;
}
