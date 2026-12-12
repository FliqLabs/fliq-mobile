import 'package:equatable/equatable.dart';

import '../../../../core/passkey/approval.dart';

final class DollarSendDraft extends Equatable {
  const DollarSendDraft({
    required this.sendId,
    required this.toName,
    required this.usd,
    required this.feeUsd,
    required this.receiveAmount,
    required this.receiveCurrency,
    required this.approval,
  });

  final String sendId;
  final String toName;
  final String usd;
  final String feeUsd;
  final String receiveAmount;
  final String receiveCurrency;
  final Approval approval;

  @override
  List<Object?> get props => [sendId, toName, usd, feeUsd, receiveAmount, receiveCurrency, approval];
}

enum DollarSendState { sending, done, failed }
