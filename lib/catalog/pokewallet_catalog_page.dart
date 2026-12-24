// ignore_for_file: deprecated_member_use

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/collectx_colors.dart';

class PokewalletCatalogPage extends StatefulWidget {
  const PokewalletCatalogPage({super.key});

  @override
  State<PokewalletCatalogPage> createState() => _PokewalletCatalogPageState();
}

class _PokewalletCatalogPageState extends State<PokewalletCatalogPage> {
  static const _baseUrl = 'https://bcsynyzmgboxkbhuicgu.supabase.co';
  static const _publishableKey = 'sb_publishable_TBfp10v7ftZk3hh5O5PncQ_G2dj49F0';

  static const _games = <String, String>{
    'pokemon': 'Pokémon',
    'onepiece': 'One Piece',
    'yugioh': 'Yu-Gi-Oh!',
    'magic': 'Magic: The Gathering',
    'lorcana': 'Disney Lorcana',
    'vanguard': 'Cardfight!! Vanguard',
    'flesh_and_blood': 'Flesh and Blood',
    'dragonball_super': 'Dragon Ball Super',
    'digimon': 'Digimon',
    'star_wars_unlimited': 'Star Wars Unlimited',
    'riftbound': 'Riftbound',
    'cyberpunk': 'Cyberpunk TCG',
  };

