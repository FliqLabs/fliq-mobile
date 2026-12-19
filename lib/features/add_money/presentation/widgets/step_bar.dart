import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.reached});

  static const titles = ['Amount', 'Pay', 'Receive'];

  final int reached;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (index, title) in titles.indexed) ...[
        if (index > 0) const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                height: 3,
                decoration: ShapeDecoration(
                  color: index <= reached ? context.colors.textPrimary : context.colors.hairline,
                  shape: const StadiumBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: index == reached ? FontWeight.w500 : FontWeight.w400,
                  color: index <= reached ? context.colors.textPrimary : context.colors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
