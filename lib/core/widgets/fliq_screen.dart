import 'package:flutter/material.dart';

import 'ground.dart';

class FliqScreen extends StatelessWidget {
  const FliqScreen({super.key, required this.body, this.title, this.bottom, this.actions, this.showsBack = true});

  final String? title;
  final Widget body;
  final Widget? bottom;
  final List<Widget>? actions;
  final bool showsBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: AppBar(
      title: title == null ? null : Text(title!),
      automaticallyImplyLeading: showsBack,
      actions: actions,
    ),
    body: Ground(
      child: SafeArea(
        child: Column(
          children: [
            Expanded(child: body),
            if (bottom != null) Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: bottom),
          ],
        ),
      ),
    ),
  );
}
