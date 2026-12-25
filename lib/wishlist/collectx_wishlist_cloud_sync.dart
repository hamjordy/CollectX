import 'package:supabase_flutter/supabase_flutter.dart';

/// Syncs a user's wishlist with per-user RLS and timestamp-based conflict
/// resolution. Deletions are retained as cloud tombstones to prevent stale
/// devices from silently restoring removed entries.
class CollectXWishlistCloudSync {
  CollectXWishlistCloudSync(this._client);

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> sync({
    required List<Map<String, dynamic>> localItems,
    required Map<String, String> deletedIds,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in to sync your wishlist.');

    final initialRows = await _client
        .from('wishlist_items')
        .select()
        .eq('user_id', user.id);
    final remoteById = <String, Map<String, dynamic>>{
      for (final row in initialRows)
        row['id'].toString(): Map<String, dynamic>.from(row),
    };

    for (final entry in deletedIds.entries) {
      final remote = remoteById[entry.key];
      if (remote == null) continue;
      final deletedAt = DateTime.tryParse(entry.value);
      final remoteUpdatedAt = DateTime.tryParse(remote['updated_at']?.toString() ?? '');
      if (deletedAt == null ||
          (remoteUpdatedAt != null && !deletedAt.isAfter(remoteUpdatedAt))) {
        continue;
      }
      await _client.from('wishlist_items').update({
        'deleted_at': deletedAt.toUtc().toIso8601String(),
        'updated_at': deletedAt.toUtc().toIso8601String(),
      }).eq('user_id', user.id).eq('id', entry.key);
      remote['deleted_at'] = deletedAt.toUtc().toIso8601String();
      remote['updated_at'] = deletedAt.toUtc().toIso8601String();
    }

    for (final item in localItems) {
      final itemId = item['id']?.toString() ?? '';
      final remote = remoteById[itemId];
      final localUpdatedAt = DateTime.tryParse(item['updatedAt']?.toString() ?? '') ??
          DateTime.tryParse(item['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      final remoteUpdatedAt = DateTime.tryParse(remote?['updated_at']?.toString() ?? '');
      final remoteDeletedAt = DateTime.tryParse(remote?['deleted_at']?.toString() ?? '');

      if (remoteDeletedAt != null &&
          remoteUpdatedAt != null &&
          !localUpdatedAt.isAfter(remoteUpdatedAt)) {
        continue;
      }
      if (remoteUpdatedAt != null && remoteUpdatedAt.isAfter(localUpdatedAt)) {
        continue;
      }

      await _client.from('wishlist_items').upsert({
        'user_id': user.id,
        'id': itemId,
        'name': item['name'],
        'game': item['game'],
        'set_name': item['setName'],
        'card_number': item['number'],
        'target_price': item['targetPrice'],
        'priority': item['priority'],
        'notes': item['notes'],
        'created_at': (item['createdAt']?.toString().isNotEmpty ?? false)
            ? item['createdAt']
            : localUpdatedAt.toUtc().toIso8601String(),
        'updated_at': localUpdatedAt.toUtc().toIso8601String(),
        'deleted_at': null,
      }, onConflict: 'user_id,id');
    }

    final finalRows = await _client
        .from('wishlist_items')
        .select()
        .eq('user_id', user.id)
        .isFilter('deleted_at', null)
        .order('created_at');

    return finalRows
        .map<Map<String, dynamic>>((row) => {
              'id': row['id'].toString(),
              'name': row['name']?.toString() ?? '',
              'game': row['game']?.toString() ?? 'Pokémon',
              'setName': row['set_name']?.toString() ?? '',
              'number': row['card_number']?.toString() ?? '',
              'targetPrice': (row['target_price'] as num?)?.toDouble() ?? 0,
              'priority': row['priority']?.toString() ?? 'Normal',
              'notes': row['notes']?.toString() ?? '',
              'createdAt': row['created_at']?.toString() ?? '',
              'updatedAt': row['updated_at']?.toString() ?? '',
            })
        .where((item) => item['name'].toString().trim().isNotEmpty)
        .toList();
  }
}
