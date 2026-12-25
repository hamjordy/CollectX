// The Flutter SDK currently flags the stable Material library import as deprecated.
// Keep the supported Material widgets while the SDK migration path is clarified.
// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/collectx_auth_gate.dart';
import 'catalog/pokewallet_catalog_page.dart';
import 'binders/collectx_binder_page.dart';
import 'collection/collection_cloud_sync.dart';
import 'theme/collectx_colors.dart';
import 'scanner/valo_scanner_page.dart';
import 'wishlist/collectx_wishlist_page.dart';

const collectxSupabaseUrl = 'https://bcsynyzmgboxkbhuicgu.supabase.co';
const collectxPublishableKey = 'sb_publishable_TBfp10v7ftZk3hh5O5PncQ_G2dj49F0';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: collectxSupabaseUrl, publishableKey: collectxPublishableKey);
  runApp(const CollectXApp());
}

class CollectXApp extends StatelessWidget {
  const CollectXApp({super.key, this.backendEnabled = true});
  final bool backendEnabled;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CollectX',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: CollectXColors.midnight,
          colorScheme: const ColorScheme.dark(
            primary: CollectXColors.purple,
            secondary: CollectXColors.cyan,
            surface: CollectXColors.anthracite,
          ),
          useMaterial3: true,
        ),
        home: CollectXSplashScreen(backendEnabled: backendEnabled),
      );
}


class CollectXSplashScreen extends StatefulWidget {
  const CollectXSplashScreen({super.key, this.backendEnabled = true});
  final bool backendEnabled;

  @override
  State<CollectXSplashScreen> createState() => _CollectXSplashScreenState();
}

