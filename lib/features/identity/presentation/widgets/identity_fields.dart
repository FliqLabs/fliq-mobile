import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/entities/kyc.dart';

/// Name, date of birth and BVN or NIN, as the naira partner asks for them. The iPhone's IdentityFields, shared by the
/// top-up and the Verify sheet.
class IdentityFields extends StatefulWidget {
  const IdentityFields({super.key, required this.identity, required this.onChanged});

  final Kyc identity;
  final ValueChanged<Kyc> onChanged;

  static final _day = DateFormat.yMMMd('en_US');

  static String hint(IdDocument document) => switch (document) {
    IdDocument.bvn => '11 digits, the same number every Nigerian bank has for you.',
    IdDocument.nin => '11 digits. On your NIN slip, or dial *346# (NIMC charges ₦20).',
  };

  @override
  State<IdentityFields> createState() => _IdentityFieldsState();
}

class _IdentityFieldsState extends State<IdentityFields> {
  late final _first = TextEditingController(text: widget.identity.firstName);
  late final _last = TextEditingController(text: widget.identity.lastName);
  late final _number = TextEditingController(text: widget.identity.number);

  Kyc get _identity => widget.identity;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final adult = DateTime(now.year - 18, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _identity.birthDate.isAfter(adult) ? adult : _identity.birthDate,
      firstDate: DateTime(1900),
      lastDate: adult,
    );
    if (picked != null) widget.onChanged(_identity.copyWith(birthDate: picked));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final document = _identity.document;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _Field(
                label: 'First name',
                child: _Input(
                  controller: _first,
                  hint: 'First name',
                  capitalization: TextCapitalization.words,
                  hints: const [AutofillHints.givenName],
                  onChanged: (value) => widget.onChanged(_identity.copyWith(firstName: value)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Field(
                label: 'Last name',
                child: _Input(
                  controller: _last,
                  hint: 'Last name',
                  capitalization: TextCapitalization.words,
                  hints: const [AutofillHints.familyName],
                  onChanged: (value) => widget.onChanged(_identity.copyWith(lastName: value)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _Field(
          label: 'Date of birth',
          child: Pressable(
            scale: 0.98,
            onTap: _pickBirthDate,
            child: SizedBox(
              height: 50,
              width: double.infinity,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  IdentityFields._day.format(_identity.birthDate),
                  style: TextStyle(fontSize: 16, color: c.textPrimary),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _Segments(
          selected: document,
          onPick: (picked) => widget.onChanged(_identity.copyWith(document: picked)),
        ),
        const SizedBox(height: 14),
        _Field(
          label: document == IdDocument.bvn ? 'BVN' : 'NIN',
          child: _Input(
            key: const ValueKey('identity.number'),
            controller: _number,
            hint: '11 digits',
            keyboard: TextInputType.number,
            formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11)],
            tabular: true,
            onChanged: (value) => widget.onChanged(_identity.copyWith(number: value)),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(IdentityFields.hint(document), style: TextStyle(fontSize: 12, color: c.textTertiary)),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: context.colors.textSecondary),
        ),
      ),
      const SizedBox(height: 6),
      Glass(radius: 14, height: 50, padding: const EdgeInsets.symmetric(horizontal: 14), child: child),
    ],
  );
}

class _Input extends StatelessWidget {
  const _Input({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.capitalization = TextCapitalization.none,
    this.keyboard,
    this.formatters,
    this.hints,
    this.tabular = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final TextCapitalization capitalization;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? formatters;
  final List<String>? hints;
  final bool tabular;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    textCapitalization: capitalization,
    keyboardType: keyboard,
    inputFormatters: formatters,
    autofillHints: hints,
    style: TextStyle(
      fontSize: 16,
      color: context.colors.textPrimary,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    ),
    decoration: InputDecoration(
      isCollapsed: true,
      contentPadding: EdgeInsets.zero,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      hintText: hint,
      hintStyle: TextStyle(fontSize: 16, color: context.colors.textTertiary),
    ),
  );
}

/// BVN or NIN, as the iPhone's segmented picker.
class _Segments extends StatelessWidget {
  const _Segments({required this.selected, required this.onPick});

  final IdDocument selected;
  final ValueChanged<IdDocument> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 34,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: c.wash(0.08), borderRadius: BorderRadius.circular(9)),
      child: Row(
        children: [
          for (final document in IdDocument.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: document == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPick(document),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: document == selected ? c.surfaceRaised : null,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      document == IdDocument.bvn ? 'BVN' : 'NIN',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: document == selected ? FontWeight.w600 : FontWeight.w500,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
