import 'package:flutter/material.dart';
import 'home.dart';
import 'surahindex.dart';
import 'qibla.dart';
import 'settings.dart';
import '../widgets/footer_button.dart';

class MainPage extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const MainPage({super.key, required this.themeNotifier});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int currentIndex = 0;

  late final List<Widget> pages;
  @override
  void initState() {
    super.initState();
    pages = [HomeScreen(), QuranScreen(), QiblaScreen()];
  }

  void openSettings() async {
    final ThemeMode? selected = await Navigator.of(context).push<ThemeMode>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(initial: widget.themeNotifier.value),
      ),
    );

    if (selected != null) widget.themeNotifier.value = selected;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage: AssetImage('assets/images/QuranPic.webp'),
              radius: 18,
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quran Majeed',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                Text(
                  'Peace • Guidance • Light',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [Colors.indigo.shade700, Colors.black87]
                  : [Colors.indigo.shade400, Colors.indigo.shade800],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              DrawerHeader(
                margin: EdgeInsets.zero,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.indigo.shade400, Colors.indigo.shade800],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundImage: AssetImage(
                        'assets/images/QuranPic2.jpg',
                      ),
                    ),
                    SizedBox(width: 12),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quran Majeed',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Welcome',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: Icon(Icons.settings),
                title: Text('Settings'),
                onTap: () {
                  Navigator.of(context).pop();
                  openSettings();
                },
              ),
              ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('About'),
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Quran Majeed',
                    applicationVersion: '1.0.0',
                    children: [Text('An elegant Quran reading companion.')],
                  );
                },
              ),
              Spacer(),
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Made with ❤',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: SafeArea(
        bottom: true,
        child: BottomAppBar(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            // remove fixed height so SafeArea can provide necessary inset padding
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                FooterButton(
                  label: 'Home',
                  icon: Icons.home_filled,
                  selected: currentIndex == 0,
                  onTap: () => setState(() => currentIndex = 0),
                ),
                FooterButton(
                  label: 'Quran',
                  icon: Icons.menu_book,
                  selected: currentIndex == 1,
                  onTap: () => setState(() => currentIndex = 1),
                ),
                FooterButton(
                  label: 'Qibla',
                  icon: Icons.explore,
                  selected: currentIndex == 2,
                  onTap: () => setState(() => currentIndex = 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
