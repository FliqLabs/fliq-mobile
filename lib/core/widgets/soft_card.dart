import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.children, this.crossAxisAlignment = CrossAxisAlignment.start});

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.colors.softFill,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: context.colors.softEdge),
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
    decoration: BoxDecoration(color: context.colors.softInset, borderRadius: BorderRadius.circular(20)),
    child: Column(children: children),
  );
}
