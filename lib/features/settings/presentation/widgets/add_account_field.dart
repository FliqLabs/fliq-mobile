import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/settings_cubit.dart';

class AddAccountField extends StatefulWidget {
  const AddAccountField({super.key, required this.state});

  final SettingsState state;

  @override
  State<AddAccountField> createState() => _AddAccountFieldState();
}

class _AddAccountFieldState extends State<AddAccountField> {
  final _number = TextEditingController();

  @override
  void didUpdateWidget(AddAccountField old) {
    super.didUpdateWidget(old);
    if (widget.state.number.isEmpty && _number.text.isNotEmpty) _number.clear();
  }

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    final state = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        TextField(
          controller: _number,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          onChanged: cubit.numberChanged,
          decoration: const InputDecoration(hintText: '10-digit account number'),
        ),
        const SizedBox(height: 10),
        switch (state.search) {
          AccountSearch.idle => const SizedBox.shrink(),
          AccountSearch.searching => const Text(
            'Finding the bank…',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          AccountSearch.notFound => const Text(
            'No Nigerian bank knows this number. Check it and try again.',
            style: TextStyle(fontSize: 14, color: AppColors.warning),
          ),
          AccountSearch.found => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${Names.titleCase(state.found!.accountName)} · ${state.found!.bankName}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              PrimaryButton(label: 'Save account', isLoading: state.isSaving, onPressed: cubit.saveFound),
            ],
          ),
        },
      ],
    );
  }
}
