import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import 'activity_line.dart';

enum ReceiptTone { good, moving, bad }

/// How anyone can check the payment without trusting fliq.
sealed class ReceiptProof extends Equatable {
  const ReceiptProof();
}

/// A public explorer page for the transaction, shown as a QR code.
final class ExplorerProof extends ReceiptProof {
  const ExplorerProof(this.url, {required this.network});

  final Uri url;
  final String network;

  @override
  List<Object?> get props => [url, network];
}

/// The bank's own reference for a cash-out, such as a NIP session ID.
final class BankProof extends ReceiptProof {
  const BankProof(this.reference, {this.label = 'NIP session ID'});

  final String reference;

  /// "NIP session ID" for a Nigerian bank, "Bank reference" anywhere else.
  final String label;

  @override
  List<Object?> get props => [reference, label];
}

final class ReceiptItem extends Equatable {
  const ReceiptItem(this.label, this.value, {this.mono = false});

  final String label;
  final String value;
  final bool mono;

  @override
  List<Object?> get props => [label, value, mono];
}

/// What a shared receipt shows: one page, the way a bank's proof of payment reads.
final class ReceiptDocument extends Equatable {
  const ReceiptDocument({
    required this.kind,
    required this.status,
    required this.tone,
    required this.amountLabel,
    required this.amount,
    required this.caption,
    required this.date,
    required this.partyHeading,
    required this.party,
    required this.details,
    required this.reference,
    this.proof,
    this.bankLogoKey,
  });

  /// A row from Activity, as the iPhone builds it.
  factory ReceiptDocument.of(ActivityLine line) {
    final facts = line.facts;
    String? value(String label) => facts.where((fact) => fact.$1 == label).firstOrNull?.$2;
    final incoming = line.category == 'Received' || line.category == 'Deposit';
    const partyLabels = ['Bank', 'Account', 'To', 'From', 'Network', 'You sent'];
    final party = [ReceiptItem(incoming ? 'From' : 'Recipient', line.title)];
    final used = <String>{};
    for (final label in partyLabels) {
      if (party.length >= 3) break;
      final found = value(label);
      if (found == null || found == line.title) continue;
      final isAccount = label == 'To' || label == 'From';
      party.add(ReceiptItem(isAccount ? 'fliq account' : label, found, mono: isAccount || label == 'Account'));
      used.add(label);
    }
    // The amount is the headline and the status is the chip, so neither repeats in the table.
    final shown = {...used, 'Status', 'Reference', 'Amount', 'NIP session ID', 'Bank reference'};
    final reference = value('Reference') ?? line.id;
    final details = [
      ReceiptItem('Transaction type', _capitalized(_kind(line.category))),
      for (final fact in facts)
        if (!shown.contains(fact.$1)) ReceiptItem(fact.$1, fact.$2),
      ReceiptItem('fliq reference', reference, mono: true),
      if (line.txHash case final hash?) ReceiptItem('Transaction', hash, mono: true),
    ];
    final hash = line.txHash;
    return ReceiptDocument(
      kind: _kind(line.category),
      status: line.outcome == ActivityOutcome.done ? 'Completed' : line.statusText,
      tone: switch (line.outcome) {
        ActivityOutcome.done => ReceiptTone.good,
        ActivityOutcome.moving => ReceiptTone.moving,
        _ => ReceiptTone.bad,
      },
      amountLabel: switch (line.category) {
        'Cash out' => 'They receive',
        'Received' => 'Amount received',
        'Deposit' => 'Amount added',
        'Refused' => 'Amount asked for',
        _ => 'Amount sent',
      },
      amount: unsigned(line.amount),
      caption: switch (line.category) {
        'Cash out' => 'Paid to ${line.title}${value('Bank') == null ? '' : ' at ${value('Bank')}'}',
        'Received' => 'From ${line.title} on fliq',
        'Deposit' => line.title,
        'Refused' => 'Refused by fliq: ${line.title}',
        _ => 'Sent to ${line.title}',
      },
      date: line.date,
      partyHeading: incoming ? 'FROM' : 'TO',
      party: party,
      details: details,
      reference: reference,
      proof: hash != null
          ? ExplorerProof(Uri.parse('https://nearblocks.io/txns/$hash'), network: 'NEAR')
          : line.bankReference == null
          ? null
          : BankProof(
              line.bankReference!,
              label: value('Bank reference') == null ? 'NIP session ID' : 'Bank reference',
            ),
      bankLogoKey: switch (line.badge) {
        BankBadge(:final logoKey) => logoKey,
        _ => null,
      },
    );
  }

  static final _day = DateFormat('d MMMM y', 'en_US');
  static final _clock = DateFormat('HH:mm:ss', 'en_US');

  final String kind;
  final String status;
  final ReceiptTone tone;
  final String amountLabel;
  final String amount;
  final String caption;
  final DateTime date;
  final String partyHeading;
  final List<ReceiptItem> party;
  final List<ReceiptItem> details;
  final String reference;
  final ReceiptProof? proof;

  /// The bank's logo, when the app ships one, for the card's headline.
  final String? bankLogoKey;

  String get fileName {
    final safe = reference.replaceAll(RegExp('[^A-Za-z0-9_-]'), '');
    final tail = safe.length > 32 ? safe.substring(safe.length - 32) : safe;
    return 'fliq-receipt-${tail.isEmpty ? 'payment' : tail}';
  }

  /// "19 December 2026".
  static String day(DateTime at) => _day.format(at.toUtc());

  /// "10:30:00 UTC".
  static String clock(DateTime at) => '${_clock.format(at.toUtc())} UTC';

  /// The receipt as plain text, for chats and email that take no image.
  String asText({DateTime? issued}) {
    final lines = [
      'fliq proof of payment',
      '$kind · $status',
      '',
      '$amountLabel: $amount',
      caption,
      '${day(date)}, ${clock(date)}',
      '',
      for (final item in party) '${item.label}: ${item.value}',
      '',
      for (final item in details) '${item.label}: ${item.value}',
      if (proof case BankProof(:final reference, :final label)) '$label: $reference',
      if (proof case ExplorerProof(:final url, :final network)) 'Check it on $network: $url',
      '',
      'Issued ${day(issued ?? DateTime.now())}, ${clock(issued ?? DateTime.now())} · fliq.cash',
    ];
    return lines.join('\n');
  }

  /// The chip that says what kind of payment it was. The status chip next to it says how it ended.
  static String _kind(String category) => switch (category) {
    'Sent' || 'Received' => 'TRANSFER',
    _ => category.toUpperCase(),
  };

  static String _capitalized(String text) => text
      .toLowerCase()
      .split(' ')
      .map((word) => word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');

  /// "−$1.00" in a list of money in and out reads as "$1.00" on a receipt, which already says which way it went.
  static String unsigned(String amount) {
    if (amount.isEmpty) return amount;
    final first = amount[0];
    if (first != '-' && first != '+' && first != '−') return amount;
    return amount.substring(1).trim();
  }

  @override
  List<Object?> get props => [
    kind,
    status,
    tone,
    amountLabel,
    amount,
    caption,
    date,
    partyHeading,
    party,
    details,
    reference,
    proof,
    bankLogoKey,
  ];
}
