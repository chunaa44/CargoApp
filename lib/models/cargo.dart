import '../core/pricing.dart';
import '../core/validators.dart';
import 'cargo_status.dart';

class Cargo {
  final String id;
  final String userId;
  String description;
  String _trackingCode;
  CargoStatus _status = CargoStatus.registered;
  double? _weightKg;

  Cargo({
    this.description = "",
    required this.id,
    required this.userId,
    required String trackingCode,
  }) : _trackingCode = Validators.normalizeTrackingCode(trackingCode);

  String get trackingCode => _trackingCode;
  CargoStatus get status => _status;
  double? get weightKg => _weightKg;
  int? get priceMnt => _weightKg == null ? null : Pricing.calculate(_weightKg!);
  bool get canEdit => status == CargoStatus.registered;
  bool get canDelete => status == CargoStatus.registered;

  void editTrackingCode(String value) {
    if (!canEdit) throw StateError('Only registered cargo can be edited');
    _trackingCode = Validators.normalizeTrackingCode(value);
  }

  bool get canWeigh => status == CargoStatus.atWarehouse;
  bool get canAdvance =>
      status.next != null &&
      (status.next != CargoStatus.transporting || weightKg != null);

  void registerWeight(double value) {
    if (!canWeigh) {
      throw StateError('Weight can only be registered at the warehouse');
    }
    Pricing.validateWeight(value);
    _weightKg = value;
  }

  void advanceTo(CargoStatus target) {
    if (target != status.next) throw StateError('Invalid status transition');
    if (!canAdvance) {
      throw StateError('Weight is required before transport');
    }
    _status = target;
  }

  factory Cargo.fromMap(Map<String, Object?> row) {
    final cargo = Cargo(
      description: row['description'] as String? ?? '',
      id: row['id'] as String,
      userId: row['user_id'] as String,
      trackingCode: row['tracking_code'] as String,
    );
    final target = CargoStatus.values.byName(row['status'] as String);
    final weight = (row['weight_kg'] as num?)?.toDouble();
    if (target == CargoStatus.registered && weight != null) {
      throw FormatException('Unexpected weight');
    }
    while (cargo.status != target) {
      cargo.advanceTo(cargo.status.next!);
      if (cargo.status == CargoStatus.atWarehouse && weight != null) {
        cargo.registerWeight(weight);
      }
    }
    return cargo;
  }
  Map<String, Object?> toMap() => {
    'description': description,
    'id': id,
    'user_id': userId,
    'tracking_code': trackingCode,
    'status': status.name,
    'weight_kg': weightKg,
  };
}
