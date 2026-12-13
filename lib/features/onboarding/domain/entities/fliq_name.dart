import 'package:equatable/equatable.dart';

final class FliqName extends Equatable {
  const FliqName._(this.value);

  static const maxLength = 32;
  static final _allowed = RegExp(r'^[a-z0-9-]+$');

  final String value;

  static FliqName? parse(String raw) {
    final candidate = raw.trim().toLowerCase();
    final bare = candidate.startsWith('@') ? candidate.substring(1) : candidate;
    if (bare.length < 2 || bare.length > maxLength) return null;
    if (!_allowed.hasMatch(bare) || bare.startsWith('-') || bare.endsWith('-') || bare.contains('--')) return null;
    return FliqName._(bare);
  }

  @override
  List<Object?> get props => [value];
}
