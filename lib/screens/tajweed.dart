import 'package:flutter/material.dart';

class TajweedScreen extends StatelessWidget {
	const TajweedScreen({super.key});

	@override
	Widget build(BuildContext context) {
		return SafeArea(
			child: Center(
				child: Column(
					mainAxisAlignment: MainAxisAlignment.center,
					children: [
						Icon(Icons.spellcheck, size: 84),
						SizedBox(height: 16),
						Text('Tajweed', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 24, fontWeight: FontWeight.bold)),
						SizedBox(height: 8),
						Padding(
							padding: EdgeInsets.symmetric(horizontal: 36),
							child: Text('Tajweed rules, highlights, and settings.'),
						),
					],
				),
			),
		);
	}
}
