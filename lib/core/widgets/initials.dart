import 'package:flutter/material.dart';

class Initials extends StatelessWidget {
  const Initials({
    super.key,
    required this.name,
    required this.size,
    required this.background,
    required this.foreground,
  });

  final String name;
  final double size;
  final Color background;
  final Color foreground;

  String get _letters => name
      .replaceFirst('@', '')
      .split(' ')
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0])
      .join()
      .toUpperCase();

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    child: Text(
      _letters,
      style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w700, color: foreground),
    ),
  );
}
