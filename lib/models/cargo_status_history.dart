import 'cargo_status.dart';

class CargoStatusHistory {
  final String cargoId;
  final CargoStatus status;
  final DateTime changedAt;

  const CargoStatusHistory({
    required this.cargoId,
    required this.status,
    required this.changedAt,
  });
}
