import 'dart:math';

class Pricing {
  // Student code 24B1NUM0319 ends in 9.
  static const tariff = 2500 + 100 * 9;
  static const minimumPrice = 3000;

  static void validateWeight(double weightKg) {
    if (!(weightKg > 0 && weightKg <= 1000)) {
      throw ArgumentError.value(
        weightKg,
        'weightKg',
        'Expected 0 < kg <= 1000',
      );
    }
  }

  static int calculate(double weightKg) {
    validateWeight(weightKg);
    return max(minimumPrice, (weightKg * tariff).round());
  }
}
