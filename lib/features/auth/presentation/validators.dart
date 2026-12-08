/// Validations des formulaires d'auth, alignées sur les règles de l'API.
class AuthValidators {
  const AuthValidators._();

  /// Même longueur minimale que l'API (minPasswordLength dans register.go).
  static const minPasswordLength = 8;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required.';
    if (!_emailPattern.hasMatch(email)) return 'Enter a valid email address.';
    return null;
  }

  /// Pour le login : on vérifie seulement la présence (pas la longueur, l'API répondra).
  static String? requiredPassword(String? value) =>
      (value == null || value.isEmpty) ? 'Password is required.' : null;

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required.';
    if (value.length < minPasswordLength) {
      return 'The password must be at least $minPasswordLength characters long.';
    }
    return null;
  }
}
