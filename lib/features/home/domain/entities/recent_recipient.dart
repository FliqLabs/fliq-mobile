import 'package:equatable/equatable.dart';

import '../../../../core/format/fliq_handle.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../../send/domain/entities/fliq_person.dart';
import '../../../send/domain/entities/saved_bank.dart';

/// Someone Recipients can pay: a saved bank account or a fliq user, with when they were last paid. The iPhone's
/// RecentRecipient. Saved wallets are a third kind there; Android keeps none yet, so the Stablecoins filter is empty.
sealed class RecentRecipient extends Equatable {
  const RecentRecipient({this.lastPaid});

  final DateTime? lastPaid;

  String get id;

  String get name;

  /// "GTBank 4821" for a bank account, "@tobi" for a fliq user.
  String get detail;

  String? get photoUrl => null;

  bool get isBank => this is BankRecipient;

  bool get isWallet => false;

  String get firstName {
    final first = name.split(' ').where((part) => part.isNotEmpty).firstOrNull;
    return first ?? name;
  }

  String get accessibilityLabel => 'Pay $name, $detail';

  List<String> get _fields => [name, detail];

  bool matches(String query) {
    final typed = query.trim().toLowerCase();
    if (typed.isEmpty) return true;
    return _fields.any((field) => field.toLowerCase().contains(typed));
  }

  @override
  List<Object?> get props => [id, lastPaid];
}

final class BankRecipient extends RecentRecipient {
  const BankRecipient(this.bank, {super.lastPaid});

  final SavedBank bank;

  @override
  String get id => 'bank-${bank.recipientId}';

  /// "TUNDE BELLO" reads as "Tunde Bello", as the iPhone's `localizedCapitalized`.
  @override
  String get name => bank.accountName
      .toLowerCase()
      .split(' ')
      .map((word) => word.isEmpty ? word : word[0].toUpperCase() + word.substring(1))
      .join(' ');

  @override
  String get detail => '${bank.bankName} ${bank.last4}';
}

final class PersonRecipient extends RecentRecipient {
  const PersonRecipient(this.person, {super.lastPaid});

  final FliqPerson person;

  String get handle => '@${FliqHandle.of(person.handle)}';

  @override
  String get id => 'person-${person.handle}';

  @override
  String get name => person.displayName ?? handle;

  @override
  String get detail => handle;

  @override
  String? get photoUrl => person.photoUrl;

  @override
  List<String> get _fields => [name, detail, person.handle];
}

enum RecipientFilter {
  all('All'),
  banks('Banks'),
  stablecoins('Stablecoins');

  const RecipientFilter(this.title);

  final String title;

  bool includes(RecentRecipient recipient) => switch (this) {
    all => true,
    banks => recipient.isBank,
    stablecoins => recipient.isWallet,
  };

  String get emptyText => switch (this) {
    all => 'No one yet',
    banks => 'No bank accounts yet',
    stablecoins => 'No saved wallets yet',
  };
}

/// Merges saved bank accounts and fliq users into one list, most recently paid first. The iPhone's RecentRecipients.
abstract final class RecentRecipients {
  static List<RecentRecipient> filter(List<RecentRecipient> recipients, RecipientFilter by, String search) =>
      recipients.where((recipient) => by.includes(recipient) && recipient.matches(search)).toList();

  /// Paid recipients come first, newest first. Those never paid keep the order they were given in, after them.
  static List<RecentRecipient> merge({
    required List<SavedBank> banks,
    required List<FliqPerson> people,
    required List<ActivityItem> history,
  }) {
    final own = banks.where((bank) => bank.isOwn);
    final ordered = [...own, ...banks.where((bank) => !bank.isOwn)];
    final seenBanks = <String>{};
    final seenPeople = <String>{};
    final recipients = <RecentRecipient>[
      for (final bank in ordered)
        if (seenBanks.add('${bank.bankCode}-${bank.last4}'))
          BankRecipient(bank, lastPaid: _latest(history, (item) => _paidBank(item, bank))),
      for (final person in people)
        if (seenPeople.add(person.handle))
          PersonRecipient(person, lastPaid: _latest(history, (item) => _paidPerson(item, person))),
    ];
    final indexed = recipients.indexed.toList()
      ..sort((left, right) {
        final (leftIndex, leftRecipient) = left;
        final (rightIndex, rightRecipient) = right;
        final (a, b) = (leftRecipient.lastPaid, rightRecipient.lastPaid);
        if (a != null && b != null && a != b) return b.compareTo(a);
        if (a != null && b == null) return -1;
        if (a == null && b != null) return 1;
        return leftIndex.compareTo(rightIndex);
      });
    return [for (final (_, recipient) in indexed) recipient];
  }

  static bool _paidBank(ActivityItem item, SavedBank bank) =>
      item.kind == ActivityKind.payout && item.institution == bank.bankCode && item.last4 == bank.last4;

  static bool _paidPerson(ActivityItem item, FliqPerson person) =>
      item.kind == ActivityKind.transferOut && item.handle == FliqHandle.of(person.handle);

  static DateTime? _latest(List<ActivityItem> history, bool Function(ActivityItem) paid) {
    DateTime? latest;
    for (final item in history) {
      if (paid(item) && (latest == null || item.at.isAfter(latest))) latest = item.at;
    }
    return latest;
  }
}
