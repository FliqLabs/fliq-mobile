import 'package:equatable/equatable.dart';

final class User extends Equatable {
  const User({
    required this.id,
    this.fliqName,
    this.displayName,
    this.photoUrl,
    this.homeCurrency = 'NGN',
    this.verified = false,
  });

  final String id;
  final String? fliqName;
  final String? displayName;
  final String? photoUrl;

  /// The currency the app shows rates and limits in: NGN or KES.
  final String homeCurrency;

  /// True once the user has a fliq name and an account.
  final bool verified;

  bool get hasName => fliqName != null;

  @override
  List<Object?> get props => [id, fliqName, displayName, photoUrl, homeCurrency, verified];
}
