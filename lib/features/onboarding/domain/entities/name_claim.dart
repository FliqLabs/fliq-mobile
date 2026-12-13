import 'package:equatable/equatable.dart';

import '../../../auth/domain/entities/user.dart';

sealed class NameClaim extends Equatable {
  const NameClaim();

  @override
  List<Object?> get props => [];
}

final class NameClaimed extends NameClaim {
  const NameClaimed(this.user);

  final User user;

  @override
  List<Object?> get props => [user];
}

final class NameClaimPending extends NameClaim {
  const NameClaimPending();
}
