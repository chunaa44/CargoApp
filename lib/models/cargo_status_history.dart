import 'cargo_status.dart';

class CargoStatusHistory {
  final String cargoId;
  final CargoStatus status;
  final DateTime changedAt;

  const CargoStatusHistory({
    this.id,
    required this.cargoId,
    required this.status,
    required this.changedAt,
  });

  final int? id;
  factory CargoStatusHistory.fromMap(Map<String, Object?> row) =>
      CargoStatusHistory(
        id: row['id'] as int?,
        cargoId: row['cargo_id'] as String,
        status: CargoStatus.values.byName(row['status'] as String),
        changedAt: DateTime.parse(row['changed_at'] as String).toUtc(),
      );
  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'cargo_id': cargoId,
    'status': status.name,
    'changed_at': changedAt.toUtc().toIso8601String(),
  };
}
