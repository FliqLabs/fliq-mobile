import 'package:flutter/material.dart';

abstract final class SoftCardColors {
  static const fill = Color(0x06FFFFFF);
  static const edge = Color(0x14FFFFFF);
  static const inset = Color(0x0DFFFFFF);
}

class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.children, this.crossAxisAlignment = CrossAxisAlignment.start});

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: SoftCardColors.fill,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: SoftCardColors.edge),
    ),
    child: Column(crossAxisAlignment: crossAxisAlignment, children: children),
  );
}

class InsetGroup extends StatelessWidget {
  const InsetGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(color: SoftCardColors.inset, borderRadius: BorderRadius.circular(20)),
    child: Column(children: children),
  );
}
