import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AmountKeypad extends StatelessWidget {
  const AmountKeypad({super.key, required this.onKey, required this.onDelete, this.onClear, this.allowsDecimal = true});

  final ValueChanged<String> onKey;
  final VoidCallback onDelete;
  final VoidCallback? onClear;
  final bool allowsDecimal;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['.', '0', '<'],
  ];

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final row in _rows)
        Row(
          children: [
            for (final key in row)
              Expanded(
                child: switch (key) {
                  '<' => _Key(
                    onTap: onDelete,
                    onLongPress: onClear,
                    child: const Icon(Icons.backspace_outlined, size: 26, color: AppColors.textPrimary),
                  ),
                  '.' when !allowsDecimal => const SizedBox(height: 62),
                  _ => _Key(
                    onTap: () => onKey(key),
                    child: Text(
                      key,
                      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300, color: AppColors.textPrimary),
                    ),
                  ),
                },
              ),
          ],
        ),
    ],
  );
}

class _Key extends StatefulWidget {
  const _Key({required this.onTap, required this.child, this.onLongPress});

  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  var _down = false;

  void _set(bool down) => setState(() => _down = down);

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onTap,
    onLongPress: widget.onLongPress,
    onTapDown: (_) => _set(true),
    onTapUp: (_) => _set(false),
    onTapCancel: () => _set(false),
    child: SizedBox(
      height: 62,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedOpacity(
            opacity: _down ? 1 : 0,
            duration: const Duration(milliseconds: 100),
            child: Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: AppColors.pressHalo, shape: BoxShape.circle),
            ),
          ),
          AnimatedScale(scale: _down ? 0.94 : 1, duration: const Duration(milliseconds: 100), child: widget.child),
        ],
      ),
    ),
  );
}
