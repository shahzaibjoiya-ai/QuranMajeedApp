import 'package:flutter/material.dart';

enum ThemeChoice { system, light, dark }

class SettingsScreen extends StatefulWidget {
  final ThemeMode initial;

  const SettingsScreen({super.key, required this.initial});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  ThemeChoice _choice = ThemeChoice.system;
  @override
  void initState() {
    super.initState();
    if (widget.initial == ThemeMode.system) {
      _choice = ThemeChoice.system;
    } else if (widget.initial == ThemeMode.light) {
      _choice = ThemeChoice.light;
    } else {
      _choice = ThemeChoice.dark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Settings'),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Text(
            'Appearance',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                RadioListTile<ThemeChoice>(
                  value: ThemeChoice.system,
                  groupValue: _choice,
                  title: Text('System Default'),
                  subtitle: Text('Follow device theme'),
                  onChanged: (v) =>
                      setState(() => _choice = v ?? ThemeChoice.system),
                ),
                RadioListTile<ThemeChoice>(
                  value: ThemeChoice.light,
                  groupValue: _choice,
                  title: Text('Light'),
                  onChanged: (v) =>
                      setState(() => _choice = v ?? ThemeChoice.light),
                ),
                RadioListTile<ThemeChoice>(
                  value: ThemeChoice.dark,
                  groupValue: _choice,
                  title: Text('Dark'),
                  onChanged: (v) =>
                      setState(() => _choice = v ?? ThemeChoice.dark),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              ThemeMode result;
              if (_choice == ThemeChoice.system) {
                result = ThemeMode.system;
              } else if (_choice == ThemeChoice.light) {
                result = ThemeMode.light;
              } else{
                result = ThemeMode.dark;
            }
              Navigator.of(context).pop(result);
            },
            child: Text('Apply'),
          ),
        ],
      ),
    );
  }
}