class _CollectXSplashScreenState extends State<CollectXSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.12, 0.82, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _scale = Tween<double>(begin: 0.82, end: 1)
      .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 2800), _enterApp);
  }

  void _enterApp() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => widget.backendEnabled
            ? CollectXAuthGate(
                homeBuilder: (_) => const CollectionHomePage(authEnabled: true),
                offlineBuilder: (_) => const CollectionHomePage(),
              )
            : const CollectionHomePage(),
        transitionDuration: const Duration(milliseconds: 550),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: CollectXColors.midnight,
        body: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.18),
                    radius: 1.05,
                    colors: [
                      CollectXColors.purple.withValues(alpha: 0.20),
                      CollectXColors.midnight,
                      const Color(0xFF05060B),
                    ],
                    stops: const [0, 0.58, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -105,
              right: -90,
              child: _SplashGlow(color: CollectXColors.cyan.withValues(alpha: 0.10), size: 280),
            ),
            Positioned(
              bottom: -130,
              left: -100,
              child: _SplashGlow(color: CollectXColors.purple.withValues(alpha: 0.16), size: 330),
            ),
            SafeArea(
              child: Center(
                child: FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [CollectXColors.purple, CollectXColors.cyan],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: CollectXColors.purple.withValues(alpha: 0.34),
                                blurRadius: 42,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.close_rounded, size: 68, color: CollectXColors.midnight),
                        ),
                        const SizedBox(height: 30),
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 5),
                            children: [
                              TextSpan(text: 'COLLECT', style: TextStyle(color: CollectXColors.white)),
                              TextSpan(text: 'X', style: TextStyle(color: CollectXColors.cyan)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),
                        const Text(
                          'YOUR COLLECTION. YOUR LEGACY.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: CollectXColors.gold,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.2,
                          ),
                        ),
                        const SizedBox(height: 58),
                        SizedBox(
                          width: 112,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: const LinearProgressIndicator(
                              minHeight: 3,
                              backgroundColor: Color(0x332D2E3D),
                              valueColor: AlwaysStoppedAnimation<Color>(CollectXColors.cyan),
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        const Text(
                          'PREPARING YOUR VAULT',
                          style: TextStyle(color: CollectXColors.muted, fontSize: 9, letterSpacing: 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 28,
              child: SafeArea(
                child: TextButton(
                  onPressed: _enterApp,
                  child: const Text(
                    'SKIP INTRO',
                    style: TextStyle(color: CollectXColors.muted, fontSize: 10, letterSpacing: 1.8),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class _SplashGlow extends StatelessWidget {
  const _SplashGlow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}

class CollectXCard {
  const CollectXCard({
    required this.name,
    required this.game,
    required this.setName,
    required this.number,
    required this.quantity,
    this.cardId = '',
    this.language = '',
    this.rarity = '',
    this.variant = '',
    this.condition = 'Near Mint',
    this.purchasePrice = 0,
    this.marketValue = 0,
    this.notes = '',
    this.storageLocation = '',
    this.updatedAt = '',
  });

  final String name;
  final String game;
  final String setName;
  final String number;
  final int quantity;
  final String cardId;
  final String language;
  final String rarity;
  final String variant;
  final String condition;
  final double purchasePrice;
  final double marketValue;
  final String notes;
  final String storageLocation;
  final String updatedAt;

  Map<String, Object> toJson() => {
        'name': name,
        'game': game,
        'setName': setName,
        'number': number,
        'quantity': quantity,
        'cardId': cardId,
        'language': language,
        'rarity': rarity,
        'variant': variant,
        'condition': condition,
        'purchasePrice': purchasePrice,
        'marketValue': marketValue,
        'notes': notes,
        'storageLocation': storageLocation,
        'updatedAt': updatedAt,
      };

  factory CollectXCard.fromJson(Map<String, dynamic> json) => CollectXCard(
        name: json['name'] as String,
        game: json['game'] as String,
        setName: (json['setName'] as String?) ?? '',
        number: (json['number'] as String?) ?? '',
        quantity: (json['quantity'] as int?) ?? 1,
        cardId: (json['cardId'] as String?) ?? '',
        language: (json['language'] as String?) ?? '',
        rarity: (json['rarity'] as String?) ?? '',
        variant: (json['variant'] as String?) ?? '',
        condition: (json['condition'] as String?) ?? 'Near Mint',
        purchasePrice: (json['purchasePrice'] as num?)?.toDouble() ?? 0,
        marketValue: (json['marketValue'] as num?)?.toDouble() ?? 0,
        notes: (json['notes'] as String?) ?? '',
        storageLocation: (json['storageLocation'] as String?) ?? '',
        updatedAt: (json['updatedAt'] as String?) ?? '',
      );
}

String collectxCardsToCsv(List<CollectXCard> cards) {
  String cell(Object value) {
    final text = value.toString();
    return '"${text.replaceAll('"', '""')}"';
  }

  const headers = [
    'Name', 'Game', 'Set', 'Card number', 'Quantity', 'Card ID',
    'Language', 'Rarity', 'Variant', 'Condition', 'Purchase price',
    'Market estimate', 'Notes', 'Storage location',
  ];
  final rows = cards.map((card) => [
    card.name, card.game, card.setName, card.number, card.quantity,
    card.cardId, card.language, card.rarity, card.variant, card.condition,
    card.purchasePrice.toStringAsFixed(2), card.marketValue.toStringAsFixed(2),
    card.notes, card.storageLocation,
  ]);
  return '${headers.map(cell).join(',')}\r\n'
      '${rows.map((row) => row.map(cell).join(',')).join('\r\n')}';
}

class CollectXSetProgress {
  const CollectXSetProgress({
    required this.game,
    required this.setName,
    required this.uniqueEntries,
    required this.totalCopies,
    required this.numberedEntries,
  });

  final String game;
  final String setName;
  final int uniqueEntries;
  final int totalCopies;
  final int numberedEntries;
}

List<CollectXSetProgress> collectxSetProgress(List<CollectXCard> cards) {
  final groups = <String, List<CollectXCard>>{};
  for (final card in cards) {
    final set = card.setName.trim();
    if (set.isEmpty) continue;
    final key = '${card.game.toLowerCase()}::${set.toLowerCase()}';
    groups.putIfAbsent(key, () => []).add(card);
  }
  final progress = groups.values.map((items) {
    final first = items.first;
    return CollectXSetProgress(
      game: first.game,
      setName: first.setName,
      uniqueEntries: items.length,
      totalCopies: items.fold<int>(0, (sum, card) => sum + card.quantity),
      numberedEntries: items.where((card) => card.number.trim().isNotEmpty).length,
    );
  }).toList();
  progress.sort((a, b) {
    final gameOrder = a.game.compareTo(b.game);
    return gameOrder != 0 ? gameOrder : a.setName.compareTo(b.setName);
  });
  return progress;
}

class CollectionHomePage extends StatefulWidget {
  const CollectionHomePage({super.key, this.authEnabled = false});
  final bool authEnabled;

  @override
  State<CollectionHomePage> createState() => _CollectionHomePageState();
}

class _CollectionHomePageState extends State<CollectionHomePage> {
  static const _storageKey = 'collectx.cards.v1';
  static const _collectionsKey = 'collectx.collections.v1';
  static const _activeCollectionKey = 'collectx.collections.active.v1';
  int _selectedIndex = 0;
  List<Map<String, String>> _collections = [{'id': 'default', 'name': 'My Collection'}];
  String _activeCollectionId = 'default';
  String get _activeCardsKey => _activeCollectionId == 'default'
      ? _storageKey
      : 'collectx.cards.v1.collection.$_activeCollectionId';
  List<CollectXCard> _cards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedCollections = preferences.getString(_collectionsKey);
      if (savedCollections != null) {
        final decodedCollections = jsonDecode(savedCollections) as List<dynamic>;
        final restored = decodedCollections.whereType<Map>().map((item) => {
          'id': item['id'].toString(), 'name': item['name'].toString(),
        }).toList();
        if (restored.isNotEmpty) _collections = restored;
      }
      _activeCollectionId = preferences.getString(_activeCollectionKey) ?? 'default';
      if (!_collections.any((item) => item['id'] == _activeCollectionId)) {
        _activeCollectionId = _collections.first['id']!;
      }
      final raw = preferences.getString(_activeCardsKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _cards = decoded
            .map((item) => CollectXCard.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      // Keep the app usable if stored data is damaged or unavailable.
      _cards = [];
    }
    if (mounted) setState(() => _isLoading = false);
    if (widget.authEnabled) await _syncCloud(showFeedback: false);
  }

  Future<void> _saveCollectionIndex() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_collectionsKey, jsonEncode(_collections));
    await preferences.setString(_activeCollectionKey, _activeCollectionId);
  }

  Future<void> _selectCollection(String id) async {
    if (id == _activeCollectionId) return;
    await _saveCards();
    setState(() { _activeCollectionId = id; _isLoading = true; _cards = []; });
    final preferences = await SharedPreferences.getInstance();
    try {
      final raw = preferences.getString(_activeCardsKey);
      final decoded = raw == null ? <dynamic>[] : jsonDecode(raw) as List<dynamic>;
      _cards = decoded.map((item) => CollectXCard.fromJson(item as Map<String, dynamic>)).toList();
    } catch (_) {
      _cards = [];
    }
    await _saveCollectionIndex();
    if (mounted) setState(() => _isLoading = false);
    // Remote collection separation will be enabled after collection_id migration.
  }

  Future<void> _createCollection() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create collection'),
        content: TextField(controller: controller, autofocus: true, maxLength: 40,
          decoration: const InputDecoration(labelText: 'Collection name', hintText: 'e.g. One Piece')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Create')),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await _saveCards();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    setState(() {
      _collections = [..._collections, {'id': id, 'name': name}];
      _activeCollectionId = id;
      _cards = [];
      _isLoading = false;
    });
    await _saveCollectionIndex();
    await _saveCards();
  }

  Future<void> _syncCloud({bool showFeedback = true}) async {
    if (!widget.authEnabled || _activeCollectionId != 'default' ||
        Supabase.instance.client.auth.currentUser == null) {
      return;
    }
    try {
      final synced = await CollectionCloudSync(Supabase.instance.client).sync(
        _cards.map((card) => card.toJson()).toList(),
      );
      if (!mounted) return;
      setState(() {
        _cards = synced.map(CollectXCard.fromJson).toList();
      });
      await _saveCards();
      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Collection synced securely to your account.')),
        );
      }
    } catch (error) {
      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cloud sync unavailable. Your local collection is safe. Details: $error')),
        );
      }
    }
  }

  Future<void> _saveCards() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _activeCardsKey,
      jsonEncode(_cards.map((card) => card.toJson()).toList()),
    );
  }

  void _insertCard(CollectXCard card) {
    final existingIndex = _cards.indexWhere((existing) {
      if (existing.cardId.isNotEmpty && card.cardId.isNotEmpty) {
        return existing.cardId == card.cardId &&
            existing.language == card.language &&
            existing.variant == card.variant;
      }
      return existing.game == card.game &&
          existing.name.toLowerCase() == card.name.toLowerCase() &&
          existing.setName.toLowerCase() == card.setName.toLowerCase() &&
          existing.number == card.number &&
          existing.language == card.language &&
          existing.variant == card.variant;
    });

    setState(() {
      if (existingIndex < 0) {
        _cards = [..._cards, card];
      } else {
        final existing = _cards[existingIndex];
        final updated = CollectXCard(
          name: existing.name,
          game: existing.game,
          setName: existing.setName,
          number: existing.number,
          quantity: existing.quantity + card.quantity,
          cardId: existing.cardId.isNotEmpty ? existing.cardId : card.cardId,
          language: existing.language.isNotEmpty ? existing.language : card.language,
          rarity: existing.rarity.isNotEmpty ? existing.rarity : card.rarity,
          variant: existing.variant.isNotEmpty ? existing.variant : card.variant,
          condition: existing.condition,
          purchasePrice: existing.purchasePrice,
          marketValue: existing.marketValue,
          notes: existing.notes,
          storageLocation: existing.storageLocation,
          updatedAt: DateTime.now().toUtc().toIso8601String(),
        );
        _cards = [..._cards]..[existingIndex] = updated;
      }
    });
  }

  Future<void> _exportCollectionCsv() async {
    try {
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/collectx-collection.csv');
      await file.writeAsString('\uFEFF${collectxCardsToCsv(_cards)}', flush: true);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'CollectX collection backup',
        text: 'My CollectX collection export',
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed. Your collection is unchanged. $error')),
      );
    }
  }

  Future<void> _addCard() async {
    final card = await showDialog<CollectXCard>(
      context: context,
      builder: (_) => const _AddCardDialog(),
    );
    if (card == null) return;
    _insertCard(card);
    await _saveCards();
    await _syncCloud(showFeedback: false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${card.name} added to your collection')),
      );
    }
  }


  Future<void> _addRecognizedCard(Map<String, dynamic> card) async {
    final edition = card['edition'];
    final setName = edition is Map ? (edition['name']?.toString() ?? '') : '';
    final game = (card['game'] ?? 'pokemon').toString();
    final displayGame = switch (game) {
      'pokemon' => 'Pokémon',
      'onepiece' => 'One Piece',
      'yugioh' => 'Yu-Gi-Oh!',
      'magic' => 'Magic',
      'lorcana' => 'Lorcana',
      'vanguard' => 'Vanguard',
      _ => game,
    };
    final variants = card['variants'];
    final recognized = CollectXCard(
      name: (card['name'] ?? card['name_en'] ?? 'Unknown card').toString(),
      game: displayGame,
      setName: setName,
      number: (card['number'] ?? '').toString(),
      quantity: 1,
      cardId: (card['card_id'] ?? '').toString(),
      language: (card['language'] ?? '').toString(),
      rarity: (card['rarity'] ?? '').toString(),
      variant: variants is List ? variants.map((item) => item.toString()).join(', ') : '',
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _insertCard(recognized);
    await _saveCards();
    await _syncCloud(showFeedback: false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${recognized.name} added to your collection')),
      );
    }
  }

  Future<void> _openWishlist() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CollectXWishlistPage(
        onMoveToCollection: _moveWishlistToCollection,
        cloudClient: widget.authEnabled &&
                Supabase.instance.client.auth.currentSession != null
            ? Supabase.instance.client
            : null,
      ),
    ));
  }

  Future<void> _moveWishlistToCollection(CollectXWishlistItem item) async {
    _insertCard(CollectXCard(
      name: item.name,
      game: item.game,
      setName: item.setName,
      number: item.number,
      quantity: 1,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    ));
    await _saveCards();
    await _syncCloud(showFeedback: false);
  }

  Future<void> _editCard(int index) async {
    final updated = await showDialog<CollectXCard>(context: context, builder: (_) => _AddCardDialog(initialCard: _cards[index]));
    if (updated == null) return;
    setState(() => _cards = [..._cards]..[index] = updated);
    await _saveCards();
    await _syncCloud(showFeedback: false);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${updated.name} updated')));
  }

  Future<void> _removeCard(int index) async {
    final removed = _cards[index];
    setState(() => _cards = [..._cards]..removeAt(index));
    await _saveCards();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${removed.name} removed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(cards: _cards, isLoading: _isLoading, onAdd: _addCard, onWishlist: _openWishlist),
      _CollectionTab(
        cards: _cards, isLoading: _isLoading, onRemove: _removeCard, onEdit: _editCard,
        collections: _collections, activeCollectionId: _activeCollectionId,
        onSelectCollection: _selectCollection, onCreateCollection: _createCollection,
      ),
      const PokewalletCatalogPage(),
      ValoScannerPage(onCardConfirmed: _addRecognizedCard),
      CollectXBinderPage(cards: _cards.map((card) => card.toJson().cast<String, dynamic>()).toList()),
      _InfoTab(
        icon: Icons.person_outline,
        title: 'Your profile',
        description: 'Your CollectX profile and account settings will appear here.',
        onSignOut: widget.authEnabled ? () => Supabase.instance.client.auth.signOut() : null,
        onExport: _exportCollectionCsv,
      ),
    ];

    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _selectedIndex, children: pages)),
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton(
              onPressed: _addCard,
              backgroundColor: CollectXColors.purple,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        backgroundColor: CollectXColors.anthracite,
        indicatorColor: CollectXColors.purple.withValues(alpha: 0.22),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Collection'),
          NavigationDestination(icon: Icon(Icons.search_rounded), label: 'Catalogue'),
          NavigationDestination(icon: Icon(Icons.center_focus_weak), label: 'Scan'),
          NavigationDestination(icon: Icon(Icons.collections_bookmark_outlined), label: 'Binders'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.cards, required this.isLoading, required this.onAdd, required this.onWishlist});
  final List<CollectXCard> cards;
  final bool isLoading;
  final VoidCallback onAdd;
  final VoidCallback onWishlist;

  @override
  Widget build(BuildContext context) {
    final totalCards = cards.fold<int>(0, (sum, card) => sum + card.quantity);
    final invested = cards.fold<double>(0, (sum, card) => sum + card.purchasePrice * card.quantity);
    final valuedCards = cards.where((card) => card.marketValue > 0);
    final marketValue = valuedCards.fold<double>(0, (sum, card) => sum + card.marketValue * card.quantity);
    final valuedCost = valuedCards.fold<double>(0, (sum, card) => sum + card.purchasePrice * card.quantity);
    final profitLoss = marketValue - valuedCost;
    return ListView(padding: const EdgeInsets.fromLTRB(22, 18, 22, 32), children: [
      const _TopBar(),
      const SizedBox(height: 34),
      const Text('YOUR COLLECTION.\nYOUR LEGACY.', style: TextStyle(color: CollectXColors.white, fontSize: 27, height: 1.18, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
      const SizedBox(height: 10),
      const Text('Every card has a story. Keep yours together.', style: TextStyle(color: CollectXColors.muted, fontSize: 14)),
      const SizedBox(height: 26),
      _VaultCard(cardCount: totalCards, onAdd: onAdd),
      const SizedBox(height: 22),
      _PortfolioSummary(marketValue: marketValue, invested: invested, profitLoss: profitLoss, valuedCount: valuedCards.fold<int>(0, (sum, card) => sum + card.quantity)),
      const SizedBox(height: 28),
      const _SectionHeading(title: 'YOUR UNIVERSE', action: 'Explore'),
      const SizedBox(height: 14),
      const Row(children: [
        Expanded(child: _GameTile(name: 'Pokémon', detail: 'Start a collection', symbol: 'P', accent: CollectXColors.gold)),
        SizedBox(width: 12),
        Expanded(child: _GameTile(name: 'One Piece', detail: 'Start a collection', symbol: '海', accent: CollectXColors.cyan)),
      ]),
      const SizedBox(height: 12),
      const Row(children: [
        Expanded(child: _GameTile(name: 'Yu-Gi-Oh!', detail: 'Coming to your vault', symbol: '遊', accent: CollectXColors.purple)),
        SizedBox(width: 12),
        Expanded(child: _GameTile(name: 'Magic', detail: 'Coming to your vault', symbol: 'M', accent: CollectXColors.gold)),
      ]),
      const SizedBox(height: 28),
      const _SectionHeading(title: 'QUICK ACCESS', action: ''),
      const SizedBox(height: 14),
      const _QuickAction(icon: Icons.collections_bookmark_outlined, title: 'Digital binders', subtitle: 'Organise cards your way'),
      const _QuickAction(icon: Icons.center_focus_strong, title: 'Card scanner', subtitle: 'Identification is not connected yet'),
      _QuickAction(icon: Icons.favorite_border, title: 'Wishlist', subtitle: 'Save cards, target price and priority', onTap: onWishlist),
      if (isLoading) const LinearProgressIndicator(),
    ]);
  }
}

class _PortfolioSummary extends StatelessWidget {
  const _PortfolioSummary({required this.marketValue, required this.invested, required this.profitLoss, required this.valuedCount});
  final double marketValue, invested, profitLoss;
  final int valuedCount;
  String _euro(double value) => '€${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: CollectXColors.anthracite, borderRadius: BorderRadius.circular(20), border: Border.all(color: CollectXColors.cyan.withValues(alpha: 0.22))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('PORTFOLIO OVERVIEW', style: TextStyle(color: CollectXColors.cyan, fontSize: 11, letterSpacing: 1.6, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Text(_euro(marketValue), style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
      const Text('Estimated value · manually entered prices', style: TextStyle(color: CollectXColors.muted, fontSize: 11)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _PortfolioMetric(label: 'INVESTED', value: _euro(invested))),
        Expanded(child: _PortfolioMetric(label: 'GAIN / LOSS', value: valuedCount == 0 ? '—' : '${profitLoss >= 0 ? '+' : '-'}${_euro(profitLoss.abs())}', valueColor: valuedCount == 0 ? CollectXColors.muted : (profitLoss >= 0 ? CollectXColors.cyan : const Color(0xFFFF6B78)))),
      ]),
      const SizedBox(height: 10),
      Text('$valuedCount cards with an entered market estimate', style: const TextStyle(color: CollectXColors.muted, fontSize: 11)),
    ]),
  );
}

