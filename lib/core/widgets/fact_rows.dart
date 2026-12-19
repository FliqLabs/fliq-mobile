import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'fliq_icon.dart';
import 'grouped.dart';

/// A "How it works" card: one icon and one sentence per row, as on the iPhone.
class FactGroup extends StatelessWidget {
  const FactGroup({super.key, required this.facts});

  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) => GroupCard(
    children: [
      for (final (icon, text) in facts)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FliqIcon(icon, size: 20, color: context.colors.textSecondary),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.35))),
            ],
          ),
        ),
    ],
  );
}

/// The big icon, title and sentence at the top of a status screen.
class StatusHeader extends StatelessWidget {
  const StatusHeader({super.key, required this.icon, required this.color, required this.title, required this.detail});

  final String icon;
  final Color color;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 32),
    child: Column(
      children: [
        FliqIcon(icon, size: 44, color: color),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            detail,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.4, color: context.colors.textSecondary),
          ),
        ),
      ],
    ),
  );
}

/// A short warning under a card, such as a failed change.
class WarningText extends StatelessWidget {
  const WarningText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 13, color: context.colors.warning),
    ),
  );
}
