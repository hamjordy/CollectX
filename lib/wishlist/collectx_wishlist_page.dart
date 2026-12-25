// ignore_for_file: deprecated_member_use

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/collectx_colors.dart';
import 'collectx_wishlist_cloud_sync.dart';

class CollectXWishlistItem {
  const CollectXWishlistItem({
    required this.id,
    required this.name,
    required this.game,
    this.setName = '',
    this.number = '',
    this.targetPrice = 0,
    this.priority = 'Normal',
    this.notes = '',
    this.createdAt = '',
    this.updatedAt = '',
  });

  final String id;
  final String name;
  final String game;
  final String setName;
  final String number;
  final double targetPrice;
  final String priority;
  final String notes;
  final String createdAt;
  final String updatedAt;

  Map<String, Object> toJson() => {
        'id': id,
        'name': name,
        'game': game,
        'setName': setName,
        'number': number,
        'targetPrice': targetPrice,
        'priority': priority,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory CollectXWishlistItem.fromJson(Map<String, dynamic> json) =>
      CollectXWishlistItem(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        game: (json['game'] ?? 'Pokémon').toString(),
        setName: (json['setName'] ?? '').toString(),
        number: (json['number'] ?? '').toString(),
        targetPrice: (json['targetPrice'] as num?)?.toDouble() ?? 0,
        priority: (json['priority'] ?? 'Normal').toString(),
        notes: (json['notes'] ?? '').toString(),
        createdAt: (json['createdAt'] ?? '').toString(),
        updatedAt: (json['updatedAt'] ?? json['createdAt'] ?? '').toString(),
      );
}

class CollectXWishlistPage extends StatefulWidget {
  const CollectXWishlistPage({
    super.key,
    required this.onMoveToCollection,
    this.cloudClient,
  });

  final Future<void> Function(CollectXWishlistItem item) onMoveToCollection;
  final SupabaseClient? cloudClient;

  @override
  State<CollectXWishlistPage> createState() => _CollectXWishlistPageState();
}

class _CollectXWishlistPageState extends State<CollectXWishlistPage> {
  late final String? _accountId;

  String get _storageKey => _accountId == null
      ? 'collectx.wishlist.v1'
      : 'collectx.wishlist.v1.user.$_accountId';
  String get _deletedStorageKey => '$_storageKey.deleted.v1';