class _PortfolioMetric extends StatelessWidget {
  const _PortfolioMetric({required this.label, required this.value, this.valueColor});
  final String label, value;
  final Color? valueColor;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: CollectXColors.muted, fontSize: 9, letterSpacing: 1.2)),
    const SizedBox(height: 4),
    Text(value, style: TextStyle(color: valueColor ?? CollectXColors.white, fontSize: 17, fontWeight: FontWeight.w700)),
  ]);
}

class _SetProgressPanel extends StatelessWidget {
  const _SetProgressPanel({required this.progress});
  final List<CollectXSetProgress> progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CollectXColors.anthracite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CollectXColors.purple.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.auto_awesome_mosaic_outlined, color: CollectXColors.cyan, size: 19),
            SizedBox(width: 8),
            Text('SET PROGRESS', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2, fontSize: 11)),
          ]),
          const SizedBox(height: 6),
          Text(
            progress.isEmpty
                ? 'Add a set name to a card to start tracking your sets.'
                : '${progress.length} sets represented in your collection',
            style: const TextStyle(color: CollectXColors.muted, fontSize: 11),
          ),
          if (progress.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...progress.take(4).map((set) => Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(set.setName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(set.game, style: const TextStyle(color: CollectXColors.muted, fontSize: 10)),
                ])),
                Text('${set.uniqueEntries} entries · ${set.totalCopies} copies',
                  style: const TextStyle(color: CollectXColors.cyan, fontSize: 10, fontWeight: FontWeight.w700)),
              ]),
            )),
            if (progress.length > 4)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('+ ${progress.length - 4} more sets', style: const TextStyle(color: CollectXColors.muted, fontSize: 10)),
              ),
          ],
          const SizedBox(height: 6),
          const Text(
            'Owned-card overview only. Completion percentages and missing-card lists need full set checklist data.',
            style: TextStyle(color: CollectXColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _CollectionTab extends StatefulWidget {
  const _CollectionTab({required this.cards, required this.isLoading, required this.onRemove, required this.onEdit, required this.collections, required this.activeCollectionId, required this.onSelectCollection, required this.onCreateCollection});
  final List<CollectXCard> cards;
  final bool isLoading;
  final ValueChanged<int> onRemove;
  final ValueChanged<int> onEdit;
  final List<Map<String, String>> collections;
  final String activeCollectionId;
  final ValueChanged<String> onSelectCollection;
  final VoidCallback onCreateCollection;

  @override
  State<_CollectionTab> createState() => _CollectionTabState();
}

class _CollectionTabState extends State<_CollectionTab> {
  final _searchController = TextEditingController();
  String _gameFilter = 'All games';
  String _conditionFilter = 'All conditions';
  String _sort = 'Recently added';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uniqueGames = widget.cards.map((card) => card.game).toSet().toList()..sort();
    final games = ['All games', ...uniqueGames];
    const conditions = ['All conditions', 'Mint', 'Near Mint', 'Excellent', 'Good', 'Played', 'Poor'];
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.cards.asMap().entries.where((entry) {
      final card = entry.value;
      final matchesGame = _gameFilter == 'All games' || card.game == _gameFilter;
      final matchesCondition = _conditionFilter == 'All conditions' || card.condition == _conditionFilter;
      final searchable = [card.name, card.game, card.setName, card.number, card.rarity, card.language, card.variant].join(' ').toLowerCase();
      return matchesGame && matchesCondition && (query.isEmpty || searchable.contains(query));
    }).toList();
    switch (_sort) {
      case 'Name A–Z':
        filtered.sort((a, b) => a.value.name.toLowerCase().compareTo(b.value.name.toLowerCase()));
        break;
      case 'Quantity: high to low':
        filtered.sort((a, b) => b.value.quantity.compareTo(a.value.quantity));
        break;
      case 'Game':
        filtered.sort((a, b) => a.value.game.compareTo(b.value.game));
        break;
      case 'Market value: high to low':
        filtered.sort((a, b) => (b.value.marketValue * b.value.quantity).compareTo(a.value.marketValue * a.value.quantity));
        break;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
      children: [
        const Text('MY COLLECTION', style: TextStyle(fontSize: 12, letterSpacing: 2, color: CollectXColors.cyan, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        const Text('Your cards', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: widget.activeCollectionId, isExpanded: true,
            decoration: const InputDecoration(labelText: 'Active collection', filled: true),
            items: widget.collections.map((item) => DropdownMenuItem(
              value: item['id'], child: Text(item['name'] ?? 'Collection', overflow: TextOverflow.ellipsis),
            )).toList(),
            onChanged: (value) { if (value != null) widget.onSelectCollection(value); },
          )),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: widget.onCreateCollection, icon: const Icon(Icons.add), tooltip: 'Create collection'),
        ]),
        const SizedBox(height: 8),
        Text('${widget.cards.length} unique entries • ${widget.cards.fold<int>(0, (sum, card) => sum + card.quantity)} cards total', style: const TextStyle(color: CollectXColors.muted)),
        const SizedBox(height: 14),
        _SetProgressPanel(progress: collectxSetProgress(widget.cards)),
        const SizedBox(height: 18),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search name, set, number, language…',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty ? null : IconButton(
              tooltip: 'Clear search',
              onPressed: () { _searchController.clear(); setState(() {}); },
              icon: const Icon(Icons.close),
            ),
            filled: true,
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: _gameFilter,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Game', filled: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
            items: games.map((game) => DropdownMenuItem(value: game, child: Text(game, overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (value) => setState(() => _gameFilter = value ?? 'All games'),
          )),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: _conditionFilter,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Condition', filled: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
            items: conditions.map((condition) => DropdownMenuItem(value: condition, child: Text(condition, overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (value) => setState(() => _conditionFilter = value ?? 'All conditions'),
          )),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(
            value: _sort,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Sort by', filled: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
            items: const [
              DropdownMenuItem(value: 'Recently added', child: Text('Recently added')),
              DropdownMenuItem(value: 'Name A–Z', child: Text('Name A–Z')),
              DropdownMenuItem(value: 'Quantity: high to low', child: Text('Quantity: high to low')),
              DropdownMenuItem(value: 'Game', child: Text('Game')),
              DropdownMenuItem(value: 'Market value: high to low', child: Text('Value: high to low')),
            ],
            onChanged: (value) => setState(() => _sort = value ?? 'Recently added'),
          )),
        ]),
        const SizedBox(height: 16),
        if (widget.isLoading) const Center(child: CircularProgressIndicator())
        else if (widget.cards.isEmpty)
          const _EmptyCollection()
        else if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Column(children: [
              Icon(Icons.search_off, size: 38, color: CollectXColors.muted),
              SizedBox(height: 10),
              Text('No matching cards', style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(height: 5),
              Text('Try another search or game filter.', textAlign: TextAlign.center, style: TextStyle(color: CollectXColors.muted)),
            ]),
          )
        else
          ...filtered.map((entry) {
            final card = entry.value;
            return Card(
              color: CollectXColors.anthracite,
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0x332D9FFF), child: Icon(Icons.style_outlined, color: CollectXColors.cyan)),
                title: Text(card.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text([
                  '${card.game} • Qty ${card.quantity}${card.setName.isEmpty ? '' : ' • ${card.setName}'}',
                  'Condition: ${card.condition}',
                  if (card.purchasePrice > 0) 'Paid: €${card.purchasePrice.toStringAsFixed(2)} each',
                  if (card.marketValue > 0) 'Market estimate: €${card.marketValue.toStringAsFixed(2)} each',
                  if (card.storageLocation.isNotEmpty) 'Stored: ${card.storageLocation}',
                  if (card.notes.isNotEmpty) 'Note: ${card.notes}',
                ].join('  •  '), maxLines: 3, overflow: TextOverflow.ellipsis),
                onTap: () => widget.onEdit(entry.key),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: 'Edit card details', onPressed: () => widget.onEdit(entry.key), icon: const Icon(Icons.edit_outlined, color: CollectXColors.cyan)),
                  IconButton(tooltip: 'Remove card', onPressed: () => widget.onRemove(entry.key), icon: const Icon(Icons.delete_outline, color: CollectXColors.muted)),
                ]),
              ),
            );
          }),
      ],
    );
  }
}

