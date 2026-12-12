import 'package:equatable/equatable.dart';

import 'fliq_handle.dart';

sealed class SendTarget extends Equatable {
  const SendTarget();

  static const accountNumberLength = 10;
  static final _separators = RegExp(r'[\s-]');
  static final _digits = RegExp(r'^\d+$');

  factory SendTarget.read(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const EmptyTarget();
    final compact = trimmed.replaceAll(_separators, '');
    if (_digits.hasMatch(compact)) {
      if (compact.length == accountNumberLength) return BankNumberTarget(compact);
      return compact.length < accountNumberLength ? PartNumberTarget(compact.length) : const UnknownTarget();
    }
    final handle = FliqHandle.read(trimmed);
    return handle == null ? const UnknownTarget() : PersonTarget(handle);
  }

  @override
  List<Object?> get props => [];
}

final class EmptyTarget extends SendTarget {
  const EmptyTarget();
}

final class PartNumberTarget extends SendTarget {
  const PartNumberTarget(this.digits);

  final int digits;

  @override
  List<Object?> get props => [digits];
}

final class BankNumberTarget extends SendTarget {
  const BankNumberTarget(this.number);

  final String number;

  @override
  List<Object?> get props => [number];
}

final class PersonTarget extends SendTarget {
  const PersonTarget(this.handle);

  final String handle;

  @override
  List<Object?> get props => [handle];
}

final class UnknownTarget extends SendTarget {
  const UnknownTarget();
}
