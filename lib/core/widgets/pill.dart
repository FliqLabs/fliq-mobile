import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A small green label, such as "Active".
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.confirmed, this.fill = const Color(0xFF0F2E19)});

  final String text;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    alignment: Alignment.center,
    decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: color),
    ),
  );
}
