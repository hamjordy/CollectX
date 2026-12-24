import 'package:supabase_flutter/supabase_flutter.dart';

/// Conflict-safe, additive sync for the local collection.
/// Cloud rows are never deleted by this first sync implementation.
class CollectionCloudSync {
  CollectionCloudSync(this._client);

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> sync(
    List<Map<String, dynamic>> localCards, {
    bool pruneRemote = false,
  }) async {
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
        .select('id,provider_card_id,game,name,set_name,card_number,language,variant,quantity')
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
      };
      if (remote == null) {
        final inserted = await _client
            .from('collection_cards')
            .insert(values)
            .select('id,provider_card_id,game,name,set_name,card_number,language,variant,quantity')
            .single();
        byIdentity[identity] = Map<String, dynamic>.from(inserted);
      } else {
        // Use the larger quantity to avoid repeated syncs incrementing duplicates.
        final mergedQuantity = quantity > ((remote['quantity'] as num?)?.toInt() ?? 1)
            ? quantity
            : ((remote['quantity'] as num?)?.toInt() ?? 1);
        await _client.from('collection_cards').update({
          ...values,
          'quantity': mergedQuantity,
        }).eq('id', remote['id']);
        remote['quantity'] = mergedQuantity;
      }
    }

    if (pruneRemote) {
      final localIdentities = localCards.map((card) => _identity(
        game: card['game']?.toString() ?? '',
        cardId: card['cardId']?.toString() ?? '',
        name: card['name']?.toString() ?? '',
        setName: card['setName']?.toString() ?? '',
        number: card['number']?.toString() ?? '',
        language: card['language']?.toString() ?? '',
        variant: card['variant']?.toString() ?? '',
      )).toSet();
      for (final row in remoteRows) {
        final identity = _identity(
          game: row['game']?.toString() ?? '',
          cardId: row['provider_card_id']?.toString() ?? '',
          name: row['name']?.toString() ?? '',
          setName: row['set_name']?.toString() ?? '',
          number: row['card_number']?.toString() ?? '',
          language: row['language']?.toString() ?? '',
          variant: row['variant']?.toString() ?? '',
        );
        if (!localIdentities.contains(identity)) {
          await _client.from('collection_cards').delete().eq('id', row['id']);
        }
      }
    }

    final finalRows = await _client
        .from('collection_cards')
        .select('provider_card_id,game,name,set_name,card_number,language,variant,quantity')
        .eq('user_id', user.id)
        .eq('collection_id', collectionId);

    return finalRows.map<Map<String, dynamic>>((row) => {
      'name': row['name'] ?? '',
      'game': row['game'] ?? '',
      'setName': row['set_name'] ?? '',
      'number': row['card_number'] ?? '',
      'quantity': row['quantity'] ?? 1,
      'cardId': row['provider_card_id'] ?? '',
      'language': row['language'] ?? '',
      'rarity': '',
      'variant': row['variant'] ?? '',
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
    final stableCard = cardId.isNotEmpty ? 'id:$cardId' : 'name:${name.toLowerCase()}|$setName|$number';
    return '${game.toLowerCase()}|$stableCard|${language.toLowerCase()}|${variant.toLowerCase()}';
  }
}
