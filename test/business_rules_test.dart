import 'package:cargo_app/core/pricing.dart';
import 'package:cargo_app/core/validators.dart';
import 'package:cargo_app/models/cargo.dart';
import 'package:cargo_app/models/cargo_status.dart';
import 'package:cargo_app/providers/cargo_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Cargo cargo;
  setUp(() {
    cargo = Cargo(id: '1', userId: '2', trackingCode: 'ab123456');
  });

  test(
    'Tracking codes use uppercase ASCII letters and digits, length 8–20',
    () {
      expect(cargo.trackingCode, 'AB123456');
      cargo.editTrackingCode('a' * 20);
      expect(cargo.trackingCode, 'A' * 20);
      for (final code in [
        '1234567',
        'a' * 21,
        'ab-12345',
        'АБ123456',
        ' ab123456',
      ]) {
        expect(() => cargo.editTrackingCode(code), throwsFormatException);
      }
      expect(cargo.trackingCode, 'A' * 20);
    },
  );

  test('Phone has eight digits starting with 6–9', () {
    for (final prefix in [6, 7, 8, 9]) {
      expect(Validators.isPhone('${prefix}1234567'), isTrue);
    }
    for (final phone in ['51234567', '9123456', '812345678', '6123456a']) {
      expect(Validators.isPhone(phone), isFalse);
    }
  });

  test('Password requires at least six characters', () {
    expect(Validators.isPassword('12345'), isFalse);
    expect(Validators.isPassword('123456'), isTrue);
    expect(Validators.isPassword('нууцүг1'), isTrue);
  });

  test('Only the next status is allowed and only warehouse accepts weight', () {
    const sequence = [
      CargoStatus.registered,
      CargoStatus.atWarehouse,
      CargoStatus.transporting,
      CargoStatus.arrivedInUb,
      CargoStatus.delivered,
    ];
    for (final status in sequence) {
      expect(cargo.status, status);
      if (status == CargoStatus.atWarehouse) {
        cargo.registerWeight(1);
      } else {
        expect(() => cargo.registerWeight(1), throwsStateError);
      }
      final next = status == sequence.last
          ? null
          : sequence[sequence.indexOf(status) + 1];
      for (final other in CargoStatus.values.where((s) => s != next)) {
        expect(() => cargo.advanceTo(other), throwsStateError);
      }
      if (next != null) cargo.advanceTo(next);
    }
  });

  test('Transport requires valid weight', () {
    cargo.advanceTo(CargoStatus.atWarehouse);
    for (final value in [-1.0, 0.0, 1000.01, double.nan, double.infinity]) {
      expect(() => cargo.registerWeight(value), throwsArgumentError);
    }
    expect(cargo.priceMnt, isNull);
    expect(() => cargo.advanceTo(CargoStatus.transporting), throwsStateError);
    expect(cargo.status, CargoStatus.atWarehouse);
    cargo.registerWeight(1000);
    expect(cargo.priceMnt, 3400000);
  });

  test('Editing and deletion stop when cargo reaches the warehouse', () {
    final provider = CargoProvider();
    addTearDown(provider.dispose);
    provider.add(cargo);
    cargo.editTrackingCode('xy123456');
    provider.delete(cargo);
    expect(provider.items, isEmpty);
    provider.add(cargo);
    cargo.advanceTo(CargoStatus.atWarehouse);
    expect(() => cargo.editTrackingCode('ab123456'), throwsStateError);
    expect(() => provider.delete(cargo), throwsStateError);
    expect(provider.items, [cargo]);
  });

  test('Prices use the minimum, tariff and nearest whole MNT', () {
    expect(Pricing.calculate(0.01), 3000);
    expect(Pricing.calculate(1), 3400);
    expect(Pricing.calculate(1.001), 3403);
    expect(Pricing.calculate(1.002), 3407);
    expect(Pricing.calculate(1.0025), 3409);
  });
}
