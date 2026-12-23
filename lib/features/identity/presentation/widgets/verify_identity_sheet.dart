import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/kyc.dart';
import 'identity_fields.dart';

/// Level 1 in two short steps, as the iPhone's VerifyIdentitySheet: who you are, then a look over it before it is
/// saved. Ends on the levels. Pops with the verified name once saved.
class VerifyIdentitySheet extends StatefulWidget {
  const VerifyIdentitySheet({super.key, required this.save, required this.onSaved});

  final Future<Result<void>> Function(Kyc identity) save;
  final ValueChanged<String> onSaved;

  static Future<void> show(
    BuildContext context, {
    required Future<Result<void>> Function(Kyc) save,
    required ValueChanged<String> onSaved,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colors.sheet,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (_) => VerifyIdentitySheet(save: save, onSaved: onSaved),
  );

  @override
  State<VerifyIdentitySheet> createState() => _VerifyIdentitySheetState();
}

enum _Stage { about, check, done }

class _VerifyIdentitySheetState extends State<VerifyIdentitySheet> {
  static final _longDay = DateFormat.yMMMMd('en_US');

  var _identity = Kyc.blank();
  var _stage = _Stage.about;
  String? _problem;
  var _saving = false;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _problem = null;
    });
    final result = await widget.save(_identity);
    if (!mounted) return;
    setState(() {
      _saving = false;
      switch (result) {
        case Ok():
          widget.onSaved(_identity.fullName);
          _stage = _Stage.done;
        case Err(:final failure):
          _problem = failure is ServerFailure ? failure.message : "We couldn't save that just now. Try again.";
      }
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: Column(
          key: ValueKey(_stage),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_stage != _Stage.done) ...[_progress(context), const SizedBox(height: 18)],
            switch (_stage) {
              _Stage.about => _about(context),
              _Stage.check => _check(context),
              _Stage.done => _done(context),
            },
          ],
        ),
      ),
    ),
  );

  Widget _progress(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          for (final step in [0, 1]) ...[
            if (step > 0) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: step <= _stage.index ? context.colors.textPrimary : context.colors.wash(0.12),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 8),
      Text('Step ${_stage.index + 1} of 2', style: TextStyle(fontSize: 12, color: context.colors.textTertiary)),
    ],
  );

  Widget _heading(BuildContext context, String title, String detail) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(detail, style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
    ],
  );

  Widget _about(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(context, 'About you', 'A one-time check. Use the details your bank has for you.'),
      const SizedBox(height: 14),
      IdentityFields(identity: _identity, onChanged: (identity) => setState(() => _identity = identity)),
      const SizedBox(height: 20),
      PrimaryButton(
        label: 'Continue',
        onPressed: _identity.isComplete ? () => setState(() => _stage = _Stage.check) : null,
      ),
    ],
  );

  Widget _check(BuildContext context) {
    final c = context.colors;
    final digits = _identity.number;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          context,
          'Check your details',
          'Your name must match your bank account exactly, middle name included, or naira top-ups are refused.',
        ),
        const SizedBox(height: 14),
        Glass(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              _row(context, 'Name', _identity.fullName),
              Container(height: 1, color: c.wash(0.06)),
              _row(context, 'Date of birth', _longDay.format(_identity.birthDate)),
              Container(height: 1, color: c.wash(0.06)),
              _row(
                context,
                _identity.document == IdDocument.bvn ? 'BVN' : 'NIN',
                '••••••• ${digits.substring(digits.length - 4)}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: FliqIcon('lock', size: 14, color: c.textTertiary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Kept encrypted. Shared only with Paycrest, our naira partner, when you add naira.',
                style: TextStyle(fontSize: 13, color: c.textTertiary),
              ),
            ),
          ],
        ),
        if (_problem case final problem?) ...[
          const SizedBox(height: 14),
          Text(problem, style: TextStyle(fontSize: 14, color: c.warning)),
        ],
        const SizedBox(height: 20),
        PrimaryButton(label: _saving ? 'Verifying' : 'Verify', isLoading: _saving, onPressed: _save),
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Edit',
          filled: false,
          onPressed: _saving ? null : () => setState(() => _stage = _Stage.about),
        ),
      ],
    );
  }

  Widget _done(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(child: FliqIcon('checkmark.circle.fill', size: 56, color: c.confirmed)),
        const SizedBox(height: 18),
        const Text(
          "You're verified",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 18),
        _level(context, 'Level 1', 'Add naira and cash out', 'Unlocked', 'checkmark.circle.fill', c.confirmed),
        const SizedBox(height: 10),
        _level(context, 'Level 2', 'Card and sending abroad', 'Coming soon', 'lock', c.textTertiary),
        const SizedBox(height: 22),
        PrimaryButton(label: 'Done', onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) => SizedBox(
    height: 50,
    child: Row(
      children: [
        Text(label, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: context.colors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _level(BuildContext context, String name, String detail, String state, String icon, Color tint) => Glass(
    radius: 18,
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        FliqIcon(icon, size: 20, color: tint),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: TextStyle(fontSize: 13, color: context.colors.textTertiary)),
              const SizedBox(height: 2),
              Text(
                detail,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
              ),
            ],
          ),
        ),
        Text(
          state,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: tint),
        ),
      ],
    ),
  );
}
