import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class Ground extends StatelessWidget {
  const Ground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(gradient: context.colors.ground),
    child: child,
  );
}
