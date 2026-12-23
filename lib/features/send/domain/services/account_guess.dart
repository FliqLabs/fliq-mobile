import '../../../cash_out/domain/entities/payout_country.dart';
import '../entities/institution.dart';
import '../entities/send_method.dart';

/// Which bank or mobile money network an account number most likely belongs to, best guess first, so the person
/// types the number and the bank finds itself (as OPay and Moniepoint do). A guess is only ever a guess: nothing is
/// paid until the bank itself confirms the name on the account. The iPhone's AccountGuess.
abstract final class AccountGuess {
  /// How many of the best guesses are checked with the banks at once.
  static const tries = 3;

  static List<Institution> rank(
    String number,
    List<Institution> institutions, {
    required PayoutCountry country,
    required SendMethod method,
  }) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    final pool = institutions
        .where(
          (institution) => method == SendMethod.mobileMoney ? institution.isMobileMoney : !institution.isMobileMoney,
        )
        .toList();
    final ranked = <Institution>[];
    void add(Iterable<Institution> list) {
      for (final institution in list) {
        if (!ranked.contains(institution)) ranked.add(institution);
      }
    }

    if (country == PayoutCountry.ng) {
      final phone = looksLikeNigerianPhone(digits);
      if (phone) add(_named(const ['opay', 'palmpay', 'moniepoint', 'kuda'], pool));
      add(pool.where((bank) => passesNuban(digits, bank)));
      add(_named(phone ? const [] : const ['gtbank', 'access', 'zenith', 'first bank', 'uba'], pool));
      add(
        _named(const [
          'opay',
          'moniepoint',
          'palmpay',
          'kuda',
          'gtbank',
          'access',
          'zenith',
          'first bank',
          'uba',
        ], pool),
      );
    } else if (method == SendMethod.mobileMoney) {
      add(_named(networks(digits, country), pool));
    }
    add(pool);
    return ranked;
  }

  /// True when a guess is worth checking straight away rather than waiting for the person to pick.
  static bool isConfident(String number, {required PayoutCountry country, required SendMethod method}) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    if (country == PayoutCountry.ng) return true;
    return method == SendMethod.mobileMoney && networks(digits, country).isNotEmpty;
  }

  /// OPay, PalmPay and Moniepoint hand out the owner's phone number, without its 0, as the account number.
  static bool looksLikeNigerianPhone(String digits) =>
      digits.length == 10 && '789'.contains(digits[0]) && '01'.contains(digits[1]);

  /// The CBN NUBAN check digit: the institution code and the first nine digits, weighted 3, 7, 3 in turn, must give
  /// the tenth digit.
  static bool passesNuban(String digits, Institution bank) {
    if (digits.length != 10) return false;
    final code = _nubanCode(bank);
    if (code == null) return false;
    final all = '$code${digits.substring(0, 9)}'.split('').map(int.tryParse).toList();
    if (all.length != 15 || all.contains(null)) return false;
    const weights = [3, 7, 3, 3, 7, 3, 3, 7, 3, 3, 7, 3, 3, 7, 3];
    var sum = 0;
    for (var i = 0; i < 15; i++) {
      sum += all[i]! * weights[i];
    }
    return (10 - sum % 10) % 10 == int.parse(digits[9]);
  }

  /// fliq's institution codes are NIP codes; NUBAN wants the CBN bank code for commercial banks.
  static String? _nubanCode(Institution bank) {
    final cbn = _cbnCodes[bank.code];
    if (cbn != null) return '000$cbn';
    if (bank.code.length != 6 || bank.code.startsWith('000')) return null;
    return bank.code;
  }

  static const _cbnCodes = {
    '058': '058', '000013': '058', '044': '044', '000014': '044', '000015': '057', '000016': '011', //
    '000004': '033', '000003': '214', '000007': '070', '000001': '232', '000017': '035', '000018': '032',
    '000012': '221', '000010': '050', '000008': '076', '000002': '082', '000023': '101', '000020': '030',
    '000011': '215', '000006': '301', '000021': '068', '000009': '023', '000027': '103', '000025': '102',
    '000022': '100', '000026': '302', '000031': '105', '000036': '107',
  };

  /// The network a phone number is on, from the digits after the leading 0 (or the country code).
  static List<String> networks(String digits, PayoutCountry country) {
    final local = _localPart(digits, country);
    final two = local.length >= 2 ? local.substring(0, 2) : local;
    final three = local.length >= 3 ? local.substring(0, 3) : local;
    switch (country) {
      case PayoutCountry.ke:
        final airtel =
            (const ['73', '75', '78', '10'].contains(two) && !const ['757', '758', '759'].contains(three)) ||
            three == '762';
        if (airtel) return const ['airtel'];
        if (const ['70', '71', '72', '74', '79', '11'].contains(two) ||
            const ['757', '758', '759', '768', '769'].contains(three)) {
          return const ['safaricom', 'm-pesa', 'mpesa'];
        }
      case PayoutCountry.ug:
        if (const ['77', '78', '76', '39'].contains(two)) return const ['mtn', 'momo'];
        if (const ['70', '75', '74'].contains(two)) return const ['airtel'];
      case PayoutCountry.tz:
        if (const ['74', '75', '76'].contains(two)) return const ['vodacom', 'm-pesa', 'mpesa'];
        if (const ['71', '65', '67'].contains(two)) return const ['tigo', 'mixx'];
        if (const ['68', '69', '78'].contains(two)) return const ['airtel'];
        if (two == '62') return const ['halotel'];
      case PayoutCountry.rw:
        if (const ['78', '79'].contains(two)) return const ['mtn', 'momo'];
        if (const ['72', '73'].contains(two)) return const ['airtel'];
      case PayoutCountry.ng:
        break;
    }
    return const [];
  }

  static String _localPart(String digits, PayoutCountry country) {
    const dialing = {
      PayoutCountry.ke: '254',
      PayoutCountry.ug: '256',
      PayoutCountry.tz: '255',
      PayoutCountry.rw: '250',
      PayoutCountry.ng: '234',
    };
    final code = dialing[country];
    if (code != null && digits.startsWith(code)) return digits.substring(code.length);
    return digits.startsWith('0') ? digits.substring(1) : digits;
  }

  static List<Institution> _named(List<String> keys, List<Institution> pool) => [
    for (final key in keys)
      ...pool.where(
        (institution) => institution.name.toLowerCase().contains(key) || institution.code.toLowerCase().contains(key),
      ),
  ];
}
