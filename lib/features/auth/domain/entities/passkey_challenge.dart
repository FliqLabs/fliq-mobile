import 'package:equatable/equatable.dart';

enum PasskeyPurpose { register, login }

final class PasskeyChallenge extends Equatable {
  const PasskeyChallenge({required this.challengeId, required this.options});

  final String challengeId;
  final Map<String, dynamic> options;

  @override
  List<Object?> get props => [challengeId, options];
}
