/// The one password rule, used by account creation and change password.
///
/// It used to be 8 at sign-up and 6 when changing it, so a password could be
/// changed to one the sign-up screen would refuse.
abstract final class PasswordRules {
  static const int minLength = 8;

  static bool isLongEnough(String value) => value.length >= minLength;

  /// Live hint under a new-password field.
  static String hint(String value) {
    if (value.isEmpty) return 'At least $minLength characters.';
    if (isLongEnough(value)) return 'Long enough';
    final int missing = minLength - value.length;
    return '$missing more character${missing == 1 ? '' : 's'}';
  }

  static String? validate(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (!isLongEnough(value)) {
      return 'Password must be at least $minLength characters';
    }
    return null;
  }
}