  List<CollectXWishlistItem> _items = [];
  bool _isLoading = true;
  bool _storageError = false;
  bool _isSyncing = false;
  bool _syncRequested = false;
  bool _cloudSynced = false;
  String? _cloudError;
  Map<String, String> _deletedIds = {};
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _accountId = widget.cloudClient?.auth.currentUser?.id;
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final deletedRaw = preferences.getString(_deletedStorageKey);
      if (deletedRaw != null) {
        final decodedDeleted = jsonDecode(deletedRaw);
        if (decodedDeleted is Map) {
          _deletedIds = Map<String, String>.from(decodedDeleted.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          ));
        }
      }
      final raw = preferences.getString(_storageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is! List) throw const FormatException('Wishlist data is not a list');
        _items = decoded
            .whereType<Map>()
            .map((item) => CollectXWishlistItem.fromJson(
                  Map<String, dynamic>.from(item),
                ))
            .where((item) => item.name.trim().isNotEmpty)
            .toList();
      }
    } catch (_) {
      // Preserve malformed data rather than silently replacing a user's wishlist.
      _storageError = true;
    }
    if (!_storageError && widget.cloudClient != null) await _syncCloud();
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(_items.map((item) => item.toJson()).toList()),
    );
    await preferences.setString(_deletedStorageKey, jsonEncode(_deletedIds));
  }

  Future<void> _persistAndSync() async {
    await _persist();
    await _syncCloud();
  }

  Future<void> _syncCloud() async {
    final client = widget.cloudClient;
    if (client == null || _storageError) return;
    if (_isSyncing) {
      _syncRequested = true;
      return;
    }
    if (mounted) setState(() { _isSyncing = true; _cloudError = null; });
    try {
      do {
        _syncRequested = false;
        final localSnapshot = List<CollectXWishlistItem>.of(_items);
        final deletedSnapshot = Map<String, String>.of(_deletedIds);
        final synced = await CollectXWishlistCloudSync(client).sync(
          localItems: localSnapshot
              .map((item) => Map<String, dynamic>.from(item.toJson()))
              .toList(),
          deletedIds: deletedSnapshot,
        );

        final mergedById = <String, CollectXWishlistItem>{
          for (final item in synced.map(CollectXWishlistItem.fromJson)) item.id: item,
        };
        final snapshotById = <String, CollectXWishlistItem>{
          for (final item in localSnapshot) item.id: item,
        };

        // Preserve edits made while a network request was in flight, then
        // run another pass so those edits are not lost or left unsynced.
        var hasNewLocalChanges = false;
        for (final current in _items) {
          final before = snapshotById[current.id];
          if (before == null || before.updatedAt != current.updatedAt) {
            mergedById[current.id] = current;
            hasNewLocalChanges = true;
          }
        }
        for (final entry in _deletedIds.entries) {
          if (deletedSnapshot[entry.key] != entry.value) {
            mergedById.remove(entry.key);
            hasNewLocalChanges = true;
          }
        }
        _items = mergedById.values.toList();

        for (final entry in deletedSnapshot.entries) {
          if (_deletedIds[entry.key] == entry.value) {
            _deletedIds.remove(entry.key);
          }
        }
        await _persist();
        if (hasNewLocalChanges) _syncRequested = true;
      } while (_syncRequested && mounted);
      _cloudSynced = true;
    } catch (error) {
      _cloudError = error.toString();
      _cloudSynced = false;
      _syncRequested = false;
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _addItem({CollectXWishlistItem? existing}) async {
    final result = await showDialog<CollectXWishlistItem>(
      context: context,
      builder: (_) => _WishlistItemDialog(existing: existing),
    );
    if (result == null || !mounted) return;
    if (_storageError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wishlist storage needs attention. Existing data was not overwritten.')),
      );
      return;
    }

    final duplicateIndex = _items.indexWhere((item) =>
        item.id != result.id &&
        item.game.toLowerCase() == result.game.toLowerCase() &&
        item.name.trim().toLowerCase() == result.name.trim().toLowerCase() &&
        item.setName.trim().toLowerCase() == result.setName.trim().toLowerCase() &&
        item.number.trim().toLowerCase() == result.number.trim().toLowerCase());

    setState(() {
      if (existing != null) {
        final index = _items.indexWhere((item) => item.id == existing.id);
        if (index >= 0) _items[index] = result;
      } else if (duplicateIndex >= 0) {
        _items[duplicateIndex] = result.copyWith(id: _items[duplicateIndex].id);
      } else {
        _items = [..._items, result];
      }
    });
    try {
      await _persistAndSync();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(duplicateIndex >= 0 && existing == null
              ? 'Wishlist entry updated'
              : existing == null
                  ? '${result.name} added to wishlist'
                  : '${result.name} updated')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save wishlist changes: $error')),
      );
    }
  }

  Future<void> _removeItem(CollectXWishlistItem item) async {
    final index = _items.indexWhere((entry) => entry.id == item.id);
    if (index < 0) return;
    final deletedAt = DateTime.now().toUtc().toIso8601String();
    setState(() {
      _items = [..._items]..removeAt(index);
      _deletedIds[item.id] = deletedAt;
    });
    try {
      await _persistAndSync();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.name} removed from wishlist'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              if (!mounted) return;
              setState(() {
                final restored = [..._items];
                restored.insert(index.clamp(0, restored.length).toInt(), item.copyWith(
                  updatedAt: DateTime.now().toUtc().toIso8601String(),
                ));
                _items = restored;
                _deletedIds.remove(item.id);
              });
              await _persistAndSync();
            },
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _items = [..._items]..insert(index, item);
        _deletedIds.remove(item.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not remove wishlist entry: $error')),
      );
    }
  }

  Future<void> _moveToCollection(CollectXWishlistItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: CollectXColors.anthracite,
        title: const Text('Move to collection?'),
        content: Text('Add ${item.name} to your collection and remove it from this wishlist?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Add to collection'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await widget.onMoveToCollection(item);
      if (!mounted) return;
      setState(() {
        _items = [..._items]..removeWhere((entry) => entry.id == item.id);
        _deletedIds[item.id] = DateTime.now().toUtc().toIso8601String();
      });
      await _persistAndSync();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.name} moved to your collection')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not move card. It remains on your wishlist. $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = (_filter == 'All'
        ? _items
        : _items.where((item) => item.priority == _filter).toList()).toList();
    visible.sort((a, b) {
      const order = {'High': 0, 'Normal': 1, 'Low': 2};
      final priority = (order[a.priority] ?? 1).compareTo(order[b.priority] ?? 1);
      return priority != 0 ? priority : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return Scaffold(
      backgroundColor: CollectXColors.midnight,
      appBar: AppBar(
        backgroundColor: CollectXColors.midnight,
        title: const Text('Wishlist', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _storageError || _isLoading ? null : () => _addItem(),
        backgroundColor: CollectXColors.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add card'),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          CollectXColors.purple.withValues(alpha: 0.22),
                          CollectXColors.anthracite,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: CollectXColors.purple.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.favorite_rounded, color: CollectXColors.cyan, size: 28),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('YOUR NEXT FINDS', style: TextStyle(
                                color: CollectXColors.cyan,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                              )),
                              const SizedBox(height: 4),
                              Text('${_items.length} cards on your wishlist',
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 3),
                              const Text('Keep track of cards you want to collect.',
                                  style: TextStyle(color: CollectXColors.muted, fontSize: 11)),
                              const SizedBox(height: 5),
                              Text(
                                widget.cloudClient == null
                                    ? 'Device-only wishlist'
                                    : _isSyncing
                                        ? 'Syncing your wishlist…'
                                        : _cloudSynced
                                            ? 'Cloud sync is up to date'
                                            : _cloudError != null
                                                ? 'Cloud sync unavailable · saved on device'
                                                : 'Cloud sync ready',
                                style: TextStyle(
                                  color: _cloudError != null ? const Color(0xFFFFB86B) : CollectXColors.muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_storageError) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Wishlist data could not be read. To protect your saved entries, editing is temporarily disabled.',
                      style: TextStyle(color: Color(0xFFFFB86B)),
                    ),
                  ],
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    initialValue: _filter,
                    decoration: const InputDecoration(labelText: 'Priority filter', filled: true),
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('All priorities')),
                      DropdownMenuItem(value: 'High', child: Text('High')),
                      DropdownMenuItem(value: 'Normal', child: Text('Normal')),
                      DropdownMenuItem(value: 'Low', child: Text('Low')),
                    ],
                    onChanged: (value) => setState(() => _filter = value ?? 'All'),
                  ),
                  const SizedBox(height: 14),
                  if (_items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(26),
                      decoration: BoxDecoration(
                        color: CollectXColors.anthracite,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.favorite_border, color: CollectXColors.cyan, size: 40),
                          SizedBox(height: 12),
                          Text('Your wishlist is waiting', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          SizedBox(height: 6),
                          Text('Save cards you are looking for, with a target price and priority.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: CollectXColors.muted, fontSize: 12)),
                        ],
                      ),
                    )
                  else if (visible.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No cards match this priority.', textAlign: TextAlign.center,
                          style: TextStyle(color: CollectXColors.muted)),
                    )
                  else
                    ...visible.map(_wishlistCard),
                  const SizedBox(height: 16),
                  const Text(
                    'Target prices are personal reminders, not live market quotes.',
                    style: TextStyle(color: CollectXColors.muted, fontSize: 10),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _wishlistCard(CollectXWishlistItem item) {
    final priorityColor = switch (item.priority) {
      'High' => CollectXColors.gold,
      'Low' => CollectXColors.muted,
      _ => CollectXColors.cyan,
    };
    final details = [
      item.game,
      if (item.setName.isNotEmpty) item.setName,
      if (item.number.isNotEmpty) '#${item.number}',
    ].join(' · ');
    return Card(
      color: CollectXColors.anthracite,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                PopupMenuButton<String>(
                  onSelected: (action) {
                    switch (action) {
                      case 'edit':
                        _addItem(existing: item);
                        break;
                      case 'remove':
                        _removeItem(item);
                        break;
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'remove', child: Text('Remove')),
                  ],
                ),
              ],
            ),
            Text(details, style: const TextStyle(color: CollectXColors.muted, fontSize: 11)),
            if (item.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(item.notes, style: const TextStyle(color: CollectXColors.muted, fontSize: 12)),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: priorityColor.withValues(alpha: 0.12),
                  ),
                  child: Text(item.priority, style: TextStyle(color: priorityColor, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
                const Spacer(),
                if (item.targetPrice > 0)
                  Text('Target €${item.targetPrice.toStringAsFixed(2)}',
                      style: const TextStyle(color: CollectXColors.gold, fontWeight: FontWeight.w700, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _moveToCollection(item),
                icon: const Icon(Icons.inventory_2_outlined, size: 17),
                label: const Text('Move to collection'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on CollectXWishlistItem {
  CollectXWishlistItem copyWith({String? id, String? updatedAt}) => CollectXWishlistItem(
        id: id ?? this.id,
        name: name,
        game: game,
        setName: setName,
        number: number,
        targetPrice: targetPrice,
        priority: priority,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

class _WishlistItemDialog extends StatefulWidget {
  const _WishlistItemDialog({this.existing});
  final CollectXWishlistItem? existing;

  @override
  State<_WishlistItemDialog> createState() => _WishlistItemDialogState();
}

class _WishlistItemDialogState extends State<_WishlistItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _set;
  late final TextEditingController _number;
  late final TextEditingController _targetPrice;
  late final TextEditingController _notes;
  late String _game;
  late String _priority;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _name = TextEditingController(text: item?.name ?? '');
    _set = TextEditingController(text: item?.setName ?? '');
    _number = TextEditingController(text: item?.number ?? '');
    _targetPrice = TextEditingController(
        text: item != null && item.targetPrice > 0 ? item.targetPrice.toStringAsFixed(2) : '');
    _notes = TextEditingController(text: item?.notes ?? '');
    _game = item?.game ?? 'Pokémon';
    _priority = item?.priority ?? 'Normal';
  }

  @override
  void dispose() {
    _name.dispose();
    _set.dispose();
    _number.dispose();
    _targetPrice.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: CollectXColors.anthracite,
        title: Text(widget.existing == null ? 'Add to wishlist' : 'Edit wishlist card'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _game,
                  decoration: const InputDecoration(labelText: 'Trading card game'),
                  items: const [
                    'Pokémon', 'One Piece', 'Yu-Gi-Oh!', 'Magic', 'Lorcana',
                    'Flesh and Blood', 'Dragon Ball Super', 'Digimon',
                    'Star Wars Unlimited', 'Vanguard', 'Riftbound', 'Cyberpunk',
                  ].map((game) => DropdownMenuItem(value: game, child: Text(game))).toList(),
                  onChanged: (value) => setState(() => _game = value ?? _game),
                ),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Card name'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Enter a card name' : null,
                ),
                TextFormField(controller: _set, decoration: const InputDecoration(labelText: 'Set (optional)')),
                TextFormField(controller: _number, decoration: const InputDecoration(labelText: 'Card number (optional)')),
                TextFormField(
                  controller: _targetPrice,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Target price (€)', hintText: 'Optional'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final parsed = double.tryParse(value.replaceAll(',', '.'));
                    return parsed == null || !parsed.isFinite || parsed < 0
                        ? 'Enter a valid non-negative price'
                        : null;
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: _priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const ['High', 'Normal', 'Low']
                      .map((priority) => DropdownMenuItem(value: priority, child: Text(priority)))
                      .toList(),
                  onChanged: (value) => setState(() => _priority = value ?? 'Normal'),
                ),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              final item = widget.existing;
              Navigator.pop(
                context,
                CollectXWishlistItem(
                  id: item?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                  name: _name.text.trim(),
                  game: _game,
                  setName: _set.text.trim(),
                  number: _number.text.trim(),
                  targetPrice: _targetPrice.text.trim().isEmpty
                      ? 0
                      : double.parse(_targetPrice.text.replaceAll(',', '.')),
                  priority: _priority,
                  notes: _notes.text.trim(),
                  createdAt: item?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
                  updatedAt: DateTime.now().toUtc().toIso8601String(),
                ),
              );
            },
            child: Text(widget.existing == null ? 'Add card' : 'Save changes'),
          ),
        ],
      );
}
