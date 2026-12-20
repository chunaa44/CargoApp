import 'package:cargo_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Home route shows the Mongolian empty state', (tester) async {
    await tester.pumpWidget(const CargoApp());
    await tester.pumpAndSettle();
    expect(find.text('Ачаа хянах'), findsOneWidget);
    expect(find.text('Миний ачаа'), findsOneWidget);
    expect(find.text('Бүртгэлтэй ачаа байхгүй байна.'), findsOneWidget);
  });
}
