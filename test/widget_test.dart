import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helink/core/hel_link_strings.dart';
import 'package:helink/main.dart';

void main() {
  testWidgets('HELINK affiche son écran de démarrage',
      (WidgetTester tester) async {
    await tester.pumpWidget(const HelinkApp());
    // Laisse le temps de charger les traductions.
    await tester.pump();

    expect(find.text('HELINK'), findsOneWidget);

    // Retire l'écran avant la fin de sa minuterie : Supabase n'est pas
    // initialisé pendant les tests.
    await tester.pumpWidget(const SizedBox());
  });

  test('les textes de connexion sont traduits', () {
    for (final locale in HelinkStrings.supportedLocales) {
      final strings = HelinkStrings(locale);
      for (final key in ['sign_in', 'sign_up', 'delete', 'share']) {
        expect(strings.text(key), isNot(key));
      }
    }
  });
}
