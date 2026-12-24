// ignore_for_file: deprecated_member_use

import 'package:collectx/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> launchCollectX(WidgetTester tester) async {
  await tester.pumpWidget(const CollectXApp(backendEnabled: false));
  await tester.pump(const Duration(milliseconds: 3100));
  await tester.pumpAndSettle();
}

void main() {
  test('CollectXCard keeps scanner printing metadata through local storage', () {
    const card = CollectXCard(
      name: 'Pikachu',
      game: 'Pokémon',
      setName: '151',
      number: '025',
      quantity: 1,
      cardId: '57069',
      language: 'en',
      rarity: 'Illustration Rare',
      variant: 'default',
    );

    final restored = CollectXCard.fromJson(card.toJson());
    expect(restored.cardId, '57069');
    expect(restored.language, 'en');
    expect(restored.rarity, 'Illustration Rare');
    expect(restored.variant, 'default');
    expect(restored.setName, '151');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dashboard displays CollectX identity and entry point', (tester) async {
    await launchCollectX(tester);

    expect(find.text('COLLECT'), findsOneWidget);
    expect(find.text('YOUR COLLECTION.\nYOUR LEGACY.'), findsOneWidget);
    expect(find.text('Add a card'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Digital binders'), 300);
    expect(find.text('Digital binders'), findsOneWidget);
  });

  testWidgets('bottom navigation opens collection and scanner screens', (tester) async {
    await launchCollectX(tester);

    await tester.tap(find.text('Collection').last);
    await tester.pumpAndSettle();
    expect(find.text('MY COLLECTION'), findsOneWidget);
    expect(find.text('Your vault is waiting'), findsOneWidget);

    await tester.tap(find.text('Catalogue').last);
    await tester.pumpAndSettle();
    expect(find.text('POKÉWALLET CATALOGUE'), findsOneWidget);

    await tester.tap(find.text('Scan').last);
    await tester.pumpAndSettle();
    expect(find.text('Card scanner'), findsOneWidget);
    expect(find.text('Scan with Valo.Vision'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
  });

  testWidgets('user can add a card to the collection', (tester) async {
    await launchCollectX(tester);

    await tester.tap(find.text('Add a card'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Pikachu');
    await tester.tap(find.text('Add card'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Collection').last);
    await tester.pumpAndSettle();
    expect(find.text('Pikachu'), findsOneWidget);
    expect(find.textContaining('Pokémon'), findsOneWidget);
  });
}
