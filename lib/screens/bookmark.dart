import 'package:flutter/material.dart';

class BookmarkScreen extends StatelessWidget {
	const BookmarkScreen({super.key});

	@override
	Widget build(BuildContext context) {
		return SafeArea(
			child: Center(
				child: Column(
					mainAxisAlignment: MainAxisAlignment.center,
					children: [
						Icon(Icons.bookmark, size: 84),
						SizedBox(height: 16),
						Text('Bookmarks', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 24, fontWeight: FontWeight.bold)),
						SizedBox(height: 8),
						Padding(
							padding: EdgeInsets.symmetric(horizontal: 36),
							child: Text('Your saved bookmarks will appear here.'),
						),
					],
				),
			),
		);
	}
}
