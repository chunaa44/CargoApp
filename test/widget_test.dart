import 'package:cargo_app/main.dart';
import 'package:cargo_app/models/app_user.dart';
import 'package:cargo_app/models/user_role.dart';
import 'package:cargo_app/repositories/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class FakeAuth implements AuthRepository {
  AppUser? session;
  @override
  Future<AppUser?> restore() async => session;
  @override
  Future<AppUser> register(String phone, String password, String name) async =>
      session = AppUser(id: '1', name: name, phone: phone);
  @override
  Future<AppUser> login(String phone, String password) async {
    if (password != '123456') throw StateError('Rejected');
    return register(phone, password, 'Бат');
  }

  @override
  Future<void> logout() async {
    session = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Internal email requires a valid phone', () {
    expect(AuthRepository.emailFor('91234567'), '91234567@cargo.invalid');
    expect(() => AuthRepository.emailFor('51234567'), throwsFormatException);
  });
  testWidgets('Protected routes, registration and logout', (tester) async {
    final fake = FakeAuth();
    await tester.pumpWidget(CargoApp(auth: fake));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Form)));
    router.go('/admin');
    await tester.pumpAndSettle();
    expect(find.text('Нэвтрэх'), findsOneWidget);
    await tester.tap(find.text('Шинээр бүртгүүлэх'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Бүртгүүлэх'));
    await tester.pumpAndSettle();
    expect(find.textContaining('6 тэмдэгт'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Бат');
    await tester.enterText(find.byType(TextFormField).at(1), '91234567');
    await tester.enterText(find.byType(TextFormField).last, '123456');
    await tester.tap(find.byTooltip('Нууц үг харах'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Нууц үг нуух'), findsOneWidget);
    await tester.tap(find.text('Бүртгүүлэх'));
    await tester.pumpAndSettle();
    expect(fake.session?.name, 'Бат');
    expect(fake.session?.role, UserRole.user);
    router.go('/admin');
    await tester.pumpAndSettle();
    expect(find.text('Миний ачаа'), findsOneWidget);
    expect(find.text('Бүртгэлтэй ачаа байхгүй байна.'), findsOneWidget);
    await tester.tap(find.text('Гарах'));
    await tester.pumpAndSettle();
    expect(fake.session, isNull);
    expect(find.text('Нэвтрэх'), findsOneWidget);
  });
  testWidgets('Admin session restored', (tester) async {
    await tester.pumpWidget(
      CargoApp(
        auth: FakeAuth()
          ..session = AppUser(id: '2', phone: '81234567', role: UserRole.admin),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Админы самбар'), findsOneWidget);
  });
}
