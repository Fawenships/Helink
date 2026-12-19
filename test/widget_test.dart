import 'package:flutter_test/flutter_test.dart';
import 'package:helink/main.dart';

void main() {
  testWidgets('HELINK affiche son écran d’accueil',
      (WidgetTester tester) async {
    await tester.pumpWidget(const HelinkApp());

    expect(find.text('HELINK'), findsOneWidget);
    expect(find.text('Bienvenue sur HELINK'), findsOneWidget);
    expect(find.text('Explorer HELINK'), findsOneWidget);
  });
}