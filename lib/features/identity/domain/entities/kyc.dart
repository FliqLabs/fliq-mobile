import 'package:equatable/equatable.dart';

enum IdDocument { bvn, nin }

/// Who the person is, asked once before the first naira top-up, as the iPhone's TopUpIdentity. The partner keeps it
/// encrypted.
final class Kyc extends Equatable {
  const Kyc({
    required this.firstName,
    required this.lastName,
    required this.birthDate,
    required this.document,
    required this.number,
  });

  /// Nothing typed yet, born 25 years ago, BVN first.
  factory Kyc.blank([DateTime? now]) {
    final today = now ?? DateTime.now();
    return Kyc(
      firstName: '',
      lastName: '',
      birthDate: DateTime(today.year - 25, today.month, today.day),
      document: IdDocument.bvn,
      number: '',
    );
  }

  static final _elevenDigits = RegExp(r'^\d{11}$');

  final String firstName;
  final String lastName;
  final DateTime birthDate;
  final IdDocument document;
  final String number;

  /// As the bank has it: first name, then last name.
  String get fullName => [firstName.trim(), lastName.trim()].where((part) => part.isNotEmpty).join(' ');

  bool get isComplete => firstName.trim().isNotEmpty && lastName.trim().isNotEmpty && _elevenDigits.hasMatch(number);

  Kyc copyWith({String? firstName, String? lastName, DateTime? birthDate, IdDocument? document, String? number}) => Kyc(
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    birthDate: birthDate ?? this.birthDate,
    document: document ?? this.document,
    number: number ?? this.number,
  );

  @override
  List<Object?> get props => [firstName, lastName, birthDate, document, number];
}

/// Whether the identity details are saved: `GET /kyc`.
enum KycStatus {
  required,
  done;

  static KycStatus read(String? value) => value == 'done' ? done : required;
}
