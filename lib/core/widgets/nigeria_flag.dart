import 'package:flutter/material.dart';

class NigeriaFlag extends StatelessWidget {
  const NigeriaFlag({super.key, this.size = 36});

  static const green = Color(0xFF008751);

  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: SizedBox.square(
      dimension: size,
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ColoredBox(color: green)),
          Expanded(child: ColoredBox(color: Colors.white)),
          Expanded(child: ColoredBox(color: green)),
        ],
      ),
    ),
  );
}
