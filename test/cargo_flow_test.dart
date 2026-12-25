import 'package:cargo_app/data/database_helper.dart';
import 'package:cargo_app/main.dart';
import 'package:cargo_app/models/app_user.dart';
import 'package:cargo_app/models/cargo.dart';
import 'package:cargo_app/models/cargo_status.dart';
import 'package:cargo_app/models/cargo_status_history.dart';
import 'package:cargo_app/models/user_role.dart';
import 'package:cargo_app/providers/cargo_provider.dart';
import 'package:cargo_app/repositories/cargo_repository.dart';
import 'package:cargo_app/repositories/user_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'widget_test.dart' show FakeAuth;

final user = AppUser(id: 'a', phone: '91111111');
final other = AppUser(id: 'b', phone: '82222222');
final admin = AppUser(id: 'c', phone: '73333333', role: UserRole.admin);

class ScreenRepo implements CargoRepository {
  final rows = <Cargo>[];
  @override
  Future<List<Cargo>> forUser(String uid) async => rows;
  @override
  Future<void> create(Cargo cargo) async => rows.add(cargo);
  @override
  Future<List<({Cargo cargo, String name, String phone})>> withOwners() async =>
      [for (final c in rows) (cargo: c, name: 'Бат', phone: user.phone)];
  @override
  Future<List<CargoStatusHistory>> history(String id) async => [
    CargoStatusHistory(
      cargoId: id,
      status: CargoStatus.registered,
      changedAt: DateTime(2026, 12, 22, 10, 30),
    ),
  ];
  @override
  Future<void> delete(String id, {String? owner}) async {
    rows.removeWhere((c) => c.id == id && c.userId == owner);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  sqfliteFfiInit();
  test(
    'SQLite sessions isolate cargo, enforce roles and retain history',
    () async {
      final db = await DatabaseHelper.open(factory: databaseFactoryFfi);
      addTearDown(db.close);
      for (final u in [user, other, admin]) {
        await UserRepository(db).save(u);
      }
      final repo = CargoRepository(db);
      final p = CargoProvider(repo);
      addTearDown(p.dispose);
      Future<void> login(AppUser u) async {
        p.setSession(u);
        expect(p.items, isEmpty);
        while (p.loading) {
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
        expect(p.failed, isFalse);
      }

      await login(user);
      await p.register('abcd1234');
      final first = p.items.single;
      expect(first.userId, user.id);
      expect(first.trackingCode, 'ABCD1234');
      expect(() => p.advance(first), throwsStateError);
      expect(() => p.weigh(first, 2), throwsStateError);
      await login(other);
      expect(() => p.delete(first), throwsStateError);
      expect(() => p.history(first), throwsStateError);
      expect(() => p.edit(first, 'abcdef12'), throwsStateError);
      await expectLater(p.register('Abcd1234'), throwsA(isA<DuplicateCode>()));
      await p.register('other123');
      await expectLater(
        p.edit(p.items.single, 'abcd1234'),
        throwsA(isA<DuplicateCode>()),
      );
      await p.edit(p.items.single, 'edited12');
      expect(p.items.single.trackingCode, 'EDITED12');
      await login(admin);
      expect(p.items, hasLength(2));
      expect(p.filter('822', null).single.userId, other.id);
      Cargo current() => p.filter('abc', null).single;
      expect(() => p.delete(current()), throwsStateError);
      expect(() => p.register('abcd5678'), throwsStateError);
      await expectLater(p.weigh(current(), 2), throwsStateError);
      await p.advance(current());
      expect(() => p.advance(current()), throwsStateError);
      await p.weigh(current(), 1);
      await p.weigh(current(), 2);
      expect(p.total, 6800);
      expect(current().priceMnt, 6800);
      await p.advance(current());
      expect(p.filter('', CargoStatus.transporting), hasLength(1));
      await expectLater(p.weigh(current(), 1), throwsStateError);
      await p.advance(current());
      await p.advance(current());
      expect(
        (await p.history(current())).map((e) => e.status),
        CargoStatus.values,
      );
      expect(p.total, 0);
      await login(other);
      final id = p.items.single.id;
      await p.delete(p.items.single);
      expect(await repo.history(id), isEmpty);
      p.setSession(null);
      expect(p.items, isEmpty);
    },
  );

  testWidgets('Register, open timeline and cancel deletion', (t) async {
    final repo = ScreenRepo();
    await t.pumpWidget(CargoApp(auth: FakeAuth()..session = user, cargo: repo));
    await t.pumpAndSettle();
    await t.tap(find.byType(FloatingActionButton));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'abc12345');
    await t.enterText(find.byType(TextFormField).last, 'Гутал');
    await t.tap(find.text('Хадгалах'));
    await t.pumpAndSettle();
    await t.tap(find.text('ABC12345'));
    await t.pumpAndSettle();
    expect(find.text('Гутал'), findsOneWidget);
    expect(find.text('2026-12-22 10:30'), findsOneWidget);
    await t.tap(find.text('Устгах'));
    await t.pumpAndSettle();
    await t.tap(find.text('Болих'));
    await t.pumpAndSettle();
    expect(find.text('ABC12345'), findsOneWidget);
    await t.tap(find.text('Устгах'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Устгах'));
    await t.pumpAndSettle();
    expect(find.text('Бүртгэлтэй ачаа байхгүй байна.'), findsOneWidget);
  });
  testWidgets('Narrow dashboard filters by phone and status', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final repo = ScreenRepo()
      ..rows.add(
        Cargo(id: 'a', userId: user.id, trackingCode: '12345678901234567890'),
      );
    await t.pumpWidget(
      CargoApp(auth: FakeAuth()..session = admin, cargo: repo),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '800');
    await t.pumpAndSettle();
    expect(find.text('Тохирох ачаа олдсонгүй.'), findsOneWidget);
    await t.enterText(find.byType(TextField), '9111');
    await t.pumpAndSettle();
    expect(find.text('Утас: 91111111'), findsOneWidget);
    await t.tap(find.text('Олгосон · 0'));
    await t.pumpAndSettle();
    expect(find.text('Тохирох ачаа олдсонгүй.'), findsOneWidget);
  });
  testWidgets('Admin sees counts and cannot transport without weight', (
    t,
  ) async {
    final repo = ScreenRepo()
      ..rows.add(
        Cargo(id: '1', userId: user.id, trackingCode: 'abc12345')
          ..advanceTo(CargoStatus.atWarehouse),
      );
    await t.pumpWidget(
      CargoApp(auth: FakeAuth()..session = admin, cargo: repo),
    );
    await t.pumpAndSettle();
    expect(find.text('Агуулахад ирсэн · 1'), findsOneWidget);
    await t.tap(find.text('Утас: 91111111'));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await t.tap(find.text('Жин бүртгэх'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '2');
    await t.pump();
    expect(find.text('Төлбөр: 6800 ₮'), findsOneWidget);
  });
}
