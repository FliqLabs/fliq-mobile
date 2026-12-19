import 'package:flutter/material.dart';

import '../../../../core/widgets/nigeria_flag.dart';
import '../../domain/entities/payout_country.dart';

/// Nigeria's flag is drawn, as elsewhere in the app. The others use the system's flag.
class CountryFlag extends StatelessWidget {
  const CountryFlag({super.key, required this.country, this.size = 22});

  final PayoutCountry country;
  final double size;

  @override
  Widget build(BuildContext context) => country == PayoutCountry.ng
      ? NigeriaFlag(size: size)
      : SizedBox.square(
          dimension: size,
          child: Center(
            child: Text(country.flag, style: TextStyle(fontSize: size * 0.8)),
          ),
        );
}
