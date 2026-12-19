import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/kyc.dart';

class IdentityForm extends StatefulWidget {
  const IdentityForm({
    super.key,
    required this.onSubmit,
    required this.isLoading,
    this.error,
    this.reason = defaultReason,
  });

  static const defaultReason = 'Needed once to pay in naira. Use the name on your bank account.';

  final ValueChanged<Kyc> onSubmit;
  final bool isLoading;
  final String? error;
  final String reason;

  @override
  State<IdentityForm> createState() => _IdentityFormState();
}

class _IdentityFormState extends State<IdentityForm> {
  static final _day = DateFormat('d MMM yyyy');

  final _name = TextEditingController();
  final _number = TextEditingController();
  DateTime? _birthDate;
  IdDocument _document = IdDocument.bvn;

  Kyc? get _kyc {
    final birthDate = _birthDate;
    if (birthDate == null) return null;
    final kyc = Kyc(fullName: _name.text, birthDate: birthDate, document: _document, number: _number.text.trim());
    return kyc.isComplete ? kyc : null;
  }

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year - 18, now.month, now.day),
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final kyc = _kyc;
    return ListView(
      children: [
        const SizedBox(height: 8),
        const Text('Confirm who you are', style: TextStyle(fontSize: 28, letterSpacing: -0.6)),
        const SizedBox(height: 6),
        Text(widget.reason, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        const SizedBox(height: 24),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'Full name'),
        ),
        const SizedBox(height: 12),
        Pressable(
          scale: 0.98,
          onTap: _pickBirthDate,
          child: InputDecorator(
            decoration: const InputDecoration(hintText: 'Date of birth'),
            isEmpty: _birthDate == null,
            child: Text(_birthDate == null ? '' : _day.format(_birthDate!)),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            for (final (index, document) in IdDocument.values.indexed) ...[
              if (index > 0) const SizedBox(width: 8),
              Expanded(
                child: Pressable(
                  onTap: () => setState(() => _document = document),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 44,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: _document == document ? context.colors.inverse : context.colors.fieldFill,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      document == IdDocument.bvn ? 'BVN' : 'NIN',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _document == document ? context.colors.onInverse : context.colors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _number,
          keyboardType: TextInputType.number,
          maxLength: 11,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: _document == IdDocument.bvn ? '11-digit BVN' : '11-digit NIN',
            counterText: '',
          ),
        ),
        if (widget.error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(error, style: TextStyle(fontSize: 14, color: context.colors.warning)),
          ),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Continue',
          isLoading: widget.isLoading,
          onPressed: kyc == null ? null : () => widget.onSubmit(kyc),
        ),
      ],
    );
  }
}
