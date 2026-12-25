import 'dart:convert';
import 'dart:io';

// Flutter 3.50 currently deprecates the Material umbrella import in favor of
// the not-yet-adopted material_ui package. Keep the stable Flutter SDK import.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../theme/collectx_colors.dart';

class ValoScannerPage extends StatefulWidget {
  const ValoScannerPage({super.key, required this.onCardConfirmed});

  final ValueChanged<Map<String, dynamic>> onCardConfirmed;

  @override
  State<ValoScannerPage> createState() => _ValoScannerPageState();
}

class _ValoScannerPageState extends State<ValoScannerPage> {
  // Supabase legacy anon key is a public client key, not a secret. The Valo API
  // key remains exclusively in Supabase Edge Function secrets.
  static const _supabaseUrl = 'https://bcsynyzmgboxkbhuicgu.supabase.co';
  static const _supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJjc3lueXptZ2JveGtiaHVpY2d1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTgxMjQ5NjksImV4cCI6MjExMzcwMDk2OX0.Gtzopl2YxidpYMpIoOSL9suIHKk-BovEEg-U--sk4w4';

  final _picker = ImagePicker();
  String _game = 'pokemon';
  XFile? _photo;
  List<XFile> _photos = [];
  List<List<Map<String, dynamic>>> _batchResults = [];
  int _scannedCount = 0;
  List<Map<String, dynamic>> _candidates = [];
  String? _status;
  String? _finishConfidence;
  String? _error;
  bool _busy = false;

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
  };

  Future<void> _takePhoto(ImageSource source) async {
    if (_busy) return;
    setState(() {
      _error = null;
      _candidates = [];
      _status = null;
      _photo = null;
      _photos = [];
      _batchResults = [];
    });
    try {
      if (source == ImageSource.gallery) {
        final picked = await _picker.pickMultiImage(
          imageQuality: 92,
          maxWidth: 2400,
          maxHeight: 2400,
          limit: 30,
        );
        if (picked.isEmpty || !mounted) return;
        setState(() {
          _photos = picked;
          _photo = picked.first;
          _batchResults = [];
          _scannedCount = 0;
        });
      } else {
        final picked = await _picker.pickImage(
          source: source,
          imageQuality: 92,
          maxWidth: 2400,
          maxHeight: 2400,
        );
        if (picked == null || !mounted) return;
        setState(() {
          _photo = picked;
          _photos = [picked];
          _batchResults = [];
          _scannedCount = 0;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Photo could not be opened. Check camera/photo permissions and try again.');
    }
  }

  Future<void> _scan() async {
    final photos = _photos.isNotEmpty ? List<XFile>.from(_photos) : (_photo == null ? <XFile>[] : <XFile>[_photo!]);
    if (photos.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _batchResults = [];
      _scannedCount = 0;
      _candidates = [];
      _status = null;
    });
    final results = <List<Map<String, dynamic>>>[];
    var failed = 0;
    try {
      final uri = Uri.parse('$_supabaseUrl/functions/v1/valo-scan');
      for (final photo in photos) {
        try {
          final request = http.MultipartRequest('POST', uri)
            ..headers['apikey'] = _supabaseAnonKey
            ..headers['Authorization'] = 'Bearer $_supabaseAnonKey'
            ..fields['game'] = _game
            ..files.add(await http.MultipartFile.fromPath('image', photo.path));
          final streamed = await request.send().timeout(const Duration(seconds: 45));
          final response = await http.Response.fromStream(streamed);
          final decoded = jsonDecode(response.body);
          if (decoded is! Map<String, dynamic>) throw const FormatException('Unexpected scanner response');
          if (response.statusCode < 200 || response.statusCode >= 300) {
            final code = decoded['error']?.toString() ?? 'scanner_error';
            throw Exception(_friendlyError(code, response.statusCode));
          }
          final result = decoded['result'];
          if (result is! Map<String, dynamic>) throw const FormatException('Scanner response did not contain a result');
          final rawCandidates = result['candidates'];
          final candidates = rawCandidates is List
              ? rawCandidates.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
              : <Map<String, dynamic>>[];
          results.add(candidates);
        } catch (_) {
          failed++;
          results.add([]);
        }
        if (!mounted) return;
        setState(() {
          _batchResults = List<List<Map<String, dynamic>>>.from(results);
          _scannedCount = results.length;
          _candidates = results.expand((group) => group).toList();
        });
      }
      if (!mounted) return;
      final matched = results.where((group) => group.isNotEmpty).length;
      setState(() {
        _status = matched == 0 ? 'no_match' : 'matched';
        _error = failed == photos.length
            ? 'None of the selected photos could be scanned. Check your connection and try again.'
            : failed > 0
                ? '$failed photo(s) could not be scanned. The other results are ready to review.'
                : matched < photos.length
                    ? 'No match was found for ${photos.length - matched} photo(s). You can still review the recognised cards.'
                    : null;
      });
    } on SocketException {
      if (mounted) setState(() => _error = 'No internet connection. Your photos have not been added.');
    } on FormatException {
      if (mounted) setState(() => _error = 'The scanner returned an unreadable response. Please try again.');
    } on Exception catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } catch (_) {
      if (mounted) setState(() => _error = 'The scan could not be completed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(String code, int status) {
    if (status == 429) return 'Valo.Vision scan limit reached. Try again later.';
    if (status == 403) return 'Valo.Vision is not enabled for this game or language on your account.';
    if (status == 503) return 'Scanner is not configured. Check the VALO_API_KEY secret in Supabase.';
    if (status == 504) return 'The scan took too long. Try again with a clearer photo.';
    if (status == 413) return 'Photo is too large. Choose a smaller image.';
    if (status == 415) return 'Use a JPEG, PNG or WebP photo.';
    if (status == 422) return 'Valo.Vision could not read this photo. Use one clear card, flat and in focus.';
    if (code == 'vision_provider_error') return 'Valo.Vision could not process this photo (HTTP $status).';
    return 'Scanner request failed (HTTP $status: $code).';
  }

  void _confirm(Map<String, dynamic> candidate, int groupIndex) {
    final card = candidate['card'];
    if (card is! Map) return;
    widget.onCardConfirmed(Map<String, dynamic>.from(card));
    setState(() {
      if (groupIndex >= 0 && groupIndex < _batchResults.length) {
        _batchResults[groupIndex] = [];
        _candidates = _batchResults.expand((group) => group).toList();
      }
      if (_batchResults.every((group) => group.isEmpty)) {
        _photos = [];
        _photo = null;
        _status = null;
        _finishConfidence = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        const Text('COLLECTX VISION', style: TextStyle(color: CollectXColors.cyan, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Card scanner', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: CollectXColors.white)),
        const SizedBox(height: 8),
        const Text('Photograph one card, review the matches and confirm the exact printing before adding it.', style: TextStyle(color: CollectXColors.muted, height: 1.45)),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          initialValue: _game,
          decoration: const InputDecoration(labelText: 'Trading card game', filled: true),
          dropdownColor: CollectXColors.anthracite,
          items: _games.entries.map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value))).toList(),
          onChanged: _busy ? null : (value) => setState(() => _game = value ?? _game),
        ),
        const SizedBox(height: 16),
        if (_photo != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.file(File(_photo!.path), height: 270, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox(height: 160, child: Center(child: Text('Photo preview unavailable')))),
          )
        else
          Container(
            height: 210,
            decoration: BoxDecoration(color: CollectXColors.anthracite, borderRadius: BorderRadius.circular(18), border: Border.all(color: CollectXColors.purple.withValues(alpha: .5))),
            child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.center_focus_strong, size: 54, color: CollectXColors.cyan),
              SizedBox(height: 12),
              Text('Place one card inside the frame', style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(height: 5),
              Text('Use even light and avoid reflections', style: TextStyle(color: CollectXColors.muted, fontSize: 12)),
            ]),
          ),
        if (_photos.length > 1) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${_photos.length} photos selected — batch mode', style: const TextStyle(color: CollectXColors.cyan, fontWeight: FontWeight.w700))),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _takePhoto(ImageSource.camera), icon: const Icon(Icons.camera_alt_outlined), label: const Text('Camera'))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _takePhoto(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: const Text('Gallery'))),
        ]),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _photos.isEmpty && _photo == null || _busy ? null : _scan,
          icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.auto_awesome),
          label: Text(_busy ? 'Scanning $_scannedCount / ${_photos.length}…' : _photos.length > 1 ? 'Scan ${_photos.length} photos' : 'Scan with Valo.Vision'),
        ),
        if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: Text('First scan may take up to 25 seconds. Keep CollectX open.', textAlign: TextAlign.center, style: TextStyle(color: CollectXColors.muted, fontSize: 12))),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0x33FF5252), borderRadius: BorderRadius.circular(12)), child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB4AB)))),
        ],
        if (_status != null) ...[
          const SizedBox(height: 22),
          Text(_status == 'matched' ? 'MATCH FOUND' : _status == 'ambiguous' ? 'PLEASE CONFIRM THE MATCH' : 'SCAN RESULT', style: const TextStyle(color: CollectXColors.cyan, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
          if (_finishConfidence == 'low') const Padding(padding: EdgeInsets.only(top: 8), child: Text('Check the set, card number and finish carefully. The image may match multiple printings.', style: TextStyle(color: CollectXColors.gold))),
          const SizedBox(height: 10),
          for (var i = 0; i < _batchResults.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Text('PHOTO ${i + 1} — ${_batchResults[i].isEmpty ? 'NO MATCH / FAILED' : 'REVIEW MATCH'}', style: const TextStyle(color: CollectXColors.gold, fontWeight: FontWeight.w800, letterSpacing: 1)),
            ),
            ..._batchResults[i].map((candidate) => _candidateTile(candidate, i)),
          ],
        ],
        const SizedBox(height: 14),
        const Text('Similarity scores compare candidates from this scan; they are not certainty percentages. Valo.Vision does not authenticate cards or grade their condition.', style: TextStyle(color: CollectXColors.muted, fontSize: 11, height: 1.4)),
      ],
    );
  }

  Widget _candidateTile(Map<String, dynamic> candidate, int groupIndex) {
    final card = candidate['card'];
    if (card is! Map) return const SizedBox.shrink();
    final data = Map<String, dynamic>.from(card);
    final edition = data['edition'];
    final setName = edition is Map ? edition['name']?.toString() ?? 'Unknown set' : 'Unknown set';
    final imageUrl = data['image_url']?.toString();
    return Card(
      color: CollectXColors.anthracite,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (imageUrl != null && imageUrl.startsWith('https://'))
            ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(imageUrl, width: 76, height: 106, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox(width: 76, height: 106, child: Icon(Icons.image_not_supported_outlined))))
          else
            const SizedBox(width: 76, height: 106, child: Icon(Icons.style_outlined, color: CollectXColors.cyan, size: 38)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data['name']?.toString() ?? 'Unknown card', style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('$setName • ${data['number'] ?? '—'}', style: const TextStyle(color: CollectXColors.muted, fontSize: 12)),
            Text('Language: ${data['language'] ?? 'unknown'}', style: const TextStyle(color: CollectXColors.muted, fontSize: 12)),
            Text('Similarity: ${candidate['score'] ?? '—'}', style: const TextStyle(color: CollectXColors.muted, fontSize: 11)),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () => _confirm(candidate, groupIndex), child: const Text('Confirm and add'))),
          ])),
        ]),
      ),
    );
  }
}
