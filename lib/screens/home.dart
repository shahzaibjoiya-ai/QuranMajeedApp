import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'surahindex.dart';
import 'juzz.dart';
import 'bookmark.dart';
import 'tajweed.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: EdgeInsets.all(16),
        children: [
          GreetingCard(),
          SizedBox(height: 16),
          TodayHadithCard(),
          SizedBox(height: 16),
          FeatureGrid(),
          SizedBox(height: 24),
          Text(
            'Recent Surahs',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 12),
          ...List.generate(
            5,
            (i) => SurahTile(index: i + 1, name: 'Surah ${i + 1}'),
          ),
          SizedBox(height: 80),
        ],
      ),
    );
  }
}

class GreetingCard extends StatelessWidget {
  const GreetingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [Colors.indigo.shade700, Colors.deepPurple.shade700]
              : [Colors.indigo.shade300, Colors.indigo.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.qr_code, size: 56, color: Colors.white70),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assalamualaikum',
                  style: TextStyle(color: Colors.white70),
                ),
                SizedBox(height: 6),
                Text(
                  'Start your recitation today',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Tap Quran to continue from last read.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TodayHadithCard extends StatefulWidget {
  const TodayHadithCard({super.key});

  @override
  State<TodayHadithCard> createState() => _TodayHadithCardState();
}

class _TodayHadithCardState extends State<TodayHadithCard> {
  String? _hadith;
  DateTime? _lastSet;

  static const _prefsKeyHadith = 'today_hadith_text';
  static const _prefsKeyTime = 'today_hadith_time';

  // Local fallback list of hadiths (small sample). You may replace this with API fetch.
  final List<String> _fallbackHadiths = [
    'Actions are judged by intentions. — Prophet Muhammad (صلى الله عليه وسلم)',
    'The best among you are those who have the best manners and character. — Prophet Muhammad (صلى الله عليه وسلم)',
    'None of you truly believes until he loves for his brother what he loves for himself. — Prophet Muhammad (صلى الله عليه وسلم)',
  ];

  @override
  void initState() {
    super.initState();
    _loadHadith();
  }

  Future<void> _loadHadith() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_prefsKeyHadith);
    final ts = prefs.getInt(_prefsKeyTime);
    if (text != null && ts != null) {
      final dt = DateTime.fromMillisecondsSinceEpoch(ts);
      // If older than 24 hours, rotate
      if (DateTime.now().difference(dt).inHours >= 24) {
        await _setNewHadith(prefs: prefs);
      } else {
        setState(() {
          _hadith = text;
          _lastSet = dt;
        });
      }
    } else {
      await _setNewHadith(prefs: prefs);
    }
  }

  Future<void> _setNewHadith({SharedPreferences? prefs}) async {
    prefs ??= await SharedPreferences.getInstance();
    // Choose next hadith — here we pick randomly for simplicity.
    final sel = (_fallbackHadiths..shuffle()).first;
    final now = DateTime.now();
    await prefs.setString(_prefsKeyHadith, sel);
    await prefs.setInt(_prefsKeyTime, now.millisecondsSinceEpoch);
    setState(() {
      _hadith = sel;
      _lastSet = now;
    });
  }

  Future<void> _forceRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    await _setNewHadith(prefs: prefs);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Today Hadith', style: Theme.of(context).textTheme.titleMedium),
                IconButton(icon: const Icon(Icons.refresh), onPressed: _forceRefresh),
              ],
            ),
            const SizedBox(height: 8),
            if (_hadith == null)
              const Center(child: CircularProgressIndicator())
            else
              Text(_hadith!, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            if (_lastSet != null) Text('Changed: ${_lastSet!.toLocal()}', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class FeatureGrid extends StatelessWidget {
  const FeatureGrid({super.key});

  @override
  Widget build(BuildContext context) {
    // Icons updated per request:
    // - Surah: pray icon -> using Icons.mosque as a reasonable prayer/mosque symbol
    // - Juzz: open book icon -> using Icons.menu_book
    // - Bookmarks: bookmark icon (kept as Icons.bookmark)
    // - Tajweed: cog icon -> using Icons.settings
    final items = [
      {'icon': Icons.mosque, 'label': 'Surah Index'},
      {'icon': Icons.menu_book, 'label': 'Juzz 30'},
      {'icon': Icons.bookmark, 'label': 'Bookmarks'},
      {'icon': Icons.settings, 'label': 'Tajweed'},
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: items.map((it) {
        return GestureDetector(
          onTap: () {
            // Navigate to the Surah index screen when the Surah Index tile is tapped
            final label = (it['label'] as String);
            if (label == 'Surah Index') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QuranScreen()),
              );
              return;
            }
            if (label == 'Bookmarks') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BookmarkScreen()),
              );
              return;
            }
            if (label == 'Tajweed') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TajweedScreen()),
              );
              return;
            }
            if (label == 'Juzz 30') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const Juz30Screen()),
              );
              return;
            }
          },
          child: Container(
            width: (MediaQuery.of(context).size.width - 56) / 2,
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 6,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(it['icon'] as IconData, size: 36, color: Colors.green),
                SizedBox(height: 10),
                Text(it['label'] as String, textAlign: TextAlign.center),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class SurahTile extends StatelessWidget {
  final int index;
  final String name;

  const SurahTile({super.key, required this.index, required this.name});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8),
      elevation: 1,
      child: ListTile(
        leading: CircleAvatar(child: Text('$index')),
        title: Text(name),
        subtitle: Text('Short description or translation snippet'),
        trailing: Icon(Icons.play_arrow),
        onTap: () {},
      ),
    );
  }
}
