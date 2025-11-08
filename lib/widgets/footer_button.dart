import 'package:flutter/material.dart';


class FooterButton extends StatelessWidget {
final String label;
final IconData icon;
final bool selected;
final VoidCallback onTap;


const FooterButton({Key? key, required this.label, required this.icon, required this.selected, required this.onTap}) : super(key: key);


@override
Widget build(BuildContext context) {
final color = selected ? Theme.of(context).colorScheme.primary : Theme.of(context).iconTheme.color;
return InkWell(
onTap: onTap,
borderRadius: BorderRadius.circular(12),
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Icon(icon, size: 26, color: color),
SizedBox(height: 6),
Text(label, style: TextStyle(fontSize: 12, color: color)),
],
),
);
}
}