class _EmptyCollection extends StatelessWidget {
  const _EmptyCollection();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(color: CollectXColors.anthracite, borderRadius: BorderRadius.circular(18)),
        child: const Column(children: [
          Icon(Icons.style_outlined, size: 38, color: CollectXColors.cyan),
          SizedBox(height: 12),
          Text('Your vault is waiting', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          SizedBox(height: 6),
          Text('Add a card to start building your collection.', textAlign: TextAlign.center, style: TextStyle(color: CollectXColors.muted)),
        ]),
      );
}

class _AddCardDialog extends StatefulWidget {
  const _AddCardDialog({this.initialCard});
  final CollectXCard? initialCard;

  @override
  State<_AddCardDialog> createState() => _AddCardDialogState();
}

class _AddCardDialogState extends State<_AddCardDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name, _set, _number, _quantity, _purchasePrice, _marketValue, _notes, _storageLocation;
  late String _condition, _game;

  @override
  void initState() {
    super.initState();
    final card = widget.initialCard;
    _name = TextEditingController(text: card?.name ?? '');
    _set = TextEditingController(text: card?.setName ?? '');
    _number = TextEditingController(text: card?.number ?? '');
    _quantity = TextEditingController(text: (card?.quantity ?? 1).toString());
    _purchasePrice = TextEditingController(text: card != null && card.purchasePrice > 0 ? card.purchasePrice.toString() : '');
    _marketValue = TextEditingController(text: card != null && card.marketValue > 0 ? card.marketValue.toString() : '');
    _notes = TextEditingController(text: card?.notes ?? '');
    _storageLocation = TextEditingController(text: card?.storageLocation ?? '');
    _condition = card?.condition ?? 'Near Mint';
    _game = card?.game ?? 'Pokémon';
  }

  @override
  void dispose() {
    _name.dispose();
    _set.dispose();
    _number.dispose();
    _quantity.dispose();
    _purchasePrice.dispose();
    _marketValue.dispose();
    _notes.dispose();
    _storageLocation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: CollectXColors.anthracite,
        title: Text(widget.initialCard == null ? 'Add a card' : 'Edit card details'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: _game,
                decoration: const InputDecoration(labelText: 'Trading card game'),
                items: const ['Pokémon', 'One Piece', 'Yu-Gi-Oh!', 'Magic']
                    .map((game) => DropdownMenuItem(value: game, child: Text(game)))
                    .toList(),
                onChanged: (value) => setState(() => _game = value ?? _game),
              ),
              TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Card name'), validator: (value) => value == null || value.trim().isEmpty ? 'Enter a card name' : null),
              TextFormField(controller: _set, decoration: const InputDecoration(labelText: 'Set (optional)')),
              TextFormField(controller: _number, decoration: const InputDecoration(labelText: 'Card number (optional)')),
              TextFormField(controller: _quantity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity'), validator: (value) {
                final quantity = int.tryParse(value ?? '');
                return quantity == null || quantity < 1 ? 'Enter a quantity of at least 1' : null;
              }),
              DropdownButtonFormField<String>(
                value: _condition,
                decoration: const InputDecoration(labelText: 'Condition'),
                items: const ['Mint', 'Near Mint', 'Excellent', 'Good', 'Played', 'Poor']
                    .map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                onChanged: (value) => setState(() => _condition = value ?? 'Near Mint'),
              ),
              TextFormField(
                controller: _purchasePrice,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Purchase price (€)', hintText: 'Optional'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final price = double.tryParse(value.replaceAll(',', '.'));
                  return price == null || price < 0 ? 'Enter a valid non-negative price' : null;
                },
              ),
              TextFormField(controller: _marketValue, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Estimated market value per card (€)', hintText: 'Optional · manual estimate'), validator: (value) {
                if (value == null || value.trim().isEmpty) return null;
                final price = double.tryParse(value.replaceAll(',', '.'));
                return price == null || price < 0 ? 'Enter a valid non-negative value' : null;
              }),
              TextFormField(controller: _storageLocation, decoration: const InputDecoration(labelText: 'Storage location', hintText: 'e.g. Binder 1 / Page 3')),
              TextFormField(controller: _notes, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 2),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              final original = widget.initialCard;
              Navigator.pop(context, CollectXCard(
                name: _name.text.trim(), game: _game, setName: _set.text.trim(), number: _number.text.trim(),
                quantity: int.parse(_quantity.text), cardId: original?.cardId ?? '', language: original?.language ?? '',
                rarity: original?.rarity ?? '', variant: original?.variant ?? '', condition: _condition,
                purchasePrice: _purchasePrice.text.trim().isEmpty ? 0 : double.parse(_purchasePrice.text.replaceAll(',', '.')),
                marketValue: _marketValue.text.trim().isEmpty ? 0 : double.parse(_marketValue.text.replaceAll(',', '.')),
                notes: _notes.text.trim(), storageLocation: _storageLocation.text.trim(),
                updatedAt: DateTime.now().toUtc().toIso8601String(),
              ));
            },
            child: Text(widget.initialCard == null ? 'Add card' : 'Save changes'),
          ),
        ],
      );
}

