import 'package:equatable/equatable.dart';

final class User extends Equatable {
  const User({required this.id, this.fliqName, this.displayName, this.photoUrl});

  final String id;
  final String? fliqName;
  final String? displayName;
  final String? photoUrl;

  bool get hasName => fliqName != null;

  @override
  List<Object?> get props => [id, fliqName, displayName, photoUrl];
}
