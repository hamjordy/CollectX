import 'package:flutter/material.dart';

void main() => runApp(const CollectXApp());

abstract final class CollectXColors {
  static const midnight = Color(0xFF090A10);
  static const anthracite = Color(0xFF191A27);
  static const purple = Color(0xFF963EFF);
  static const cyan = Color(0xFF00D9FF);
  static const gold = Color(0xFFD6B15E);
  static const white = Color(0xFFF1F1F6);
  static const muted = Color(0xFF9293A5);
}

class CollectXApp extends StatelessWidget {
  const CollectXApp({super.key});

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
        home: const CollectionHomePage(),
      );
}

class CollectionHomePage extends StatelessWidget {
  const CollectionHomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const _TopBar(),
                    const SizedBox(height: 34),
                    const Text(
                      'YOUR COLLECTION.\nYOUR LEGACY.',
                      style: TextStyle(
                        color: CollectXColors.white,
                        fontSize: 27,
                        height: 1.18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Every card has a story. Keep yours together.',
                      style: TextStyle(color: CollectXColors.muted, fontSize: 14),
                    ),
                    const SizedBox(height: 26),
                    const _VaultCard(),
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
                    const _QuickAction(icon: Icons.center_focus_strong, title: 'Card scanner', subtitle: 'Identify cards with confirmation'),
                    const _QuickAction(icon: Icons.favorite_border, title: 'Wishlist', subtitle: 'Keep an eye on cards you want'),
                  ]),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          backgroundColor: CollectXColors.anthracite,
          indicatorColor: CollectXColors.purple.withValues(alpha: 0.22),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Collection'),
            NavigationDestination(icon: Icon(Icons.center_focus_weak), label: 'Scan'),
            NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
          ],
        ),
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: const LinearGradient(colors: [CollectXColors.purple, CollectXColors.cyan]),
          ),
          child: const Icon(Icons.close_rounded, color: CollectXColors.midnight, size: 29),
        ),
        const SizedBox(width: 12),
        const Text('COLLECT', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 17)),
        const Text('X', style: TextStyle(color: CollectXColors.cyan, fontWeight: FontWeight.w900, fontSize: 19)),
        const Spacer(),
        IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded, color: CollectXColors.white)),
        const CircleAvatar(radius: 17, backgroundColor: CollectXColors.anthracite, child: Icon(Icons.person_outline, size: 19, color: CollectXColors.cyan)),
      ]);
}

class _VaultCard extends StatelessWidget {
  const _VaultCard();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF28203D), CollectXColors.anthracite, Color(0xFF10252D)],
          ),
          border: Border.all(color: CollectXColors.purple.withValues(alpha: 0.35)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.auto_awesome, color: CollectXColors.gold, size: 17),
            SizedBox(width: 8),
            Text('YOUR VAULT', style: TextStyle(color: CollectXColors.muted, letterSpacing: 1.5, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 18),
          const Text('Ready for your first card?', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          const Text('Build a collection that is truly yours.', style: TextStyle(color: CollectXColors.muted, fontSize: 13)),
          const SizedBox(height: 20),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add your first card'),
              style: FilledButton.styleFrom(
                backgroundColor: CollectXColors.purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
              ),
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
        decoration: BoxDecoration(
          color: CollectXColors.anthracite,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
        ),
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
  const _QuickAction({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(color: CollectXColors.anthracite, borderRadius: BorderRadius.circular(15)),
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
      );
}
