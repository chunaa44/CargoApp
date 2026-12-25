import 'package:cargo_app/data/database_helper.dart';
import 'package:cargo_app/models/app_user.dart';
import 'package:cargo_app/models/cargo.dart';
import 'package:cargo_app/models/cargo_status.dart';
import 'package:cargo_app/repositories/cargo_repository.dart';
import 'package:cargo_app/repositories/user_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  late CargoRepository repo;
  Cargo item(String id, {String uid = 'u'}) =>
      Cargo(id: id, userId: uid, trackingCode: 'ab123456');
  setUp(() async {
    db = await DatabaseHelper.open(factory: databaseFactoryFfi);
    repo = CargoRepository(db);
    await UserRepository(db).save(AppUser(id: 'u', phone: '81234567'));
  });
  tearDown(() => db.close());
  test('Upgrade retains old users, cargo and timestamps', () async {
    await repo.create(item('1'));
    final before = (await repo.history('1')).single.changedAt;
    await db.execute('ALTER TABLE users DROP COLUMN name');
    await db.execute('ALTER TABLE cargo DROP COLUMN description');
    await db.execute('ALTER TABLE cargo DROP COLUMN synced');
    await DatabaseHelper.upgrade(db, 1, 2);
    expect((await UserRepository(db).find('u'))!.phone, '81234567');
    expect((await repo.history('1')).single.changedAt, before);
    await UserRepository(db)
        .save(AppUser(id: 'u', phone: '81234567', name: 'Бат'));
    await repo.editTrackingCode(
      '1',
      'ab123456',
      owner: 'u',
      description: 'Гутал',
    );
    final row = (await repo.withOwners()).single;
    expect(row.name, 'Бат');
    expect(row.cargo.description, 'Гутал');
  });
  test('Foreign keys, unique codes and cascade', () async {
    expect((await UserRepository(db).find('u'))!.phone, '81234567');
    await expectLater(
      repo.create(item('1', uid: 'missing')),
      throwsA(isA<DatabaseException>()),
    );
    await repo.create(item('1'));
    await expectLater(
      repo.create(item('2')),
      throwsA(isA<DatabaseException>()),
    );
    expect(await repo.history('1'), hasLength(1));
    await repo.delete('1');
    expect(await repo.history('1'), isEmpty);
  });
  test('Stored state enforces warehouse and weight rules', () async {
    await repo.create(item('1'));
    await repo.advanceTo('1', CargoStatus.atWarehouse);
    await expectLater(repo.delete('1'), throwsStateError);
    await expectLater(
      repo.advanceTo('1', CargoStatus.transporting),
      throwsStateError,
    );
    await repo.registerWeight('1', 2);
    await repo.advanceTo('1', CargoStatus.transporting);
    expect((await repo.forUser('u')).single.priceMnt, 6800);
    final history = await repo.history('1');
    expect(history.map((e) => e.status), CargoStatus.values.take(3));
    expect(history.first.changedAt.isUtc, isTrue);
  });
  test('History failure rolls back both creation and advancement', () async {
    const trigger =
        """CREATE TRIGGER reject_history BEFORE INSERT ON cargo_status_history
 BEGIN SELECT RAISE(ABORT,'history error'); END""";
    await db.execute(trigger);
    await expectLater(
      repo.create(item('1')),
      throwsA(isA<DatabaseException>()),
    );
    expect(await repo.forUser('u'), isEmpty);
    await db.execute('DROP TRIGGER reject_history');
    await repo.create(item('1'));
    await db.execute(trigger);
    await expectLater(
      repo.advanceTo('1', CargoStatus.atWarehouse),
      throwsA(isA<DatabaseException>()),
    );
    expect((await repo.forUser('u')).single.status, CargoStatus.registered);
    expect(await repo.history('1'), hasLength(1));
  });
}
