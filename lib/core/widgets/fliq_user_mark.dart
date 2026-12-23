import 'package:flutter/material.dart';

/// fliq's own mark, round, for fliq users and payments between them. The iPhone's FliqUserMark.
class FliqUserMark extends StatelessWidget {
  const FliqUserMark({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Image.asset('assets/images/fliq_mark.png', width: size, height: size, fit: BoxFit.cover),
  );
}