class _InfoTab extends StatelessWidget {
  const _InfoTab({required this.icon, required this.title, required this.description, this.onSignOut, this.onExport});
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onSignOut;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 54, color: CollectXColors.cyan),
            const SizedBox(height: 18),
            Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(description, textAlign: TextAlign.center, style: const TextStyle(color: CollectXColors.muted, height: 1.5)),
            if (onExport != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(onPressed: onExport, icon: const Icon(Icons.file_download_outlined), label: const Text('Export collection as CSV')),
            ],
            if (onSignOut != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(onPressed: onSignOut, icon: const Icon(Icons.logout), label: const Text('Sign out')),
            ],
          ]),
        ),
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) => const Row(children: [
        _BrandMark(),
        SizedBox(width: 12),
        Text('COLLECT', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 17)),
        Text('X', style: TextStyle(color: CollectXColors.cyan, fontWeight: FontWeight.w900, fontSize: 19)),
        Spacer(),
        CircleAvatar(radius: 17, backgroundColor: CollectXColors.anthracite, child: Icon(Icons.person_outline, size: 19, color: CollectXColors.cyan)),
      ]);
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), gradient: const LinearGradient(colors: [CollectXColors.purple, CollectXColors.cyan])),
        child: const Icon(Icons.close_rounded, color: CollectXColors.midnight, size: 29),
      );
}

