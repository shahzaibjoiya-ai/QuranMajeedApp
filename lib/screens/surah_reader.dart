import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class SurahScreen extends StatefulWidget {
  final int number;
  final String? name;

  const SurahScreen({super.key, required this.number, this.name});

  @override
  State<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends State<SurahScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _ayahs = [];
  Map<String, dynamic>? _meta;
  // Paging
  late final PageController _pageController;
  int _currentPage = 0;

  // Audio
  List<dynamic> _audioEditions = [];
  String? _selectedAudioEdition;
  List<String> _audioUrls = [];
  int _currentAudioIndex = 0;
  final AudioPlayer _audioPlayer = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;

  @override
  void initState() {
    super.initState();
    _audioPlayer.onPlayerComplete.listen((_) => _onAudioComplete());
    _pageController = PageController();
    _fetchAudioEditions();
    _fetchSurah();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _fetchAudioEditions() async {
    try {
      final uri = Uri.parse('http://api.alquran.cloud/v1/edition');
      final resp = await http.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return;
      final Map<String, dynamic> data =
          json.decode(resp.body) as Map<String, dynamic>;
      final List<dynamic> editions = data['data'] as List<dynamic>;
      setState(() {
        _audioEditions = editions
            .where((e) => (e['type'] ?? '') == 'audio')
            .toList();
        if (_audioEditions.isNotEmpty) {
          _selectedAudioEdition = _audioEditions.first['identifier'] as String?;
        }
      });
    } catch (_) {
      // ignore errors for editions list; audio selection remains empty
    }
  }

  Future<void> _fetchSurah([String? edition]) async {
    setState(() {
      _loading = true;
      _error = null;
      _audioUrls = [];
      _currentAudioIndex = 0;
    });

    try {
      final base = 'http://api.alquran.cloud/v1/surah/${widget.number}';
      final uri = edition == null
          ? Uri.parse(base)
          : Uri.parse('$base/${Uri.encodeComponent(edition)}');
      final resp = await http.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) {
        setState(() {
          _error = 'Failed to load surah: ${resp.statusCode}';
          _loading = false;
        });
        return;
      }

      final Map<String, dynamic> data =
          json.decode(resp.body) as Map<String, dynamic>;
      final Map<String, dynamic> surahData =
          data['data'] as Map<String, dynamic>;
      final List<dynamic> ayahs = surahData['ayahs'] as List<dynamic>;

      final List<String> audioUrls = ayahs
          .map((a) => (a['audio'] ?? '') as String)
          .where((s) => s.isNotEmpty)
          .cast<String>()
          .toList();

      setState(() {
        _ayahs = ayahs;
        _meta = surahData;
        _audioUrls = audioUrls;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error fetching surah: $e';
        _loading = false;
      });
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to play audio: $e')));
    }
  }

  Future<void> _pauseAudio() async {
    await _audioPlayer.pause();
    setState(() => _playerState = PlayerState.paused);
  }

  Future<void> _resumeAudio() async {
    await _audioPlayer.resume();
    setState(() => _playerState = PlayerState.playing);
  }

  // stop method intentionally removed; using pause/resume/playIndex controls instead

  @override
  Widget build(BuildContext context) {
    final title =
        widget.name ?? (_meta?['englishName'] ?? 'Surah ${widget.number}');
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text('$title'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _fetchSurah(_selectedAudioEdition),
            ),
          ],
        ),
        body: Column(
          children: [
            if (_audioEditions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Text('Reciter: '),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _selectedAudioEdition,
                        items: _audioEditions.map<DropdownMenuItem<String>>((
                          e,
                        ) {
                          final id = e['identifier'] as String? ?? '';
                          final name = e['englishName'] as String? ?? id;
                          return DropdownMenuItem(value: id, child: Text(name));
                        }).toList(),
                        onChanged: (val) {
                          setState(() => _selectedAudioEdition = val);
                          _fetchSurah(val);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(child: _buildBody()),
            if (_audioUrls.isNotEmpty) _buildPlayerControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null)
      return Center(
        child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
      );

    // Convert ayahs into pages. For simplicity we group a fixed number of ayahs per page.
    // You can adjust `ayahsPerPage` or implement dynamic layout based on available height.
    if (_ayahs.isEmpty) return const Center(child: Text('No ayahs available'));

    const int ayahsPerPage = 10;
    final int pageCount = (_ayahs.length + ayahsPerPage - 1) ~/ ayahsPerPage;

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: pageCount,
            onPageChanged: (p) => setState(() => _currentPage = p),
            itemBuilder: (context, pageIndex) {
              final start = pageIndex * ayahsPerPage;
              final end = (start + ayahsPerPage).clamp(0, _ayahs.length);
              final pageAyahs = _ayahs.sublist(start, end);

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pageIndex == 0) ...[
                      // Surah header appears at top of first page
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_meta?['name'] ?? ''} — ${_meta?['englishName'] ?? ''}',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_meta?['numberOfAyahs'] ?? ''} ayahs • ${_meta?['revelationType'] ?? ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ],

                    // Ayahs for this page
                    ...List.generate(pageAyahs.length, (i) {
                      final ayah = pageAyahs[i] as Map<String, dynamic>;
                      final text = ayah['text'] ?? '';
                      final numInSurah =
                          ayah['numberInSurah'] ?? (start + i + 1);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                text.toString(),
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 20),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Ayah $numInSurah',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),

        // Simple page indicator
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('Page ${_currentPage + 1} / $pageCount'),
        ),
      ],
    );
  }

  Widget _buildPlayerControls() {
    final total = _audioUrls.length;
    final current = (_currentAudioIndex + 1).clamp(1, total);
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Ayah $current / $total'),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.skip_previous),
                onPressed: _currentAudioIndex > 0
                    ? () => _playIndex(_currentAudioIndex - 1)
                    : null,
              ),
              IconButton(
                icon: Icon(
                  _playerState == PlayerState.playing
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_fill,
                ),
                iconSize: 36,
                onPressed: () async {
                  if (_playerState == PlayerState.playing) {
                    await _pauseAudio();
                  } else if (_playerState == PlayerState.paused) {
                    await _resumeAudio();
                  } else {
                    await _playIndex(_currentAudioIndex);
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.skip_next),
                onPressed: _currentAudioIndex + 1 < total
                    ? () => _playIndex(_currentAudioIndex + 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
