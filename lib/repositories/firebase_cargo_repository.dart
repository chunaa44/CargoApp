import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/cargo.dart';
import '../models/cargo_status.dart';
import '../models/cargo_status_history.dart';
import 'cargo_repository.dart';
import 'user_repository.dart';

class FirebaseCargoRepository extends CargoRepository {
  final FirebaseFirestore store;
  FirebaseCargoRepository(super.db, this.store);
  CollectionReference<Map<String, dynamic>> get cargo =>
      store.collection('cargo');
  CollectionReference<Map<String, dynamic>> get codes =>
      store.collection('codes');

  Future<void> _sync(String? uid) async {
    const server = GetOptions(source: Source.server);
    final Query<Map<String, dynamic>> query = uid == null
        ? cargo
        : cargo.where('user_id', isEqualTo: uid);
    if (uid != null) await _uploadRegistered(uid);
    final docs = (await query.get(server)).docs;
    if (uid == null) {
      final owners = docs.map((d) => d.data()['user_id'] as String).toSet();
      for (final id in owners) {
        final profile = await store.collection('users').doc(id).get(server);
        await UserRepository(db).save(AppUser.fromMap(profile.data()!));
      }
    }
    await db.transaction((txn) async {
      await txn.delete(
        'cargo',
        where: uid == null ? 'synced=1' : 'synced=1 AND user_id=?',
        whereArgs: uid == null ? null : [uid],
      );
      for (final doc in docs) {
        final data = doc.data();
        final c = Cargo.fromMap(data);
        final dates = data['history'] as Map;
        await txn.delete(
          'cargo',
          where: 'id=? OR tracking_code=?',
          whereArgs: [c.id, c.trackingCode],
        );
        await txn.insert('cargo', {...c.toMap(), 'synced': 1});
        for (final status in CargoStatus.values.take(c.status.index + 1)) {
          final entry = CargoStatusHistory(
            cargoId: c.id,
            status: status,
            changedAt: (dates[status.name] as Timestamp).toDate(),
          );
          await txn.insert('cargo_status_history', entry.toMap());
        }
      }
    });
  }

  @override
  Future<List<Cargo>> forUser(String uid) async {
    await _sync(uid);
    return super.forUser(uid);
  }

  @override
  Future<List<({Cargo cargo, String name, String phone})>> withOwners() async {
    await _sync(null);
    return super.withOwners();
  }

  Future<void> _reserve(Transaction tx, Cargo c) async {
    final ref = codes.doc(c.trackingCode);
    if ((await tx.get(ref)).exists) throw DuplicateCode();
    tx.set(ref, {'id': c.id});
  }

  Future<void> _uploadRegistered(String uid) async {
    final rows = await db.query(
      'cargo',
      where: 'user_id=? AND synced=0 AND status=?',
      whereArgs: [uid, CargoStatus.registered.name],
    );
    for (final row in rows) {
      final c = Cargo.fromMap(row);
      final date = (await history(c.id)).first.changedAt;
      if (c.description.isEmpty) c.description = 'Тайлбар бүртгээгүй';
      try {
        await _insert(c, Timestamp.fromDate(date));
      } on DuplicateCode {
        continue;
      }
    }
  }

  @override
  Future<void> create(Cargo cargo) =>
      _insert(cargo, FieldValue.serverTimestamp());

  Future<void> _insert(Cargo c, Object date) =>
      store.runTransaction((tx) async {
        await _reserve(tx, c);
        tx.set(cargo.doc(c.id), {
          ...c.toMap(),
          'history': {c.status.name: date},
        });
      });

  Future<void> _change(
    String id,
    void Function(Cargo) change, {
    bool remove = false,
  }) async {
    final local = await db.query('cargo', where: 'id=?', whereArgs: [id]);
    if (local.single['synced'] == 0) {
      final c = Cargo.fromMap(local.single);
      change(c);
      if (remove) return super.delete(id, owner: c.userId);
      if (c.status == CargoStatus.registered) {
        await _insert(
          c,
          Timestamp.fromDate((await history(id)).first.changedAt),
        );
        return;
      }
      if (c.status.name != local.single['status']) {
        return super.advanceTo(id, c.status);
      }
      return super.registerWeight(id, c.weightKg!);
    }
    final ref = cargo.doc(id);
    await store.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null) throw StateError('Missing cargo');
      final c = Cargo.fromMap(data);
      final code = c.trackingCode;
      final status = c.status;
      change(c);
      if (remove || code != c.trackingCode) {
        if (!remove) await _reserve(tx, c);
        tx.delete(codes.doc(code));
      }
      if (remove) {
        tx.delete(ref);
        return;
      }
      tx.update(ref, {
        ...c.toMap(),
        if (status != c.status)
          'history.${c.status.name}': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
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
  @override
  Future<void> delete(String id, {String? owner}) => _change(id, (c) {
    if (c.userId != owner || !c.canDelete) throw StateError('Cannot delete');
  }, remove: true);
  @override
  Future<void> registerWeight(String id, double kg) =>
      _change(id, (c) => c.registerWeight(kg));
  @override
  Future<void> advanceTo(String id, CargoStatus status) =>
      _change(id, (c) => c.advanceTo(status));
}
