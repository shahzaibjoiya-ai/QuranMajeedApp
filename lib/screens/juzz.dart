import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Juz30Screen extends StatefulWidget {
	const Juz30Screen({super.key});

	@override
	State<Juz30Screen> createState() => _Juz30ScreenState();
}

class _Juz30ScreenState extends State<Juz30Screen> {
	bool _loading = true;
	String? _error;
	List<dynamic> _ayahs = [];
		// meta is unused for now

	@override
	void initState() {
		super.initState();
		_fetchJuz();
	}

	Future<void> _fetchJuz() async {
		setState(() {
			_loading = true;
			_error = null;
		});

		try {
			final uri = Uri.parse('http://api.alquran.cloud/v1/juz/30');
			final resp = await http.get(uri).timeout(const Duration(seconds: 12));
			if (resp.statusCode != 200) {
				setState(() {
					_error = 'Failed to load juz: ${resp.statusCode}';
					_loading = false;
				});
				return;
			}

			final Map<String, dynamic> body = json.decode(resp.body) as Map<String, dynamic>;
			final dynamic data = body['data'];

			List<dynamic> ayahs = [];
					if (data is Map<String, dynamic> && data.containsKey('ayahs')) {
						ayahs = data['ayahs'] as List<dynamic>;
					} else if (data is List<dynamic>) {
				ayahs = data;
			}

			setState(() {
				_ayahs = ayahs;
				_loading = false;
			});
		} catch (e) {
			setState(() {
				_error = 'Error fetching juz: $e';
				_loading = false;
			});
		}
	}

	@override
	Widget build(BuildContext context) {
		return SafeArea(
			child: Scaffold(
				appBar: AppBar(
					title: const Text('Juz 30'),
					actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchJuz)],
				),
				body: _buildBody(),
			),
		);
	}

	Widget _buildBody() {
		if (_loading) return const Center(child: CircularProgressIndicator());
		if (_error != null) return Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!)));

		if (_ayahs.isEmpty) return const Center(child: Text('No ayahs found'));

		return ListView.separated(
			padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
			itemCount: _ayahs.length,
			separatorBuilder: (_, __) => const Divider(height: 1),
			itemBuilder: (context, index) {
				final item = _ayahs[index] as Map<String, dynamic>;
				final text = item['text'] ?? '';
			// final number = item['number'] ?? '';
				final numberInSurah = item['numberInSurah'] ?? '';
				final surah = item['surah'] as Map<String, dynamic>?;
				final surahName = surah != null ? (surah['englishName'] ?? surah['name'] ?? '') : '';

				return Padding(
					padding: const EdgeInsets.symmetric(vertical: 10),
					child: Column(
						crossAxisAlignment: CrossAxisAlignment.stretch,
						children: [
							Align(
								alignment: Alignment.centerRight,
								child: Text(text.toString(), textAlign: TextAlign.right, style: const TextStyle(fontSize: 20)),
							),
							const SizedBox(height: 6),
							Row(
								mainAxisAlignment: MainAxisAlignment.spaceBetween,
								children: [
									Text('Surah: $surahName', style: Theme.of(context).textTheme.bodySmall),
									Text('Ayah $numberInSurah', style: Theme.of(context).textTheme.bodySmall),
								],
							),
						],
					),
				);
			},
		);
	}
}