  final _query = TextEditingController();
  String _game = 'pokemon';
  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _cards = [];
  String? _rateLimitHour;
  String? _rateLimitDay;
  String? _fetchedAt;

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.length < 2) {
      setState(() => _error = 'Enter at least 2 characters to search.');
      return;
    }
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      setState(() => _error = 'Sign in to search the PokéWallet catalogue. Offline mode is still available for your saved cards.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _cards = [];
    });

    try {
      final uri = Uri.parse('$_baseUrl/functions/v1/pokewallet').replace(queryParameters: {
        'action': 'search',
        'game': _game,
        'q': query,
        'page': '1',
        'limit': '30',
      });
      final response = await http.get(uri, headers: {
        'apikey': _publishableKey,
        'Authorization': 'Bearer ${session.accessToken}',
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 25));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected catalogue response.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final code = decoded['error']?.toString() ?? 'catalogue_error';
        throw Exception(_friendlyError(code, response.statusCode));
      }
      final payload = decoded['data'];
      final records = _extractRecords(payload);
      if (!mounted) return;
      setState(() {
        _cards = records;
        final limits = decoded['rate_limit'];
        if (limits is Map) {
          _rateLimitHour = limits['hour_remaining']?.toString();
          _rateLimitDay = limits['day_remaining']?.toString();
        }
        _fetchedAt = decoded['fetched_at']?.toString();
        if (records.isEmpty) _error = 'No cards found. Try another spelling or select a different TCG.';
      });
    } on http.ClientException {
      if (mounted) setState(() => _error = 'Could not reach the catalogue. Check your internet connection.');
    } on FormatException {
      if (mounted) setState(() => _error = 'The catalogue returned an unreadable response. Please try again.');
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } catch (_) {
      if (mounted) setState(() => _error = 'Catalogue search failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Map<String, dynamic>> _extractRecords(dynamic payload) {
    if (payload is List) {
      return payload.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
    }
    if (payload is Map) {
      for (final key in ['cards', 'results', 'items', 'data']) {
        final value = payload[key];
        if (value is List) {
          return value.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
        }
      }
      if (payload.containsKey('id') || payload.containsKey('name') || payload.containsKey('title')) {
        return [Map<String, dynamic>.from(payload)];
      }
    }
    return [];
  }

  String _friendlyError(String code, int status) {
    if (status == 401) return 'Your session expired. Sign in again to continue.';
    if (status == 403) return 'This catalogue request is not allowed for your account.';
    if (status == 404) return 'The requested catalogue route was not found.';
    if (status == 429 || code == 'provider_rate_limit') return 'PokéWallet rate limit reached. Wait before searching again.';
    if (status == 503 && code == 'catalogue_not_configured') return 'PokéWallet is not configured in CollectX yet. The POKEWALLET_API_KEY secret must be added to this Supabase project.';
    if (status == 504) return 'PokéWallet took too long to respond. Try again.';
    return 'Catalogue request failed (HTTP $status: $code).';
  }

  String _firstText(Map<String, dynamic> data, List<String> keys, String fallback) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) return value.toString();
    }
    return fallback;
  }

  String? _imageUrl(Map<String, dynamic> data) {
    final value = _firstText(data, ['image_url', 'image', 'imageUrl', 'small_image'], '');
    if (value.startsWith('https://')) return value;
    return null;
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          const Text('POKÉWALLET CATALOGUE', style: TextStyle(color: CollectXColors.cyan, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Find a card', style: TextStyle(color: CollectXColors.white, fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Search the multi-TCG catalogue. Market prices are shown only when the provider returns them.', style: TextStyle(color: CollectXColors.muted, height: 1.45)),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _game,
            decoration: const InputDecoration(labelText: 'Trading card game', filled: true),
            dropdownColor: CollectXColors.anthracite,
            items: _games.entries.map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value))).toList(),
            onChanged: _busy ? null : (value) => setState(() => _game = value ?? _game),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _query,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _busy ? null : _search(),
            decoration: InputDecoration(
              labelText: 'Card name or search term',
              filled: true,
              suffixIcon: IconButton(onPressed: _busy ? null : _search, icon: const Icon(Icons.search)),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _search,
            icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.search),
            label: Text(_busy ? 'Searching…' : 'Search catalogue'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0x332D2E3D), borderRadius: BorderRadius.circular(12)),
              child: Text(_error!, style: const TextStyle(color: CollectXColors.gold)),
            ),
          ],
          if (_cards.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('${_cards.length} results', style: const TextStyle(color: CollectXColors.cyan, fontWeight: FontWeight.w800)),
            ..._cards.map(_cardTile),
            if (_fetchedAt != null) Text('Retrieved: $_fetchedAt', style: const TextStyle(color: CollectXColors.muted, fontSize: 10)),
            if (_rateLimitHour != null || _rateLimitDay != null)
              Text('Provider quota remaining — hour: ${_rateLimitHour ?? '—'}, day: ${_rateLimitDay ?? '—'}',
                  style: const TextStyle(color: CollectXColors.muted, fontSize: 10)),
          ],
        ],
      );

  Widget _cardTile(Map<String, dynamic> data) {
    final name = _firstText(data, ['name', 'title', 'card_name', 'name_en'], 'Unnamed card');
    final set = _firstText(data, ['set_name', 'setName', 'set', 'edition'], 'Set not supplied');
    final number = _firstText(data, ['number', 'collector_number', 'card_number'], '—');
    final rarity = _firstText(data, ['rarity'], '');
    final image = _imageUrl(data);
    final price = data['price'] ?? data['market_price'] ?? data['marketPrice'];
    final currency = _firstText(data, ['currency'], '');
    return Card(
      color: CollectXColors.anthracite,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (image != null)
            ClipRRect(borderRadius: BorderRadius.circular(8),
              child: Image.network(image, width: 72, height: 100, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox(width: 72, height: 100, child: Icon(Icons.image_not_supported_outlined))))
          else
            const SizedBox(width: 72, height: 100, child: Icon(Icons.style_outlined, color: CollectXColors.cyan, size: 34)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('$set • $number', style: const TextStyle(color: CollectXColors.muted, fontSize: 12)),
            if (rarity.isNotEmpty) Text(rarity, style: const TextStyle(color: CollectXColors.muted, fontSize: 11)),
            if (price != null) Text('Price: $price ${currency.isNotEmpty ? currency : ''}', style: const TextStyle(color: CollectXColors.gold, fontSize: 12)),
          ])),
        ]),
      ),
    );
  }
}
