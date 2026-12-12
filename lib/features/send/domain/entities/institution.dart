import 'package:equatable/equatable.dart';

final class Institution extends Equatable {
  const Institution({required this.code, required this.name, this.logoKey});

  final String code;
  final String name;
  final String? logoKey;

  @override
  List<Object?> get props => [code, name, logoKey];
}
