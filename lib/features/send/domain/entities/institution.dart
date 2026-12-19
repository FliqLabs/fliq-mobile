import 'package:equatable/equatable.dart';

final class Institution extends Equatable {
  const Institution({required this.code, required this.name, this.logoKey, this.isMobileMoney = false});

  final String code;
  final String name;
  final String? logoKey;

  /// A mobile money operator takes a phone number instead of an account number.
  final bool isMobileMoney;

  @override
  List<Object?> get props => [code, name, logoKey, isMobileMoney];
}