class _VaultCard extends StatelessWidget {
  const _VaultCard({required this.cardCount, required this.onAdd});
  final int cardCount;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF28203D), CollectXColors.anthracite, Color(0xFF10252D)]),
          border: Border.all(color: CollectXColors.purple.withValues(alpha: 0.35)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.auto_awesome, color: CollectXColors.gold, size: 17), SizedBox(width: 8), Text('YOUR VAULT', style: TextStyle(color: CollectXColors.muted, letterSpacing: 1.5, fontSize: 11, fontWeight: FontWeight.w700))]),
          const SizedBox(height: 18),
          Text(cardCount == 0 ? 'Ready for your first card?' : '$cardCount cards in your vault', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          const Text('Build a collection that is truly yours.', style: TextStyle(color: CollectXColors.muted, fontSize: 13)),
          const SizedBox(height: 20),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add a card'),
              style: FilledButton.styleFrom(backgroundColor: CollectXColors.purple, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
            ),
          ),
        ]),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.action});
  final String title;
  final String action;

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(title, style: const TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
        const Spacer(),
        if (action.isNotEmpty) Text(action, style: const TextStyle(color: CollectXColors.cyan, fontSize: 12)),
      ]);
}

class _GameTile extends StatelessWidget {
  const _GameTile({required this.name, required this.detail, required this.symbol, required this.accent});
  final String name;
  final String detail;
  final String symbol;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: CollectXColors.anthracite, borderRadius: BorderRadius.circular(17), border: Border.all(color: accent.withValues(alpha: 0.22))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(symbol, style: TextStyle(color: accent, fontSize: 27, fontWeight: FontWeight.w900)),
          const SizedBox(height: 13),
          Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 4),
          Text(detail, style: const TextStyle(color: CollectXColors.muted, fontSize: 10)),
        ]),
      );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.title, required this.subtitle, this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 9),
        decoration: BoxDecoration(color: CollectXColors.anthracite, borderRadius: BorderRadius.circular(15)),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              child: Row(children: [
                Icon(icon, color: CollectXColors.cyan, size: 22),
                const SizedBox(width: 13),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: const TextStyle(color: CollectXColors.muted, fontSize: 11)),
                ])),
                const Icon(Icons.chevron_right, color: CollectXColors.muted),
              ]),
            ),
          ),
        ),
      );
}
