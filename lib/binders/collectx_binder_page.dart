// ignore_for_file: deprecated_member_use

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/collectx_colors.dart';

/// Offline-first custom binder manager. Binders store stable card identity keys,
/// not copies of card data, so collection edits remain reflected in binder views.
class CollectXBinderPage extends StatefulWidget {
  const CollectXBinderPage({super.key, required this.cards});

  final List<Map<String, dynamic>> cards;

  @override
  State<CollectXBinderPage> createState() => _CollectXBinderPageState();
}

class _CollectXBinderPageState extends State<CollectXBinderPage> {
  static const _storageKey = 'collectx.binders.v1';
  List<_Binder> _binders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final values = jsonDecode(raw) as List<dynamic>;
        _binders = values
            .map((item) => _Binder.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      _binders = [];
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_binders.map((binder) => binder.toJson()).toList()),
    );
  }

  String _cardKey(Map<String, dynamic> card) {
    final providerId = (card['cardId'] ?? '').toString();
    final stable = providerId.isNotEmpty
        ? 'id:$providerId'
        : 'name:${card['name']}|${card['game']}|${card['setName']}|${card['number']}';
    return '${card['game']}|$stable|${card['language']}|${card['variant']}';
  }

  Future<void> _createBinder() async {
    var enteredName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: CollectXColors.anthracite,
        title: const Text('Create a binder'),
        content: TextField(
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(
            labelText: 'Binder name',
            hintText: 'e.g. Favourite Pokémon',
          ),
          onChanged: (value) => enteredName = value,
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, enteredName.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    setState(() {
      _binders = [
        ..._binders,
        _Binder(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name.trim(),
          cardKeys: [],
          description: '',
          coverStyle: 0,
        ),
      ];
    });
    await _save();
  }

  Future<void> _renameBinder(_Binder binder) async {
    var enteredName = binder.name;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: CollectXColors.anthracite,
        title: const Text('Rename binder'),
        content: TextFormField(
          initialValue: binder.name,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(labelText: 'Binder name'),
          onChanged: (value) => enteredName = value,
          onFieldSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, enteredName.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    setState(() {
      final index = _binders.indexWhere((item) => item.id == binder.id);
      if (index >= 0) _binders[index] = binder.copyWith(name: name.trim());
    });
    await _save();
  }

  Future<void> _customizeBinder(_Binder binder) async {
    var description = binder.description;
    var coverStyle = binder.coverStyle;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: CollectXColors.anthracite,
          title: const Text('Customize binder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: description,
                maxLength: 120,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
                onChanged: (value) => description = value,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: coverStyle,
                decoration: const InputDecoration(labelText: 'Cover style'),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Purple / Cyan')),
                  DropdownMenuItem(value: 1, child: Text('Midnight Gold')),
                  DropdownMenuItem(value: 2, child: Text('Ocean Blue')),
                  DropdownMenuItem(value: 3, child: Text('Crimson')),
                ],
                onChanged: (value) => setDialogState(() => coverStyle = value ?? 0),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (result != true) return;
    setState(() {
      final index = _binders.indexWhere((item) => item.id == binder.id);
      if (index >= 0) {
        _binders[index] = binder.copyWith(description: description.trim(), coverStyle: coverStyle);
      }
    });
    await _save();
  }

  Future<void> _duplicateBinder(_Binder binder) async {
    final copy = _Binder(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: '${binder.name} (copy)',
      cardKeys: List<String>.from(binder.cardKeys),
      description: binder.description,
      coverStyle: binder.coverStyle,
    );
    setState(() => _binders = [..._binders, copy]);
    await _save();
  }

  Future<void> _deleteBinder(_Binder binder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: CollectXColors.anthracite,
        title: const Text('Delete binder?'),
        content: Text('“${binder.name}” will be deleted. Your cards stay in your collection.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete binder'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _binders.removeWhere((item) => item.id == binder.id));
    await _save();
  }

  Future<void> _openBinder(_Binder binder) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _BinderDetailPage(
          binder: binder,
          cards: widget.cards,
          cardKey: _cardKey,
          onChanged: (updated) async {
            final index = _binders.indexWhere((item) => item.id == updated.id);
            if (index >= 0) {
              setState(() => _binders[index] = updated);
              await _save();
            }
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: CollectXColors.midnight,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _createBinder,
          backgroundColor: CollectXColors.purple,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.create_new_folder_outlined),
          label: const Text('New binder'),
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('YOUR ORGANIZED VAULT',
                                style: TextStyle(color: CollectXColors.cyan, letterSpacing: 2, fontSize: 11, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            const Text('Digital binders',
                                style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 7),
                            Text('${_binders.length} binders • ${widget.cards.length} collection entries',
                                style: const TextStyle(color: CollectXColors.muted)),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                    if (_binders.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(30),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.auto_stories_outlined, size: 58, color: CollectXColors.cyan),
                                const SizedBox(height: 16),
                                const Text('Your first binder starts here',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 8),
                                const Text('Create themed binders for sets, favourite cards or any collecting goal.',
                                    textAlign: TextAlign.center, style: TextStyle(color: CollectXColors.muted, height: 1.4)),
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  onPressed: _createBinder,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Create your first binder'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final binder = _binders[index];
                              final count = binder.cardKeys.where((key) => widget.cards.any((card) => _cardKey(card) == key)).length;
                              return _BinderTile(
                                binder: binder,
                                cardCount: count,
                                onTap: () => _openBinder(binder),
                                onRename: () => _renameBinder(binder),
                                onCustomize: () => _customizeBinder(binder),
                                onDuplicate: () => _duplicateBinder(binder),
                                onDelete: () => _deleteBinder(binder),
                              );
                            },
                            childCount: _binders.length,
                          ),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.88,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      );
}

class _BinderTile extends StatelessWidget {
  const _BinderTile({
    required this.binder,
    required this.cardCount,
    required this.onTap,
    required this.onRename,
    required this.onCustomize,
    required this.onDuplicate,
    required this.onDelete,
  });

  final _Binder binder;
  final int cardCount;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onCustomize;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Material(
        color: CollectXColors.anthracite,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _coverAccent(binder.coverStyle).withValues(alpha: 0.42)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _coverColors(binder.coverStyle),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_stories_rounded, color: CollectXColors.gold, size: 25),
                    const Spacer(),
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      onSelected: (value) {
                        if (value == 'rename') onRename();
                        if (value == 'customize') onCustomize();
                        if (value == 'duplicate') onDuplicate();
                        if (value == 'delete') onDelete();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'rename', child: Text('Rename')),
                        PopupMenuItem(value: 'customize', child: Text('Customize')),
                        PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                Text(binder.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                if (binder.description.isNotEmpty) ...[
                  Text(binder.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: CollectXColors.muted, fontSize: 10)),
                  const SizedBox(height: 4),
                ],
                Text('$cardCount cards', style: const TextStyle(color: CollectXColors.muted, fontSize: 12)),
                const SizedBox(height: 12),
                const Row(children: [
                  Text('OPEN BINDER', style: TextStyle(color: CollectXColors.cyan, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
                  Spacer(),
                  Icon(Icons.arrow_forward_rounded, size: 16, color: CollectXColors.cyan),
                ]),
              ],
            ),
          ),
        ),
      );
}

