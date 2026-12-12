import 'dart:async';

import '../entities/verified_account.dart';
import '../repositories/recipients_repository.dart';

class BankFinder {
  BankFinder(this._recipients, {this.stagger = const Duration(milliseconds: 600)});

  static const wave = 4;
  static const likely = [
    '999992',
    '090405',
    '100033',
    '090267',
    '058',
    '044',
    '000015',
    '000016',
    '000004',
    '000017',
    '000003',
    '000007',
    '000001',
    '000012',
    '000018',
    '000008',
  ];

  final RecipientsRepository _recipients;
  final Duration stagger;

  Future<VerifiedAccount?> find(String number, {List<String> savedCodes = const []}) {
    final codes = {...savedCodes, ...likely}.toList();
    final found = Completer<VerifiedAccount?>();
    var pending = codes.length;
    for (final (index, code) in codes.indexed) {
      final after = stagger * (index ~/ wave);
      unawaited(
        _ask(code, number, after: after, skip: () => found.isCompleted).then((account) {
          pending--;
          if (found.isCompleted) return;
          if (account != null) {
            found.complete(account);
          } else if (pending == 0) {
            found.complete(null);
          }
        }),
      );
    }
    return found.future;
  }

  Future<VerifiedAccount?> _ask(
    String code,
    String number, {
    required Duration after,
    required bool Function() skip,
  }) async {
    if (after > Duration.zero) await Future<void>.delayed(after);
    if (skip()) return null;
    final result = await _recipients.verify(bankCode: code, number: number);
    return result.fold((_) => null, (account) => account);
  }
}
