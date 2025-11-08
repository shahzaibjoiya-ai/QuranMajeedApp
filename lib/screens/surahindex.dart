import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'surah_reader.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _surahs = [];
  List<dynamic> _filtered = [];

  // Audio playback state
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _audioEditionId;
  List<String> _audioUrls = [];
  int _currentAudioIndex = 0;
  String? _playingSurahName;
  int? _playingSurahNumber;
  PlayerState _playerState = PlayerState.stopped;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _fetchSurahs();
    _audioPlayer.onPlayerComplete.listen((_) => _onAudioComplete());
    _fetchAudioEdition();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _applyFilter(_searchController.text);
  }

  Future<void> _fetchSurahs() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final uri = Uri.parse('http://api.alquran.cloud/v1/surah');
      final resp = await http.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) {
        setState(() {
          _error = 'Failed to load surah list: ${resp.statusCode}';
          _loading = false;
        });
        return;
      }

      final Map<String, dynamic> data = json.decode(resp.body) as Map<String, dynamic>;
      final List<dynamic> surahs = data['data'] as List<dynamic>;

      setState(() {
        _surahs = surahs;
        _filtered = List<dynamic>.from(_surahs);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error fetching surah list: $e';
        _loading = false;
      });
    }
  }

  void _applyFilter(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() => _filtered = List<dynamic>.from(_surahs));
      return;
    }

    final List<dynamic> result = _surahs.where((item) {
      final map = item as Map<String, dynamic>;
      final number = map['number']?.toString() ?? '';
      final name = (map['name'] ?? '').toString();
      final english = (map['englishName'] ?? '').toString();
      final translation = (map['englishNameTranslation'] ?? '').toString();

      return number.contains(q) || name.toLowerCase().contains(q) || english.toLowerCase().contains(q) || translation.toLowerCase().contains(q);
    }).toList();

    setState(() => _filtered = result);
  }

  Future<void> _onRefresh() async {
    await _fetchSurahs();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Surah Index'),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchSurahs),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search surah by name, english name or number',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            Expanded(child: _buildBody()),
            if (_audioUrls.isNotEmpty) _buildMiniPlayer(),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _fetchSurahs, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _filtered.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = _filtered[index] as Map<String, dynamic>;
          final number = item['number'] ?? '';
          final name = item['name'] ?? '';
          final english = item['englishName'] ?? '';
          final ayahs = item['numberOfAyahs'] ?? '';
          final revelation = item['revelationType'] ?? '';

          return ListTile(
            leading: CircleAvatar(child: Text(number.toString())),
            title: Text('$name — $english'),
            subtitle: Text('$ayahs ayahs • $revelation'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.book),
                  tooltip: 'Read',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SurahScreen(number: number is int ? number : int.parse(number.toString()), name: name.toString())),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.play_arrow),
                  tooltip: 'Play audio',
                  onPressed: () => _playSurahAudio(number is int ? number : int.parse(number.toString()), name.toString()),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMiniPlayer() {
    final total = _audioUrls.length;
    final current = (_currentAudioIndex + 1).clamp(1, total);
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(_playingSurahName ?? 'Playing')),
          Text('$current / $total'),
          IconButton(
            icon: const Icon(Icons.skip_previous),
            onPressed: _currentAudioIndex > 0 ? () => _playIndex(_currentAudioIndex - 1) : null,
          ),
          IconButton(
            icon: Icon(_playerState == PlayerState.playing ? Icons.pause : Icons.play_arrow),
            onPressed: () async {
              if (_playerState == PlayerState.playing) {
                await _audioPlayer.pause();
                setState(() => _playerState = PlayerState.paused);
              } else if (_playerState == PlayerState.paused) {
                await _audioPlayer.resume();
                setState(() => _playerState = PlayerState.playing);
              } else {
                await _playIndex(_currentAudioIndex);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.skip_next),
            onPressed: _currentAudioIndex + 1 < total ? () => _playIndex(_currentAudioIndex + 1) : null,
          ),
        ],
      ),
    );
  }

  Future<void> _fetchAudioEdition() async {
    try {
      final uri = Uri.parse('http://api.alquran.cloud/v1/edition');
      final resp = await http.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return;
      final Map<String, dynamic> data = json.decode(resp.body) as Map<String, dynamic>;
      final List<dynamic> editions = data['data'] as List<dynamic>;
      final firstAudio = editions.firstWhere((e) => (e['type'] ?? '') == 'audio', orElse: () => null);
      if (firstAudio != null) {
        setState(() => _audioEditionId = firstAudio['identifier'] as String?);
      }
    } catch (_) {}
  }

  Future<void> _playSurahAudio(int number, String name) async {
    // If same surah, toggle play/pause
    if (_playingSurahNumber == number && _audioUrls.isNotEmpty) {
      if (_playerState == PlayerState.playing) {
        await _audioPlayer.pause();
        setState(() => _playerState = PlayerState.paused);
      } else if (_playerState == PlayerState.paused) {
        await _audioPlayer.resume();
        setState(() => _playerState = PlayerState.playing);
      } else {
        await _playIndex(_currentAudioIndex);
      }
      return;
    }

    // New surah selected: fetch its audio urls
    setState(() {
      _playingSurahName = name;
      _playingSurahNumber = number;
      _audioUrls = [];
      _currentAudioIndex = 0;
      _playerState = PlayerState.stopped;
    });

    try {
      final editionSegment = _audioEditionId != null ? '/${Uri.encodeComponent(_audioEditionId!)}' : '';
      final uri = Uri.parse('http://api.alquran.cloud/v1/surah/$number$editionSegment');
      final resp = await http.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Audio not available (status ${resp.statusCode})')));
        return;
      }
      final Map<String, dynamic> data = json.decode(resp.body) as Map<String, dynamic>;
      final Map<String, dynamic> surahData = data['data'] as Map<String, dynamic>;
      final List<dynamic> ayahs = surahData['ayahs'] as List<dynamic>;
      final urls = ayahs.map((a) => (a['audio'] ?? '') as String).where((s) => s.isNotEmpty).cast<String>().toList();
      if (urls.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No audio URLs in this edition')));
        return;
      }
      setState(() {
        _audioUrls = urls;
      });
      await _playIndex(0);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading audio: $e')));
    }
  }

  Future<void> _playIndex(int idx) async {
    if (idx < 0 || idx >= _audioUrls.length) return;
    final url = _audioUrls[idx];
    try {
      await _audioPlayer.play(UrlSource(url));
      setState(() {
        _currentAudioIndex = idx;
        _playerState = PlayerState.playing;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to play audio: $e')));
    }
  }

  void _onAudioComplete() {
    if (_currentAudioIndex + 1 < _audioUrls.length) {
      _playIndex(_currentAudioIndex + 1);
    } else {
      setState(() {
        _playerState = PlayerState.stopped;
      });
    }
  }

}
