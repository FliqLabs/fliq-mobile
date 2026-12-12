import 'package:equatable/equatable.dart';

final class SessionTokens extends Equatable {
  const SessionTokens({required this.accessToken, required this.refreshToken, required this.expiresAt});

  factory SessionTokens.fromSession(Map<String, dynamic> json, {DateTime? now}) => SessionTokens(
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
    expiresAt: (now ?? DateTime.now()).add(Duration(seconds: json['expires_in'] as int)),
  );

  factory SessionTokens.fromJson(Map<String, dynamic> json) => SessionTokens(
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
    expiresAt: DateTime.parse(json['expires_at'] as String),
  );

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool expiresWithin(Duration margin, {DateTime? now}) =>
      expiresAt.difference(now ?? DateTime.now()) <= margin;

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_at': expiresAt.toIso8601String(),
  };

  @override
  List<Object?> get props => [accessToken, refreshToken, expiresAt];
}
