// ignore_for_file: deprecated_member_use

import 'package:collectx/main.dart';
import 'package:collectx/auth/collectx_auth_gate.dart';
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
      condition: 'Excellent',
      purchasePrice: 12.5,
      notes: 'Signed by artist',
      storageLocation: 'Binder A / Page 2',
      updatedAt: '2026-12-25T08:00:00.000Z',
    );

    final restored = CollectXCard.fromJson(card.toJson());
    expect(restored.cardId, '57069');
    expect(restored.language, 'en');
    expect(restored.rarity, 'Illustration Rare');
    expect(restored.variant, 'default');
    expect(restored.setName, '151');
    expect(restored.condition, 'Excellent');
    expect(restored.purchasePrice, 12.5);
    expect(restored.notes, 'Signed by artist');
    expect(restored.storageLocation, 'Binder A / Page 2');
    expect(restored.updatedAt, '2026-12-25T08:00:00.000Z');
  });

  test('collection CSV export escapes fields and includes valuation metadata', () {
    const card = CollectXCard(
      name: 'Pikachu, "Illustration"',
      game: 'Pokémon',
      setName: '151',
      number: '025',
      quantity: 2,
      language: 'en',
      condition: 'Near Mint',
      purchasePrice: 3.5,
      marketValue: 8.25,
      notes: 'Stored, safely',
      storageLocation: 'Binder A',
    );

    final csv = collectxCardsToCsv([card]);
    expect(csv, contains('"Name","Game","Set","Card number"'));
    expect(csv, contains('"Pikachu, ""Illustration"""'));
    expect(csv, contains('"2"'));
    expect(csv, contains('"3.50","8.25"'));
    expect(csv, contains('"Stored, safely","Binder A"'));
  });

  test('set progress groups by game and set and counts copies separately', () {
    const cards = [
      CollectXCard(name: 'Pikachu', game: 'Pokémon', setName: '151', number: '025', quantity: 2),
      CollectXCard(name: 'Mew', game: 'Pokémon', setName: '151', number: '151', quantity: 1),
      CollectXCard(name: 'Luffy', game: 'One Piece', setName: '151', number: '001', quantity: 3),
      CollectXCard(name: 'Loose card', game: 'Pokémon', setName: '', number: '', quantity: 1),
    ];

    final progress = collectxSetProgress(cards);
    expect(progress, hasLength(2));
    expect(progress[0].game, 'One Piece');
    expect(progress[0].uniqueEntries, 1);
    expect(progress[0].totalCopies, 3);
    expect(progress[1].game, 'Pokémon');
    expect(progress[1].setName, '151');
    expect(progress[1].uniqueEntries, 2);
    expect(progress[1].numberedEntries, 2);
    expect(progress[1].totalCopies, 3);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('multiple named collections can be created and selected', (tester) async {
    await launchCollectX(tester);
    await tester.tap(find.text('Collection').last);
    await tester.pumpAndSettle();

    expect(find.text('My Collection'), findsOneWidget);
    await tester.tap(find.byTooltip('Create collection'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'One Piece Vault');
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();

    expect(find.text('One Piece Vault'), findsOneWidget);
    expect(find.text('Your vault is waiting'), findsOneWidget);

    final selector = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Collection').last);
    await tester.pumpAndSettle();
    expect(find.text('My Collection'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const CollectXApp(backendEnabled: false));
    await tester.pump(const Duration(milliseconds: 3100));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Collection').last);
    await tester.pumpAndSettle();
    expect(find.text('One Piece Vault'), findsOneWidget);
  });

  testWidgets('wishlist stores multi-TCG targets and moves a card into collection', (tester) async {
    await launchCollectX(tester);

    await tester.scrollUntilVisible(find.text('Wishlist'), 300);
    await tester.tap(find.text('Wishlist').last);
    await tester.pumpAndSettle();
    expect(find.text('Your wishlist is waiting'), findsOneWidget);

    await tester.tap(find.text('Add card'));
    await tester.pumpAndSettle();
    final dialogDropdowns = find.descendant(of: find.byType(AlertDialog), matching: find.byType(DropdownButton<String>));
    final gameDropdown = dialogDropdowns.first;
    await tester.ensureVisible(gameDropdown);
    await tester.tap(gameDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('One Piece').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Monkey D. Luffy');
    await tester.enterText(find.byType(TextFormField).at(1), 'Awakening of the New Era');
    await tester.enterText(find.byType(TextFormField).at(2), 'OP05-119');
    await tester.enterText(find.byType(TextFormField).at(3), '42.50');
    await tester.enterText(find.byType(TextFormField).at(4), 'Secret rare');
    final priorityDropdown = dialogDropdowns.at(1);
    await tester.ensureVisible(priorityDropdown);
    await tester.tap(priorityDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('High').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add card').last);
    await tester.pumpAndSettle();

    expect(find.text('Monkey D. Luffy'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Target €42.50'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    final savedWishlist = preferences.getString('collectx.wishlist.v1')!;
    expect(savedWishlist, contains('Monkey D. Luffy'));
    expect(savedWishlist, contains('OP05-119'));
    expect(savedWishlist, contains('"targetPrice":42.5'));

    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Move to collection'));
    await tester.tap(find.text('Move to collection'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to collection').last);
    await tester.pumpAndSettle();

    expect(find.text('Monkey D. Luffy'), findsNothing);
    final savedCollection = preferences.getString('collectx.cards.v1')!;
    expect(savedCollection, contains('Monkey D. Luffy'));
    expect(preferences.getString('collectx.wishlist.v1'), '[]');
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

  testWidgets('sign-in form validates input without making a network request', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: CollectXSignInPage(
        homeBuilder: (_) => const Scaffold(body: Text('Signed in dashboard')),
        offlineBuilder: (_) => const Scaffold(body: Text('Offline dashboard')),
      ),
    ));

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address and a password of at least 8 characters.'), findsOneWidget);
    await tester.tap(find.text('New to CollectX? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('sign-in screen keeps offline collection entry available', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: CollectXSignInPage(
        homeBuilder: (_) => const Scaffold(body: Text('Signed in dashboard')),
        offlineBuilder: (_) => const Scaffold(body: Text('Offline dashboard')),
      ),
    ));

    await tester.tap(find.text('Continue offline'));
    await tester.pumpAndSettle();
    expect(find.text('Offline dashboard'), findsOneWidget);
  });

  testWidgets('digital binders screen creates and persists a named binder', (tester) async {
    await launchCollectX(tester);

    await tester.tap(find.text('Binders').last);
    await tester.pumpAndSettle();
    expect(find.text('Digital binders'), findsOneWidget);
    expect(find.text('Your first binder starts here'), findsOneWidget);

    await tester.tap(find.text('Create your first binder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'My Pokémon binder');
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();

    expect(find.text('My Pokémon binder'), findsOneWidget);
    expect(find.text('0 cards'), findsOneWidget);
    final storedBinders = await SharedPreferences.getInstance();
    expect(storedBinders.getString('collectx.binders.v1'), contains('My Pokémon binder'));
  });

  testWidgets('digital binders can be duplicated with their cards retained', (tester) async {
    await launchCollectX(tester);

    await tester.tap(find.text('Binders').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create your first binder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Trade binder');
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate').last);
    await tester.pumpAndSettle();

    expect(find.text('Trade binder'), findsOneWidget);
    expect(find.text('Trade binder (copy)'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('collectx.binders.v1'), contains('Trade binder (copy)'));
  });

  testWidgets('binder customization saves description and cover preset', (tester) async {
    await launchCollectX(tester);

    await tester.tap(find.text('Binders').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create your first binder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Display binder');
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customize').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'My showcase collection');
    await tester.tap(find.text('Cover style'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Midnight Gold').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    expect(find.text('My showcase collection'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('collectx.binders.v1')!;
    expect(saved, contains('My showcase collection'));
    expect(saved, contains('"coverStyle":1'));
  });

  testWidgets('collector can view and edit saved card metadata', (tester) async {
    await launchCollectX(tester);

    await tester.tap(find.text('Add a card'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Pikachu');
    await tester.enterText(find.byType(TextFormField).at(4), '2.50');
    await tester.enterText(find.byType(TextFormField).at(5), '5.00');
    await tester.enterText(find.byType(TextFormField).at(6), 'Binder A / Page 2');
    await tester.enterText(find.byType(TextFormField).at(7), 'First edition copy');
    await tester.tap(find.text('Add card'));
    await tester.pumpAndSettle();
    // The add confirmation snackbar overlays the lower card row in the test viewport.
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);
    expect(find.textContaining('Paid: €2.50 each'), findsOneWidget);
    expect(find.textContaining('Market estimate: €5.00 each'), findsOneWidget);
    expect(find.textContaining('Stored: Binder A / Page 2'), findsOneWidget);
    expect(find.textContaining('Note: First edition copy'), findsOneWidget);

    final editButton = find.widgetWithIcon(IconButton, Icons.edit_outlined);
    await tester.ensureVisible(editButton);
    await tester.tap(editButton);
    await tester.pumpAndSettle();
    expect(find.text('Edit card details'), findsOneWidget);
    expect(find.text('First edition copy'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'Updated collector note');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Note: Updated collector note'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('collectx.cards.v1'), contains('Updated collector note'));
    expect(prefs.getString('collectx.cards.v1'), contains('"marketValue":5.0'));

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('€5.00'), findsOneWidget);
    expect(find.text('+€2.50'), findsOneWidget);
  });

  testWidgets('collection filters cards by condition', (tester) async {
    await launchCollectX(tester);

    await tester.tap(find.text('Add a card'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Pikachu');
    await tester.tap(find.text('Add card'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Collection').last);
    await tester.pumpAndSettle();
    expect(find.text('Pikachu'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Played').last);
    await tester.pumpAndSettle();
    expect(find.text('No matching cards'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Near Mint').last);
    await tester.pumpAndSettle();
    expect(find.text('Pikachu'), findsOneWidget);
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
