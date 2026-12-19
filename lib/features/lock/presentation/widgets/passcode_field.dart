import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../cubit/app_lock_cubit.dart';

/// Six dots over a hidden number-pad field. Hands back the digits once all six are in, then clears.
class PasscodeField extends StatefulWidget {
  const PasscodeField({super.key, required this.onComplete, this.autofocus = true, this.enabled = true});

  final ValueChanged<String> onComplete;
  final bool autofocus;
  final bool enabled;

  @override
  State<PasscodeField> createState() => _PasscodeFieldState();
}

class _PasscodeFieldState extends State<PasscodeField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    final typed = _controller.text;
    setState(() {});
    if (typed.length < AppLockCubit.passcodeLength) return;
    _controller.clear();
    widget.onComplete(typed);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.enabled ? _focus.requestFocus : null,
    child: SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: 0,
            child: Semantics(
              label: 'Passcode',
              child: TextField(
                key: const ValueKey('passcode-input'),
                controller: _controller,
                focusNode: _focus,
                autofocus: widget.autofocus && widget.enabled,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                showCursor: false,
                enableInteractiveSelection: false,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(AppLockCubit.passcodeLength),
                ],
              ),
            ),
          ),
          IgnorePointer(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < AppLockCubit.passcodeLength; index++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index < _controller.text.length ? context.colors.textPrimary : Colors.transparent,
                        border: Border.all(color: context.colors.textSecondary, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
