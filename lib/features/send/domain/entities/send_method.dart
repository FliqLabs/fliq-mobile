import '../../../cash_out/domain/entities/payout_country.dart';

/// How a recipient in one country can be paid, as the iPhone's SendMethod.
enum SendMethod {
  bank,
  mobileMoney;

  /// Ways to pay an account in a country. A fliq name isn't one: it lives under Username on Send.
  static List<SendMethod> methodsFor(PayoutCountry country) => switch (country) {
    PayoutCountry.ng => const [bank],
    PayoutCountry.ke || PayoutCountry.tz => const [bank, mobileMoney],
    PayoutCountry.ug || PayoutCountry.rw => const [mobileMoney],
  };
}
