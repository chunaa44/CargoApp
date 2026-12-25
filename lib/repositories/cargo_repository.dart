import 'package:sqflite/sqflite.dart';

import '../models/cargo.dart';
import '../models/cargo_status.dart';
import '../models/cargo_status_history.dart';

class DuplicateCode implements Exception {}

class CargoRepository {
  final Database db;
  CargoRepository(this.db);

  Future<List<({Cargo cargo, String name, String phone})>> withOwners() async {
    final rows = await db.rawQuery(
      'SELECT c.*, u.name,u.phone FROM cargo c JOIN users u ON u.id=c.user_id ORDER BY c.rowid DESC',
    );
    return rows
        .map(
          (row) => (
            cargo: Cargo.fromMap(row),
            name: row['name'] as String,
            phone: row['phone'] as String,
          ),
        )
        .toList();
  }

  Future<List<Cargo>> forUser(String uid) async => (await db.query(
    'cargo',
    where: 'user_id = ?',
    whereArgs: [uid],
    orderBy: 'rowid DESC',
  )).map(Cargo.fromMap).toList();

  Future<List<CargoStatusHistory>> history(String id) async => (await db.query(
    'cargo_status_history',
    where: 'cargo_id = ?',
    whereArgs: [id],
    orderBy: 'id',
  )).map(CargoStatusHistory.fromMap).toList();

  Future<void> _record(Transaction txn, Cargo cargo) async {
    final entry = CargoStatusHistory(
      cargoId: cargo.id,
      status: cargo.status,
      changedAt: DateTime.now().toUtc(),
    );
    await txn.insert('cargo_status_history', entry.toMap());
  }

  Future<void> create(Cargo cargo) => db.transaction((txn) async {
    if (cargo.status != CargoStatus.registered) {
      throw StateError('Expected registered cargo');
    }
    final snapshot = Cargo.fromMap(cargo.toMap());
    await txn.insert('cargo', snapshot.toMap());
    await _record(txn, snapshot);
  });

  Future<Cargo> _read(Transaction txn, String id) async {
    final rows = await txn.query('cargo', where: 'id = ?', whereArgs: [id]);
    return Cargo.fromMap(rows.single);
  }

  Future<void> _change(String id, void Function(Cargo) change) =>
      db.transaction((txn) async {
        final cargo = await _read(txn, id);
        final before = cargo.status;
        change(cargo);
        await txn.update(
          'cargo',
          cargo.toMap(),
          where: 'id = ?',
          whereArgs: [id],
        );
        if (before != cargo.status) await _record(txn, cargo);
      });

  Future<void> editTrackingCode(
    String id,
    String code, {
    required String owner,
    String? description,
  }) => _change(id, (c) {
    if (c.userId != owner) throw StateError('Wrong owner');
    c.editTrackingCode(code);
    if (description != null) c.description = description;
  });
  Future<void> registerWeight(String id, double kg) =>
      _change(id, (c) => c.registerWeight(kg));
  Future<void> advanceTo(String id, CargoStatus status) =>
      _change(id, (c) => c.advanceTo(status));

  Future<void> delete(String id, {String? owner}) => db.transaction((
    txn,
  ) async {
    final cargo = await _read(txn, id);
    if (owner != null && cargo.userId != owner) throw StateError('Wrong owner');
    if (!cargo.canDelete) {
      throw StateError('Only registered cargo can be deleted');
    }
    await txn.delete('cargo', where: 'id = ?', whereArgs: [id]);
  });
}
