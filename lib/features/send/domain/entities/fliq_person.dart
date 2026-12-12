import 'package:equatable/equatable.dart';

final class FliqPerson extends Equatable {
  const FliqPerson({required this.handle, this.displayName, this.photoUrl});

  final String handle;
  final String? displayName;
  final String? photoUrl;

  bool matches(String typed) {
    final query = typed.toLowerCase().replaceFirst('@', '');
    return handle.contains(query) || (displayName?.toLowerCase().contains(query) ?? false);
  }

  @override
  List<Object?> get props => [handle, displayName, photoUrl];
}
