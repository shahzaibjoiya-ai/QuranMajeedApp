import 'package:flutter/material.dart';
import 'package:quranmajeed/screens/main_page.dart';
void main() {
  runApp(const MyApp());
}
class MyApp extends StatefulWidget {
	const MyApp({super.key}) ;

	@override
	State<MyApp> createState() => _MyAppState();
}


class _MyAppState extends State<MyApp> {
// App-wide theme notifier
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);


@override
void dispose() {
themeNotifier.dispose();
super.dispose();
}


@override
Widget build(BuildContext context) {
return ValueListenableBuilder<ThemeMode>(
valueListenable: themeNotifier,
builder: (context, themeMode, _) {
return MaterialApp(
debugShowCheckedModeBanner: false,
title: 'Quran Majeed',
theme: ThemeData(
brightness: Brightness.light,
primarySwatch: Colors.indigo,
scaffoldBackgroundColor: Colors.grey[50],
appBarTheme: AppBarTheme(
elevation: 0,
backgroundColor: Colors.transparent,
foregroundColor: Colors.white,
),
),
darkTheme: ThemeData(
brightness: Brightness.dark,
primarySwatch: Colors.indigo,
scaffoldBackgroundColor: Colors.grey[900],
appBarTheme: AppBarTheme(
elevation: 0,
backgroundColor: Colors.transparent,
foregroundColor: Colors.white,
),
),
themeMode: themeMode,
home: MainPage(themeNotifier: themeNotifier),
);
},
);
}
}