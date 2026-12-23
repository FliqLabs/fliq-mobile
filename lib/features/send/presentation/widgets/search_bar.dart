import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';

class SendSearchBar extends StatelessWidget {
  const SendSearchBar({super.key, required this.controller, required this.focusNode, required this.onChanged});

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  Future<void> _paste() async {
    final pasted = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (pasted == null || pasted.isEmpty) return;
    controller.text = pasted;
    onChanged(pasted);
  }

  void _clear() {
    controller.clear();
    onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return Glass(
      height: 46,
      padding: const EdgeInsets.only(left: 16, right: 8),
      child: Row(
        children: [
          FliqIcon('magnifyingglass', size: 18, color: context.colors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              autocorrect: false,
              cursorColor: context.colors.textPrimary,
              style: TextStyle(fontSize: 15, color: context.colors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Name, @username, account or wallet',
                hintStyle: TextStyle(fontSize: 15, color: context.colors.textTertiary),
                filled: false,
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (_, value, _) => value.text.isEmpty
                ? Pressable(
                    onTap: _paste,
                    child: Container(
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(color: context.colors.inverse, shape: const StadiumBorder()),
                      child: Text(
                        'Paste',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.onInverse),
                      ),
                    ),
                  )
                : Pressable(
                    onTap: _clear,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: FliqIcon('xmark.circle.fill', size: 18, color: context.colors.textTertiary),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
