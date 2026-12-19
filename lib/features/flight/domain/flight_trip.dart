import '../../../core/widgets/coins/coin.dart';

/// Where the money is going, as the card the coins drop into shows it.
final class FlightPlace {
  const FlightPlace({required this.name, required this.holder, required this.detail, this.logoKey});

  /// "GTBank".
  final String name;
  final String? logoKey;

  /// "Dara Okonkwo".
  final String holder;

  /// "•••• 6789".
  final String detail;
}

/// Money on the move, out or in, from the moment the send is approved until it lands.
final class FlightTrip {
  FlightTrip({
    required this.to,
    required this.amount,
    this.dollars = 0,
    this.arriving = 0,
    this.symbol = r'$',
    this.decimals = 2,
    this.coin = const CashFace(r'$'),
    this.place,
    this.isIncoming = false,
    this.key,
  }) : id = ++_count;

  static var _count = 0;

  final int id;

  /// "Dara Okonkwo".
  final String to;

  /// "₦68,816", as the pill says it.
  final String amount;
  final double dollars;
  final double arriving;
  final String symbol;
  final int decimals;

  /// What the dollars turn into on the way across.
  final CoinFace coin;
  final FlightPlace? place;
  final bool isIncoming;

  /// The same money's id in Activity: the cash-out's id, or the row's.
  final String? key;

  FlightTrip withKey(String key) => FlightTrip._copy(this, key);

  FlightTrip._copy(FlightTrip from, this.key)
    : id = from.id,
      to = from.to,
      amount = from.amount,
      dollars = from.dollars,
      arriving = from.arriving,
      symbol = from.symbol,
      decimals = from.decimals,
      coin = from.coin,
      place = from.place,
      isIncoming = from.isIncoming;
}

enum FlightOutcome { moving, sent, returned, failed }

enum FlightStage {
  idle,

  /// Approved, coins crossing while the send is handed over.
  flying,

  /// Handed over: Home shows through and the last coin flies up to the pill.
  leaving,
  home,
}
