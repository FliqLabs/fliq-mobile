import 'package:equatable/equatable.dart';

enum IdDocument { bvn, nin }

final class Kyc extends Equatable {
  const Kyc({required this.fullName, required this.birthDate, required this.document, required this.number});

  static final _elevenDigits = RegExp(r'^\d{11}$');

  final String fullName;
  final DateTime birthDate;
  final IdDocument document;
  final String number;

  bool get isComplete => fullName.trim().split(' ').length >= 2 && _elevenDigits.hasMatch(number);

  @override
  List<Object?> get props => [fullName, birthDate, document, number];
}
