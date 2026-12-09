class Validators {
  Validators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'required';
    if (!_email.hasMatch(value.trim())) return 'invalidEmail';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'required';
    if (value.length < 8) return 'shortPassword';
    return null;
  }

  static String? requiredText(String? value, {int min = 1}) {
    if (value == null || value.trim().length < min) return 'required';
    return null;
  }

  static String? positiveNumber(String? value, {bool optional = false}) {
    if (value == null || value.trim().isEmpty) {
      return optional ? null : 'required';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed < 0) return 'required';
    return null;
  }

  static String? url(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      return 'required';
    }
    return null;
  }
}
