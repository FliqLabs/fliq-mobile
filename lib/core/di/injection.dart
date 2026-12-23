import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import '../../features/activity/data/datasources/activity_cache.dart';
import '../../features/activity/data/datasources/activity_remote_data_source.dart';
import '../../features/activity/data/repositories/activity_repository_impl.dart';
import '../../features/activity/domain/repositories/activity_repository.dart';
import '../../features/activity/presentation/cubit/activity_cubit.dart';
import '../../features/activity/presentation/cubit/activity_detail_cubit.dart';
import '../../features/add_money/data/datasources/top_up_remote_data_source.dart';
import '../../features/add_money/data/repositories/top_up_repository_impl.dart';
import '../../features/add_money/domain/repositories/top_up_repository.dart';
import '../../features/add_money/presentation/cubit/add_money_cubit.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/session_cubit.dart';
import '../../features/auth/presentation/bloc/sign_in_cubit.dart';
import '../../features/auth/presentation/bloc/welcome_cubit.dart';
import '../../features/cash_out/data/datasources/cash_out_remote_data_source.dart';
import '../../features/cash_out/data/repositories/cash_out_repository_impl.dart';
import '../../features/cash_out/domain/repositories/cash_out_repository.dart';
import '../../features/cash_out/domain/repositories/payout_accounts_repository.dart';
import '../../features/cash_out/presentation/cubit/cash_out_cubit.dart';
import '../../features/devices/data/channel_device_send_key.dart';
import '../../features/devices/data/datasources/devices_remote_data_source.dart';
import '../../features/devices/data/device_key_memory.dart';
import '../../features/devices/data/repositories/devices_repository_impl.dart';
import '../../features/devices/domain/repositories/devices_repository.dart';
import '../../features/devices/domain/services/device_key_memory.dart';
import '../../features/devices/domain/services/device_send_key.dart';
import '../../features/devices/domain/services/device_send_signer.dart';
import '../../features/devices/presentation/cubit/devices_cubit.dart';
import '../../features/earn/data/datasources/earn_remote_data_source.dart';
import '../../features/earn/data/repositories/earn_repository_impl.dart';
import '../../features/earn/domain/repositories/earn_repository.dart';
import '../../features/earn/presentation/cubit/earn_cubit.dart';
import '../../features/earn/presentation/cubit/earn_move_cubit.dart';
import '../../features/flight/presentation/cubit/flight_cubit.dart';
import '../../features/home/data/datasources/balance_remote_data_source.dart';
import '../../features/home/data/datasources/dollar_account_remote_data_source.dart';
import '../../features/home/data/datasources/rates_remote_data_source.dart';
import '../../features/home/data/repositories/balance_repository_impl.dart';
import '../../features/home/data/repositories/dollar_account_repository_impl.dart';
import '../../features/home/data/repositories/rates_repository_impl.dart';
import '../../features/home/domain/repositories/balance_repository.dart';
import '../../features/home/domain/repositories/dollar_account_repository.dart';
import '../../features/home/domain/repositories/rates_repository.dart';
import '../../features/home/presentation/cubit/dollar_account_cubit.dart';
import '../../features/home/presentation/cubit/home_cubit.dart';
import '../../features/home/presentation/cubit/recipients_cubit.dart';
import '../../features/identity/presentation/cubit/kyc_cubit.dart';
import '../../features/invite/data/datasources/referral_remote_data_source.dart';
import '../../features/invite/data/repositories/referral_repository_impl.dart';
import '../../features/invite/domain/repositories/referral_repository.dart';
import '../../features/invite/presentation/cubit/invite_code_cubit.dart';
import '../../features/invite/presentation/cubit/invite_cubit.dart';
import '../../features/limits/data/datasources/limits_remote_data_source.dart';
import '../../features/limits/data/repositories/limits_repository_impl.dart';
import '../../features/limits/domain/repositories/limits_repository.dart';
import '../../features/limits/presentation/cubit/daily_limit_cubit.dart';
import '../../features/lock/data/device_biometrics.dart';
import '../../features/lock/data/lock_store.dart';
import '../../features/lock/data/recents_privacy.dart';
import '../../features/lock/domain/services/biometrics.dart';
import '../../features/lock/presentation/cubit/app_lock_cubit.dart';
import '../../features/onboarding/data/datasources/names_remote_data_source.dart';
import '../../features/onboarding/data/repositories/names_repository_impl.dart';
import '../../features/onboarding/data/secure_start_key.dart';
import '../../features/onboarding/domain/repositories/names_repository.dart';
import '../../features/onboarding/domain/services/start_key.dart';
import '../../features/onboarding/presentation/cubit/claim_name_cubit.dart';
import '../../features/onboarding/presentation/cubit/own_account_cubit.dart';
import '../../features/pay/data/datasources/dollar_send_remote_data_source.dart';
import '../../features/pay/data/repositories/dollar_send_repository_impl.dart';
import '../../features/pay/domain/entities/payee.dart';
import '../../features/pay/domain/repositories/dollar_send_repository.dart';
import '../../features/pay/presentation/cubit/pay_cubit.dart';
import '../../features/plan/data/datasources/plan_remote_data_source.dart';
import '../../features/plan/data/repositories/plan_repository_impl.dart';
import '../../features/plan/domain/repositories/plan_repository.dart';
import '../../features/plan/presentation/cubit/plan_cubit.dart';
import '../../features/plan/presentation/cubit/plus_cubit.dart';
import '../../features/receive/data/datasources/deposit_remote_data_source.dart';
import '../../features/receive/data/datasources/wallet_remote_data_source.dart';
import '../../features/receive/data/repositories/deposit_repository_impl.dart';
import '../../features/receive/data/repositories/wallet_repository_impl.dart';
import '../../features/receive/domain/repositories/deposit_repository.dart';
import '../../features/receive/domain/repositories/wallet_repository.dart';
import '../../features/receive/presentation/cubit/receive_cubit.dart';
import '../../features/recovery/data/datasources/recovery_remote_data_source.dart';
import '../../features/recovery/data/repositories/recovery_repository_impl.dart';
import '../../features/recovery/domain/repositories/recovery_repository.dart';
import '../../features/recovery/presentation/cubit/backup_cubit.dart';
import '../../features/request/data/datasources/request_remote_data_source.dart';
import '../../features/request/data/repositories/request_repository_impl.dart';
import '../../features/request/domain/entities/payment_request.dart';
import '../../features/request/domain/repositories/request_repository.dart';
import '../../features/request/presentation/cubit/pay_link_cubit.dart';
import '../../features/request/presentation/cubit/request_cubit.dart';
import '../../features/request/presentation/cubit/requests_cubit.dart';
import '../../features/send/data/datasources/send_remote_data_source.dart';
import '../../features/send/data/repositories/people_repository_impl.dart';
import '../../features/send/data/repositories/recipients_repository_impl.dart';
import '../../features/send/data/repositories/wallet_book_repository_impl.dart';
import '../../features/send/domain/repositories/people_repository.dart';
import '../../features/send/domain/repositories/recipients_repository.dart';
import '../../features/send/domain/repositories/wallet_book_repository.dart';
import '../../features/send/domain/services/bank_finder.dart';
import '../../features/send/presentation/cubit/send_cubit.dart';
import '../../features/settings/data/datasources/profile_remote_data_source.dart';
import '../../features/settings/data/repositories/profile_repository_impl.dart';
import '../../features/settings/domain/repositories/profile_repository.dart';
import '../../features/settings/presentation/cubit/live_rate_cubit.dart';
import '../../features/settings/presentation/cubit/notifications_cubit.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../google/google_account_key.dart';
import '../google/google_account_memory.dart';
import '../google/google_send_signer.dart';
import '../google/google_sign_in_gateway.dart';
import '../network/api_client.dart';
import '../network/session_store.dart';
import '../passkey/passkey_ceremony.dart';
import '../passkey/passkey_memory.dart';
import '../passkey/passkey_stamper.dart';
import '../passkey/send_signer.dart';
import '../theme/appearance.dart';

