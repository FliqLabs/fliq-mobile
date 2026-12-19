import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../widgets/passcode_field.dart';

/// Six digits, typed twice. Hands back the passcode only when both match.
class NewPasscodeScreen extends StatefulWidget {
  const NewPasscodeScreen({super.key, required this.onSet});

  final ValueChanged<String> onSet;

  static Future<void> open(BuildContext context, {required ValueChanged<String> onSet}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NewPasscodeScreen(onSet: onSet)));

  @override
  State<NewPasscodeScreen> createState() => _NewPasscodeScreenState();
}

class _NewPasscodeScreenState extends State<NewPasscodeScreen> {
  String? _first;
  bool _mismatch = false;

  void _typed(String digits) {
    final first = _first;
    if (first == null) {
      return setState(() {
        _first = digits;
        _mismatch = false;
      });
    }
    if (first == digits) return widget.onSet(digits);
    setState(() {
      _first = null;
      _mismatch = true;
    });
  }

  @override
  Widget build(BuildContext context) => FliqScreen(
    title: 'Passcode',
    body: Column(
      children: [
        const SizedBox(height: 48),
        Text(
          _first == null ? 'Choose a passcode' : 'Enter it again',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          _mismatch ? "Those didn't match. Start again." : 'Six digits to open fliq.',
          style: TextStyle(fontSize: 15, color: _mismatch ? context.colors.warning : context.colors.textSecondary),
        ),
        const SizedBox(height: 40),
        PasscodeField(onComplete: _typed),
      ],
    ),
  );
}
