import 'package:supabase_flutter/supabase_flutter.dart';

/// Additive collection sync. Card-specific collector fields live in metadata
/// so older schema versions can be upgraded without losing the card identity.
class CollectionCloudSync {
  CollectionCloudSync(this._client);

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> sync(
    List<Map<String, dynamic>> localCards,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Sign in to sync your collection.');

    final existingCollection = await _client
        .from('collections')
        .select('id')
        .eq('user_id', user.id)
        .eq('name', 'My Collection')
        .maybeSingle();

    final collectionId = existingCollection?['id'] as String? ??
        (await _client
            .from('collections')
            .insert({
              'user_id': user.id,
              'name': 'My Collection',
              'game': 'multi',
            })
            .select('id')
            .single())['id'] as String;

    final remoteRows = await _client
        .from('collection_cards')
        .select('id,provider_card_id,game,name,set_name,card_number,language,variant,quantity,metadata,updated_at')
        .eq('user_id', user.id)
        .eq('collection_id', collectionId);

    final byIdentity = <String, Map<String, dynamic>>{
      for (final row in remoteRows)
        _identity(
          game: row['game']?.toString() ?? '',
          cardId: row['provider_card_id']?.toString() ?? '',
          name: row['name']?.toString() ?? '',
          setName: row['set_name']?.toString() ?? '',
          number: row['card_number']?.toString() ?? '',
          language: row['language']?.toString() ?? '',
          variant: row['variant']?.toString() ?? '',
        ): Map<String, dynamic>.from(row),
    };

    for (final card in localCards) {
      final identity = _identity(
        game: card['game']?.toString() ?? '',
        cardId: card['cardId']?.toString() ?? '',
        name: card['name']?.toString() ?? '',
        setName: card['setName']?.toString() ?? '',
        number: card['number']?.toString() ?? '',
        language: card['language']?.toString() ?? '',
        variant: card['variant']?.toString() ?? '',
      );
      final remote = byIdentity[identity];
      final quantity = (card['quantity'] as num?)?.toInt() ?? 1;
      final localUpdatedAt = DateTime.tryParse(card['updatedAt']?.toString() ?? '');
      final remoteTimestamp = remote?['metadata'] is Map
          ? DateTime.tryParse(
              (remote!['metadata'] as Map)['_clientUpdatedAt']?.toString() ?? '')
          : null;
      final effectiveUpdatedAt = localUpdatedAt ?? remoteTimestamp ??
          (remote == null ? DateTime.now().toUtc() : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
      final metadata = <String, dynamic>{
        '_clientUpdatedAt': effectiveUpdatedAt.toUtc().toIso8601String(),
        'rarity': card['rarity'] ?? '',
        'condition': card['condition'] ?? 'Near Mint',
        'purchasePrice': card['purchasePrice'] ?? 0,
        'marketValue': card['marketValue'] ?? 0,
        'notes': card['notes'] ?? '',
        'storageLocation': card['storageLocation'] ?? '',
      };
      final values = <String, dynamic>{
        'user_id': user.id,
        'collection_id': collectionId,
        'provider': 'pokewallet',
        'provider_card_id': (card['cardId']?.toString().isNotEmpty ?? false)
            ? card['cardId'].toString()
            : null,
        'game': card['game']?.toString() ?? 'Unknown',
        'name': card['name']?.toString() ?? 'Unknown card',
        'set_name': card['setName']?.toString() ?? '',
        'card_number': card['number']?.toString() ?? '',
        'language': card['language']?.toString() ?? '',
        'variant': card['variant']?.toString() ?? '',
        'quantity': quantity,
        'metadata': metadata,
      };

      if (remote == null) {
        final inserted = await _client
            .from('collection_cards')
            .insert(values)
            .select('id,provider_card_id,game,name,set_name,card_number,language,variant,quantity,metadata')
            .single();
        byIdentity[identity] = Map<String, dynamic>.from(inserted);
      } else {
        // Repeated syncs must not increment quantity or discard card metadata.
        final remoteQuantity = (remote['quantity'] as num?)?.toInt() ?? 1;
        final mergedQuantity = quantity > remoteQuantity ? quantity : remoteQuantity;
        final remoteMetadata = remote['metadata'] is Map
            ? Map<String, dynamic>.from(remote['metadata'] as Map)
            : <String, dynamic>{};
        final remoteUpdatedAt =
            DateTime.tryParse(remoteMetadata['_clientUpdatedAt']?.toString() ?? '');
        final localTimestamp = DateTime.parse(metadata['_clientUpdatedAt'] as String);
        // Keep the newest device edit. A legacy cloud row without a client
        // timestamp accepts local metadata once; later stale devices cannot
        // replace it simply by syncing again.
        final localIsNewer = remoteUpdatedAt == null ||
            localTimestamp.isAfter(remoteUpdatedAt);
        final mergedMetadata = localIsNewer
            ? {...remoteMetadata, ...metadata}
            : remoteMetadata;
        await _client.from('collection_cards').update({
          ...values,
          'quantity': mergedQuantity,
          'metadata': mergedMetadata,
        }).eq('id', remote['id']);
        remote['quantity'] = mergedQuantity;
        remote['metadata'] = mergedMetadata;
      }
    }

    final finalRows = await _client
        .from('collection_cards')
        .select('provider_card_id,game,name,set_name,card_number,language,variant,quantity,metadata')
        .eq('user_id', user.id)
        .eq('collection_id', collectionId);

    return finalRows.map<Map<String, dynamic>>((row) {
      final metadata = row['metadata'] is Map
          ? Map<String, dynamic>.from(row['metadata'] as Map)
          : <String, dynamic>{};
      return {
        'name': row['name'] ?? '',
        'game': row['game'] ?? '',
        'setName': row['set_name'] ?? '',
        'number': row['card_number'] ?? '',
        'quantity': row['quantity'] ?? 1,
        'cardId': row['provider_card_id'] ?? '',
        'language': row['language'] ?? '',
        'rarity': metadata['rarity'] ?? '',
        'variant': row['variant'] ?? '',
        'condition': metadata['condition'] ?? 'Near Mint',
        'purchasePrice': metadata['purchasePrice'] ?? 0,
        'marketValue': metadata['marketValue'] ?? 0,
        'notes': metadata['notes'] ?? '',
        'storageLocation': metadata['storageLocation'] ?? '',
        'updatedAt': metadata['_clientUpdatedAt'] ?? '',
      };
    }).toList();
  }

  String _identity({
    required String game,
    required String cardId,
    required String name,
    required String setName,
    required String number,
    required String language,
    required String variant,
  }) {
    final stableCard = cardId.isNotEmpty
        ? 'id:$cardId'
        : 'name:${name.toLowerCase()}|${setName.toLowerCase()}|$number';
    return '${game.toLowerCase()}|$stableCard|${language.toLowerCase()}|${variant.toLowerCase()}';
  }
}