final getIt = GetIt.instance;

void configureDependencies({
  http.Client? client,
  SessionStore? sessions,
  ActivityCache? activityCache,
  LockStore? lockStore,
  AppearanceStore? appearanceStore,
  Biometrics? biometrics,
  DeviceSendKey? deviceSendKey,
  DeviceKeyMemory? deviceKeyMemory,
  GoogleAccountKey? googleAccountKey,
  GoogleAccountMemory? googleAccountMemory,
}) {
  getIt
    ..registerLazySingleton(() => ApiClient(http: client ?? http.Client(), sessions: sessions ?? SecureSessionStore()))
    ..registerLazySingleton(() => AuthRemoteDataSource(getIt()))
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(getIt()))
    ..registerLazySingleton(
      () => SessionCubit(
        getIt(),
        // Signing out clears everything, this phone's send key included, as on the iPhone. The Google key pair
        // stays, so the same phone comes back with the same key; only the "this is a Google account" flag goes.
        forget: () async {
          await getIt<ActivityRepository>().forget();
          await getIt<DeviceSendSigner>().turnOff();
          await getIt<GoogleAccountMemory>().forget();
          getIt<FlightCubit>().forget();
          getIt<PlanCubit>().forget();
        },
      ),
    )
    ..registerFactory(() => SignInCubit(getIt()))
    ..registerLazySingleton<PasskeyCeremony>(DevicePasskeyCeremony.new)
    ..registerLazySingleton<PasskeyMemory>(SecurePasskeyMemory.new)
    ..registerLazySingleton<GoogleSignInGateway>(DeviceGoogleSignIn.new)
    ..registerLazySingleton<GoogleAccountKey>(() => googleAccountKey ?? SecureGoogleAccountKey())
    ..registerLazySingleton<GoogleAccountMemory>(() => googleAccountMemory ?? SecureGoogleAccountMemory())
    ..registerFactory(
      () => WelcomeCubit(
        auth: getIt(),
        passkeys: getIt(),
        memory: getIt(),
        google: getIt(),
        googleKey: getIt(),
        googleMemory: getIt(),
      ),
    )
    ..registerLazySingleton(() => NamesRemoteDataSource(getIt()))
    ..registerLazySingleton<StartKey>(SecureStartKey.new)
    ..registerLazySingleton<NamesRepository>(() => NamesRepositoryImpl(getIt(), getIt()))
    ..registerFactory(() => ClaimNameCubit(getIt()))
    ..registerLazySingleton(() => BalanceRemoteDataSource(getIt()))
    ..registerLazySingleton<BalanceRepository>(() => BalanceRepositoryImpl(getIt()))
    ..registerLazySingleton(() => RatesRemoteDataSource(getIt()))
    ..registerLazySingleton<RatesRepository>(() => RatesRepositoryImpl(getIt()))
    ..registerFactory(() => HomeCubit(getIt(), rates: getIt(), preferences: SecureHomePreferences()))
    ..registerLazySingleton(() => ActivityRemoteDataSource(getIt()))
    ..registerLazySingleton<ActivityCache>(() => activityCache ?? SecureActivityCache())
    ..registerLazySingleton<ActivityRepository>(() => ActivityRepositoryImpl(getIt(), getIt()))
    ..registerFactory(() => ActivityCubit(getIt(), recipients: getIt()))
    ..registerFactory(() => ActivityDetailCubit(getIt()))
    ..registerLazySingleton(() => TopUpRemoteDataSource(getIt()))
    ..registerLazySingleton<TopUpRepository>(() => TopUpRepositoryImpl(getIt()))
    ..registerFactory(() => AddMoneyCubit(getIt(), recipients: getIt(), balances: getIt()))
    ..registerFactory(() => KycCubit(getIt()))
    ..registerLazySingleton(() => WalletRemoteDataSource(getIt()))
    ..registerLazySingleton<WalletRepository>(() => WalletRepositoryImpl(getIt()))
    ..registerLazySingleton(() => DepositRemoteDataSource(getIt()))
    ..registerLazySingleton<DepositRepository>(() => DepositRepositoryImpl(getIt()))
    ..registerFactory(() => ReceiveCubit(getIt(), getIt()))
    ..registerLazySingleton(() => DollarAccountRemoteDataSource(getIt()))
    ..registerLazySingleton<DollarAccountRepository>(() => DollarAccountRepositoryImpl(getIt()))
    ..registerLazySingleton(
      () => DollarAccountCubit(wallets: getIt(), accounts: getIt(), passkeys: getIt(), memory: getIt()),
    )
    ..registerLazySingleton(() => SendRemoteDataSource(getIt()))
    ..registerLazySingleton<RecipientsRepository>(() => RecipientsRepositoryImpl(getIt()))
    ..registerLazySingleton<PeopleRepository>(() => PeopleRepositoryImpl(getIt()))
    ..registerLazySingleton(() => BankFinder(getIt()))
    ..registerFactory(() => SettingsCubit(recipients: getIt(), finder: getIt()))
    ..registerFactory(() => OwnAccountCubit(recipients: getIt(), finder: getIt()))
    ..registerLazySingleton<WalletBookRepository>(() => WalletBookRepositoryImpl(getIt()))
    ..registerFactory(() => SendCubit(recipients: getIt(), people: getIt(), finder: getIt(), wallets: getIt()))
    ..registerFactory(() => RecipientsCubit(recipients: getIt(), people: getIt()))
    ..registerLazySingleton(() => DollarSendRemoteDataSource(getIt()))
    ..registerLazySingleton<DollarSendRepository>(() => DollarSendRepositoryImpl(getIt()))
    ..registerLazySingleton<PasskeyStamper>(DevicePasskeyStamper.new)
    ..registerLazySingleton(() => DevicesRemoteDataSource(getIt()))
    ..registerLazySingleton<DevicesRepository>(() => DevicesRepositoryImpl(getIt()))
    ..registerLazySingleton<DeviceSendKey>(() => deviceSendKey ?? const ChannelDeviceSendKey())
    ..registerLazySingleton<DeviceKeyMemory>(() => deviceKeyMemory ?? SecureDeviceKeyMemory())
    ..registerLazySingleton(() => DeviceSendSigner(key: getIt(), memory: getIt(), devices: getIt(), stamper: getIt()))
    ..registerLazySingleton<SendSigner>(
      () => GoogleSendSigner(key: getIt(), memory: getIt(), otherwise: getIt<DeviceSendSigner>()),
    )
    ..registerFactory(() => DevicesCubit(signer: getIt(), devices: getIt()))
    ..registerFactoryParam<PayCubit, Payee, void>(
      (payee, _) => PayCubit(payee: payee, sends: getIt(), balances: getIt(), signer: getIt()),
    )
    ..registerLazySingleton(() => PlanRemoteDataSource(getIt()))
    ..registerLazySingleton<PlanRepository>(() => PlanRepositoryImpl(getIt()))
    ..registerLazySingleton(() => PlanCubit(getIt()))
    ..registerFactoryParam<PlusCubit, Future<void> Function(), void>(
      (onJoined, _) => PlusCubit(plans: getIt(), signer: getIt(), onJoined: onJoined),
    )
    ..registerLazySingleton(() => CashOutRemoteDataSource(getIt()))
    ..registerLazySingleton(() => CashOutRepositoryImpl(getIt()))
    ..registerLazySingleton<CashOutRepository>(() => getIt<CashOutRepositoryImpl>())
    ..registerLazySingleton(() => FlightCubit(getIt()))
    ..registerLazySingleton<PayoutAccountsRepository>(() => getIt<CashOutRepositoryImpl>())
    ..registerFactoryParam<CashOutCubit, BankPayee, void>(
      (payee, _) => CashOutCubit(payee: payee, cashOuts: getIt(), balances: getIt(), signer: getIt()),
    )
    ..registerLazySingleton(() => EarnRemoteDataSource(getIt()))
    ..registerLazySingleton<EarnRepository>(() => EarnRepositoryImpl(getIt()))
    ..registerFactory(() => EarnCubit(earn: getIt(), balances: getIt()))
    ..registerFactoryParam<EarnMoveCubit, EarnMoveRequest, void>(
      (request, _) => EarnMoveCubit(
        product: request.product,
        direction: request.direction,
        choices: request.choices,
        availableCents: request.availableCents,
        earn: getIt(),
        balances: getIt(),
        signer: getIt(),
      ),
    )
    ..registerLazySingleton(() => ReferralRemoteDataSource(getIt()))
    ..registerLazySingleton<ReferralRepository>(() => ReferralRepositoryImpl(getIt()))
    ..registerFactory(() => InviteCubit(getIt()))
    ..registerFactory(() => InviteCodeCubit(getIt()))
    ..registerLazySingleton(() => RequestRemoteDataSource(getIt()))
    ..registerLazySingleton<RequestRepository>(() => RequestRepositoryImpl(getIt()))
    ..registerFactoryParam<RequestCubit, PaymentRequest?, void>((opened, _) => RequestCubit(getIt(), opened: opened))
    ..registerFactory(() => RequestsCubit(getIt()))
    ..registerFactory(() => PayLinkCubit(getIt()))
    ..registerLazySingleton<AppearanceStore>(() => appearanceStore ?? SecureAppearanceStore())
    ..registerLazySingleton(() => AppearanceCubit(getIt()))
    ..registerLazySingleton<LockStore>(() => lockStore ?? SecureLockStore())
    ..registerLazySingleton<Biometrics>(() => biometrics ?? DeviceBiometrics())
    ..registerLazySingleton<RecentsPrivacy>(ChannelRecentsPrivacy.new)
    ..registerLazySingleton(() => AppLockCubit(biometrics: getIt(), store: getIt(), privacy: getIt()))
    ..registerLazySingleton(() => RecoveryRemoteDataSource(getIt()))
    ..registerLazySingleton<RecoveryRepository>(() => RecoveryRepositoryImpl(getIt()))
    ..registerFactory(() => BackupCubit(getIt()))
    ..registerLazySingleton(() => LimitsRemoteDataSource(getIt()))
    ..registerLazySingleton<LimitsRepository>(() => LimitsRepositoryImpl(getIt()))
    ..registerFactory(() => DailyLimitCubit(limits: getIt(), biometrics: getIt()))
    ..registerLazySingleton(() => ProfileRemoteDataSource(getIt()))
    ..registerLazySingleton<ProfileRepository>(() => ProfileRepositoryImpl(getIt()))
    ..registerFactory(() => NotificationsCubit(getIt()))
    ..registerFactory(() => LiveRateCubit(getIt()));
}
