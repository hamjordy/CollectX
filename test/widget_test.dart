// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:collectx/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> launchCollectX(WidgetTester tester) async {\n  await tester.pumpWidget(const CollectXApp());\n  await tester.pump(const Duration(milliseconds: 3100));\n  await tester.pumpAndSettle();\n}\n\nvoid main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dashboard displays CollectX identity and entry point', (tester) async {
    await tester.pumpWidget(const CollectXApp());
    await tester.pumpAndSettle();

    expect(find.text('COLLECT'), findsOneWidget);
    expect(find.text('YOUR COLLECTION.\nYOUR LEGACY.'), findsOneWidget);
    expect(find.text('Add a card'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Digital binders'), 300);
    expect(find.text('Digital binders'), findsOneWidget);
  });

  testWidgets('bottom navigation opens collection and scanner screens', (tester) async {
    await tester.pumpWidget(const CollectXApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Collection').last);
    await tester.pumpAndSettle();
    expect(find.text('MY COLLECTION'), findsOneWidget);
    expect(find.text('Your vault is waiting'), findsOneWidget);

    await tester.tap(find.text('Scan').last);
    await tester.pumpAndSettle();
    expect(find.text('Card scanner'), findsOneWidget);
    expect(find.textContaining('not connected yet'), findsOneWidget);
  });

  testWidgets('user can add a card to the collection', (tester) async {
    await tester.pumpWidget(const CollectXApp());
    await tester.pumpAndSettle();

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
