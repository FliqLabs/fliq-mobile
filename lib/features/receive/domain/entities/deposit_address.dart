import 'package:equatable/equatable.dart';

import 'deposit_source.dart';

/// An address reserved for one transfer on one network. It lands in the balance as USDC.
final class DepositAddress extends Equatable {
  const DepositAddress({
    required this.source,
    required this.depositId,
    required this.address,
    required this.minimum,
    required this.fee,
    required this.reservedUntil,
    required this.etaSeconds,
    this.memo,
  });

  final DepositSource source;
  final String depositId;
  final String address;
  final String? memo;

  /// In the source token.
  final String minimum;

  /// In dollars.
  final String fee;
  final DateTime reservedUntil;
  final int etaSeconds;

  /// What reaches the balance for what was received, after the fee.
  String landing(String received) {
    final value = (double.tryParse(received) ?? 0) - (double.tryParse(fee) ?? 0);
    return (value < 0 ? 0 : value).toStringAsFixed(2);
  }

  @override
  List<Object?> get props => [source, depositId, address, memo, minimum, fee, reservedUntil, etaSeconds];
}
