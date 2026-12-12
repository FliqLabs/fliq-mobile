import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/session_cubit.dart';
import '../../features/auth/presentation/bloc/sign_in_cubit.dart';
import '../../features/home/data/datasources/balance_remote_data_source.dart';
import '../../features/home/data/repositories/balance_repository_impl.dart';
import '../../features/home/domain/repositories/balance_repository.dart';
import '../../features/home/presentation/cubit/home_cubit.dart';
import '../network/api_client.dart';
import '../network/session_store.dart';

final getIt = GetIt.instance;

void configureDependencies({http.Client? client, SessionStore? sessions}) {
  getIt
    ..registerLazySingleton(() => ApiClient(http: client ?? http.Client(), sessions: sessions ?? SecureSessionStore()))
    ..registerLazySingleton(() => AuthRemoteDataSource(getIt()))
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(getIt()))
    ..registerLazySingleton(() => SessionCubit(getIt()))
    ..registerFactory(() => SignInCubit(getIt()))
    ..registerLazySingleton(() => BalanceRemoteDataSource(getIt()))
    ..registerLazySingleton<BalanceRepository>(() => BalanceRepositoryImpl(getIt()))
    ..registerFactory(() => HomeCubit(getIt()));
}
