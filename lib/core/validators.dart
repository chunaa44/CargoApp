class Validators {
  static bool isTrackingCode(String value) =>
      RegExp(r'^[a-zA-Z0-9]{8,20}$').hasMatch(value);

  static String normalizeTrackingCode(String value) {
    if (!isTrackingCode(value)) {
      throw FormatException('Invalid tracking code');
    }
    return value.toUpperCase();
  }

  static bool isPhone(String value) =>
      RegExp(r'^[6-9][0-9]{7}$').hasMatch(value);

  static bool isPassword(String value) => value.runes.length >= 6;
}