class _BinderDetailPage extends StatefulWidget {
  const _BinderDetailPage({
    required this.binder,
    required this.cards,
    required this.cardKey,
    required this.onChanged,
  });

  final _Binder binder;
  final List<Map<String, dynamic>> cards;
  final String Function(Map<String, dynamic>) cardKey;
  final ValueChanged<_Binder> onChanged;

  @override
  State<_BinderDetailPage> createState() => _BinderDetailPageState();
}

class _BinderDetailPageState extends State<_BinderDetailPage> {
  late _Binder _binder = widget.binder;

  Future<void> _chooseCards() async {
    final selected = Set<String>.from(_binder.cardKeys);
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: CollectXColors.anthracite,
          title: const Text('Add cards to binder'),
          content: SizedBox(
            width: double.maxFinite,
            child: widget.cards.isEmpty
                ? const Text('Add cards to your collection first.')
                : ListView(
                    shrinkWrap: true,
                    children: widget.cards.map((card) {
                      final key = widget.cardKey(card);
                      final checked = selected.contains(key);
                      return CheckboxListTile(
                        value: checked,
                        activeColor: CollectXColors.purple,
                        title: Text((card['name'] ?? 'Unknown card').toString()),
                        subtitle: Text('${card['game']} • ${card['setName']}'),
                        onChanged: (value) => setDialogState(() {
                          if (value == true) {
                            selected.add(key);
                          } else {
                            selected.remove(key);
                          }
                        }),
                      );
                    }).toList(),
                  ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, selected), child: const Text('Save cards')),
          ],
        ),
      ),
    );
    if (result == null) return;
    setState(() => _binder = _binder.copyWith(cardKeys: result.toList()));
    widget.onChanged(_binder);
  }

  @override
  Widget build(BuildContext context) {
    final binderCards = widget.cards.where((card) => _binder.cardKeys.contains(widget.cardKey(card))).toList();
    return Scaffold(
      backgroundColor: CollectXColors.midnight,
      appBar: AppBar(
        title: Text(_binder.name),
        backgroundColor: CollectXColors.midnight,
        actions: [
          IconButton(
            tooltip: 'Manage cards',
            onPressed: _chooseCards,
            icon: const Icon(Icons.playlist_add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _chooseCards,
        backgroundColor: CollectXColors.purple,
        icon: const Icon(Icons.add),
        label: const Text('Add cards'),
      ),
      body: binderCards.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.collections_bookmark_outlined, size: 52, color: CollectXColors.cyan),
                    const SizedBox(height: 14),
                    const Text('This binder is empty', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    const Text('Choose cards from your collection to fill these pages.',
                        textAlign: TextAlign.center, style: TextStyle(color: CollectXColors.muted)),
                    const SizedBox(height: 18),
                    FilledButton.icon(onPressed: _chooseCards, icon: const Icon(Icons.add), label: const Text('Choose cards')),
                  ],
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: binderCards.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
                childAspectRatio: 0.70,
              ),
              itemBuilder: (context, index) {
                final card = binderCards[index];
                return Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: CollectXColors.anthracite,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: CollectXColors.cyan.withValues(alpha: 0.22)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Center(child: Icon(Icons.style_rounded, size: 38, color: CollectXColors.cyan)),
                      ),
                      Text((card['name'] ?? 'Unknown card').toString(),
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text((card['number'] ?? '').toString(),
                          style: const TextStyle(fontSize: 9, color: CollectXColors.muted)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

Color _coverAccent(int style) => switch (style) {
  1 => CollectXColors.gold,
  2 => const Color(0xFF329DFF),
  3 => const Color(0xFFFF5577),
  _ => CollectXColors.purple,
};

List<Color> _coverColors(int style) => switch (style) {
  1 => [const Color(0xFF44351D), CollectXColors.anthracite, const Color(0xFF1E2029)],
  2 => [const Color(0xFF123C62), CollectXColors.anthracite, const Color(0xFF102D42)],
  3 => [const Color(0xFF51202D), CollectXColors.anthracite, const Color(0xFF291722)],
  _ => [const Color(0xFF302247), CollectXColors.anthracite, const Color(0xFF10232D)],
};

class _Binder {
  const _Binder({
    required this.id,
    required this.name,
    required this.cardKeys,
    this.description = '',
    this.coverStyle = 0,
  });

  final String id;
  final String name;
  final List<String> cardKeys;
  final String description;
  final int coverStyle;

  _Binder copyWith({String? name, List<String>? cardKeys, String? description, int? coverStyle}) => _Binder(
        id: id,
        name: name ?? this.name,
        cardKeys: cardKeys ?? this.cardKeys,
        description: description ?? this.description,
        coverStyle: coverStyle ?? this.coverStyle,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cardKeys': cardKeys,
        'description': description,
        'coverStyle': coverStyle,
      };

  factory _Binder.fromJson(Map<String, dynamic> json) => _Binder(
        id: json['id'] as String,
        name: json['name'] as String,
        cardKeys: (json['cardKeys'] as List<dynamic>? ?? []).cast<String>(),
        description: json['description'] as String? ?? '',
        coverStyle: (json['coverStyle'] as num?)?.toInt() ?? 0,
      );
}
