import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/entities/payout_country.dart';
import 'country_flag.dart';

/// A chip per country fliq cashes out to, scrolling sideways so every name shows in full, as the iPhone's CountryChips.
class CountryChips extends StatelessWidget {
  const CountryChips({super.key, required this.selected, required this.onSelect});

  final PayoutCountry selected;
  final ValueChanged<PayoutCountry> onSelect;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 42,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: PayoutCountry.values.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        final country = PayoutCountry.values[index];
        final isSelected = country == selected;
        return Pressable(
          scale: 0.95,
          onTap: () => onSelect(country),
          child: Container(
            padding: const EdgeInsets.only(left: 8, right: 16),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: isSelected ? context.colors.inverse : context.colors.glassFill,
              shape: StadiumBorder(side: BorderSide(color: context.colors.glassStroke)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CountryFlag(country: country, size: 24),
                const SizedBox(width: 8),
                Text(
                  country.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? context.colors.onInverse : context.colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
