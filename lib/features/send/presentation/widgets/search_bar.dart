import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';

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
    return Container(
      height: 46,
      padding: const EdgeInsets.only(left: 16, right: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              autocorrect: false,
              style: const TextStyle(fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'Name, @username or account number',
                filled: false,
                isCollapsed: true,
                border: InputBorder.none,
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (_, value, _) => value.text.isEmpty
                ? TextButton(
                    onPressed: _paste,
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Paste', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  )
                : IconButton(
                    onPressed: _clear,
                    icon: const Icon(Icons.cancel_rounded, size: 18, color: AppColors.textTertiary),
                  ),
          ),
        ],
      ),
    );
  }
}
