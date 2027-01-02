// Shared validation for customer and barber forms.
// Keeps the form validation rules in one place.
class AppValidators {
  AppValidators._();

  // Checks the name field.
  static String? name(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter your name';
    if (text.length > 80) return 'Use at most 80 characters';
    // Unicode letters and marks support Nepali and other writing systems.
    final pattern = RegExp(
      r"^\p{L}[\p{L}\p{M}]*(?:[ '\u2019-]\p{L}[\p{L}\p{M}]*)*$",
      unicode: true,
    );
    if (!pattern.hasMatch(text)) {
      return 'Use letters, spaces, hyphens or apostrophes';
    }
    return null;
  }

  // Checks the email address format.
  static String? email(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter your email address';
    if (text.length > 254 || RegExp(r'\s').hasMatch(text)) {
      return 'Enter a valid email address';
    }
    final parts = text.split('@');
    if (parts.length != 2) return 'Enter a valid email address';
    final local = parts[0];
    final domain = parts[1];
    if (local.isEmpty || local.length > 64 || local.startsWith('.') ||
        local.endsWith('.') || local.contains('..') ||
        !RegExp(r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+$").hasMatch(local) ||
        !RegExp(r'^(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,63}$').hasMatch(domain)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  // Also accepts previously saved local numbers and pasted +977 numbers.
  static String nationalPhone(String value) {
    final text = value.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (text.startsWith('+977')) {
      return text.substring(4);
    }
    return text;
  }

  // Checks whether the phone number has a valid Nepal format.
  static String? phone(String? value) {
    final number = nationalPhone(value ?? '');
    if (number.isEmpty) return 'Enter your mobile number';
    if (!RegExp(r'^9[678][0-9]{8}$').hasMatch(number)) {
      return 'Enter 10 digits starting with 96, 97 or 98';
    }
    return null;
  }

  // Call only after validation, or when phone(value) == null.
  static String internationalPhone(String value) => '+977${nationalPhone(value)}';

  // US96: the salon's public number. A mobile (98XXXXXXXX) or a landline with
  // its area code (01-4412345, 061-123456). Empty is fine: the salon hides it.
  static String? shopPhone(String? value) {
    final number = nationalPhone(value ?? '');
    if (number.isEmpty) return null;
    if (RegExp(r'^9[678][0-9]{8}$').hasMatch(number)) return null;
    if (RegExp(r'^0?[1-9][0-9]{7}$').hasMatch(number)) return null;
    return 'Enter a mobile number or a landline with its area code';
  }

  // The salon number as it is saved: +977 and no leading 0, or '' for none.
  static String shopPhoneToSave(String value) {
    var number = nationalPhone(value);
    if (number.isEmpty) return '';
    if (number.startsWith('0')) number = number.substring(1);
    return '+977$number';
  }

  // Checks the password against the registration rules.
  static String? password(String? value) {
    if ((value ?? '').isEmpty) return 'Enter your password';
    return null;
  }

  // Older password fields used a six-character minimum.
  static String? legacyPassword(String? value) {
    if ((value ?? '').length < 6) return 'Use at least 6 characters';
    return null;
  }

  // Checks that the current password was entered.
  static String? currentPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Enter your current password';
    return null;
  }

  // Validates the replacement password.
  static String? newPassword(String? value) {
    final text = value ?? '';
    if (text.trim().isEmpty) return 'Enter a password';
    if (text.length < 8) return 'Use at least 8 characters';
    if (text.length > 128) return 'Use at most 128 characters';
    return null;
  }

  // Register uses the same checks for the live checklist and form submission.
  // Check the original input so a space at either end is caught too.
  static Map<String, bool> registrationChecks(String password) {
    return {
      '8 to 128 characters': password.length >= 8 && password.length <= 128,
      'At least one digit (0-9)': RegExp(r'[0-9]').hasMatch(password),
      'At least one special character (e.g. !, @, #)':
          RegExp(r'[\p{P}\p{S}]', unicode: true).hasMatch(password),
      'No spaces': password.isNotEmpty && !RegExp(r'\s').hasMatch(password),
    };
  }

  // Older accounts can still sign in with their existing password.
  static String? registrationPassword(String? value) {
    final password = value ?? '';
    final error = newPassword(password);
    if (error != null) return error;
    for (final rule in registrationChecks(password).entries) {
      if (!rule.value) return rule.key;
    }
    return null;
  }

  // Checks whether both password fields match.
  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }

  // Checks the address field.
  static String? address(String? value) {
    if ((value ?? '').trim().length > 500) return 'Use at most 500 characters';
    return null;
  }

  // Salon details are required for salon owner accounts.
  static String? shopName(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter your salon name';
    if (text.length > 100) return 'Use at most 100 characters';
    return null;
  }

  // A barber's name in the salon's team, e.g. "Ram" or "Sita Rai".
  // [taken] holds the other barbers' names; two barbers can't share one.
  static String? barberName(String? value, {List<String> taken = const []}) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return "Enter the barber's name";
    if (text.length > 40) return 'Use at most 40 characters';
    if (text.contains('|')) return 'Remove the | sign';
    final lower = text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (taken.any((n) => n.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ') == lower)) {
      return 'You already have a barber called $text';
    }
    return null;
  }

  // Checks the salon address field.
  static String? shopAddress(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter your salon address';
    if (text.length > 500) return 'Use at most 500 characters';
    return null;
  }
}
