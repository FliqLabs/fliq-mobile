import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fliq/core/di/injection.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/google/google_account_key.dart';
import 'package:fliq/core/google/google_account_memory.dart';
import 'package:fliq/core/google/google_sign_in_gateway.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_ceremony.dart';
import 'package:fliq/core/passkey/passkey_memory.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/core/theme/app_colors.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/theme/appearance.dart';
import 'package:fliq/core/widgets/coins/coin.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/entities/activity_line.dart';
import 'package:fliq/features/activity/domain/entities/receipt_document.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_detail_cubit.dart';
import 'package:fliq/features/activity/presentation/screens/activity_screen.dart';
import 'package:fliq/features/activity/presentation/widgets/receipt_page.dart';
import 'package:fliq/features/add_money/domain/entities/bank_top_up.dart';
import 'package:fliq/features/add_money/domain/repositories/top_up_repository.dart';
import 'package:fliq/features/add_money/presentation/cubit/add_money_cubit.dart';
import 'package:fliq/features/add_money/presentation/screens/add_money_screen.dart';
import 'package:fliq/features/add_money/presentation/widgets/add_money_choice.dart';
import 'package:fliq/features/add_money/presentation/widgets/own_bank_sheet.dart';
import 'package:fliq/features/auth/domain/entities/passkey_challenge.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/auth/presentation/bloc/welcome_cubit.dart';
import 'package:fliq/features/auth/presentation/screens/welcome_screen.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out_quote.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out_rate.dart';
import 'package:fliq/features/cash_out/domain/entities/payout_country.dart';
import 'package:fliq/features/cash_out/domain/repositories/cash_out_repository.dart';
import 'package:fliq/features/cash_out/domain/repositories/payout_accounts_repository.dart';
import 'package:fliq/features/cash_out/presentation/cubit/account_entry_cubit.dart';
import 'package:fliq/features/cash_out/presentation/cubit/cash_out_cubit.dart';
import 'package:fliq/features/cash_out/presentation/screens/cash_out_screen.dart';
import 'package:fliq/features/devices/data/device_key_memory.dart';
import 'package:fliq/features/devices/domain/entities/device_key_state.dart';
import 'package:fliq/features/devices/domain/entities/device_session.dart';
import 'package:fliq/features/devices/domain/repositories/devices_repository.dart';
import 'package:fliq/features/devices/domain/services/device_send_key.dart';
import 'package:fliq/features/devices/domain/services/device_send_signer.dart';
import 'package:fliq/features/devices/presentation/cubit/devices_cubit.dart';
import 'package:fliq/features/earn/domain/entities/earn_overview.dart';
import 'package:fliq/features/earn/presentation/cubit/earn_cubit.dart';
import 'package:fliq/features/earn/presentation/cubit/earn_move_cubit.dart';
import 'package:fliq/features/earn/presentation/screens/earn_move_screen.dart';
import 'package:fliq/features/flight/domain/flight_trip.dart';
import 'package:fliq/features/flight/presentation/cubit/flight_cubit.dart';
import 'package:fliq/features/flight/presentation/widgets/send_flight_view.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/home/presentation/cubit/home_cubit.dart';
import 'package:fliq/features/home/presentation/cubit/recipients_cubit.dart';
import 'package:fliq/features/identity/domain/entities/kyc.dart';
import 'package:fliq/features/identity/presentation/cubit/kyc_cubit.dart';
import 'package:fliq/features/identity/presentation/widgets/verify_identity_sheet.dart';
import 'package:fliq/features/invite/domain/entities/referral.dart';
import 'package:fliq/features/invite/domain/repositories/referral_repository.dart';
import 'package:fliq/features/invite/presentation/cubit/invite_code_cubit.dart';
import 'package:fliq/features/invite/presentation/cubit/invite_cubit.dart';
import 'package:fliq/features/invite/presentation/screens/invite_screen.dart';
import 'package:fliq/features/limits/domain/entities/limits.dart';
import 'package:fliq/features/limits/domain/repositories/limits_repository.dart';
import 'package:fliq/features/limits/presentation/cubit/daily_limit_cubit.dart';
import 'package:fliq/features/limits/presentation/screens/daily_limit_editor_screen.dart';
import 'package:fliq/features/limits/presentation/screens/daily_limit_screen.dart';
import 'package:fliq/features/lock/data/lock_store.dart';
import 'package:fliq/features/lock/data/passcode_hasher.dart';
import 'package:fliq/features/lock/domain/services/biometrics.dart';
import 'package:fliq/features/lock/presentation/cubit/app_lock_cubit.dart';
import 'package:fliq/features/lock/presentation/screens/lock_screen.dart';
import 'package:fliq/features/lock/presentation/screens/secure_fliq_screen.dart';
import 'package:fliq/features/onboarding/domain/entities/fliq_name.dart';
import 'package:fliq/features/onboarding/domain/entities/name_claim.dart';
import 'package:fliq/features/onboarding/domain/repositories/names_repository.dart';
import 'package:fliq/features/onboarding/presentation/cubit/claim_name_cubit.dart';
import 'package:fliq/features/onboarding/presentation/cubit/own_account_cubit.dart';
import 'package:fliq/features/onboarding/presentation/screens/claim_name_screen.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:fliq/features/pay/domain/entities/payee.dart';
import 'package:fliq/features/pay/domain/repositories/dollar_send_repository.dart';
import 'package:fliq/features/pay/presentation/cubit/pay_cubit.dart';
import 'package:fliq/features/pay/presentation/screens/pay_screen.dart';
import 'package:fliq/features/person/presentation/screens/person_screen.dart';
import 'package:fliq/features/receive/domain/entities/deposit_address.dart';
import 'package:fliq/features/receive/domain/entities/deposit_source.dart';
import 'package:fliq/features/receive/domain/entities/deposit_status.dart';
import 'package:fliq/features/receive/domain/entities/money_wallet.dart';
import 'package:fliq/features/receive/domain/repositories/deposit_repository.dart';
import 'package:fliq/features/receive/domain/repositories/wallet_repository.dart';
import 'package:fliq/features/receive/presentation/cubit/receive_cubit.dart';
import 'package:fliq/features/receive/presentation/screens/fliq_name_screen.dart';
import 'package:fliq/features/receive/presentation/screens/receive_screen.dart';
import 'package:fliq/features/recovery/domain/entities/passkey.dart';
import 'package:fliq/features/recovery/domain/repositories/recovery_repository.dart';
import 'package:fliq/features/recovery/presentation/cubit/backup_cubit.dart';
import 'package:fliq/features/recovery/presentation/screens/backup_screen.dart';
import 'package:fliq/features/request/domain/entities/pay_link.dart';
import 'package:fliq/features/request/domain/entities/payment_request.dart';
import 'package:fliq/features/request/domain/repositories/request_repository.dart';
import 'package:fliq/features/request/presentation/cubit/request_cubit.dart';
import 'package:fliq/features/request/presentation/cubit/requests_cubit.dart';
import 'package:fliq/features/request/presentation/screens/request_screen.dart';
import 'package:fliq/features/request/presentation/screens/requests_screen.dart';
import 'package:fliq/features/root/presentation/screens/root_screen.dart';
import 'package:fliq/features/send/domain/entities/fliq_person.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/entities/saved_wallet.dart';
import 'package:fliq/features/send/domain/entities/send_method.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:fliq/features/send/domain/entities/wallet_chain.dart';
import 'package:fliq/features/send/domain/repositories/people_repository.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:fliq/features/send/domain/repositories/wallet_book_repository.dart';
import 'package:fliq/features/send/domain/services/bank_finder.dart';
import 'package:fliq/features/send/presentation/cubit/send_cubit.dart';
import 'package:fliq/features/send/presentation/cubit/wallet_send_cubit.dart';
import 'package:fliq/features/send/presentation/screens/new_recipient_screens.dart';
import 'package:fliq/features/send/presentation/screens/send_screen.dart';
import 'package:fliq/features/send/presentation/screens/wallet_send_screen.dart';
import 'package:fliq/features/settings/domain/entities/live_rate.dart';
import 'package:fliq/features/settings/domain/entities/notification_settings.dart';
import 'package:fliq/features/settings/domain/repositories/profile_repository.dart';
import 'package:fliq/features/settings/presentation/cubit/live_rate_cubit.dart';
import 'package:fliq/features/settings/presentation/cubit/notifications_cubit.dart';
import 'package:fliq/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:fliq/features/settings/presentation/screens/accounts_screen.dart';
import 'package:fliq/features/settings/presentation/screens/add_account_screen.dart';
import 'package:fliq/features/settings/presentation/screens/notifications_screen.dart';
import 'package:fliq/features/settings/presentation/screens/security_screen.dart';
import 'package:fliq/features/settings/presentation/screens/settings_screen.dart';
import 'package:fliq/features/settings/presentation/widgets/custody_sheet.dart';
import 'package:fliq/features/settings/presentation/widgets/edit_avatar_sheet.dart';
import 'package:fliq/features/settings/presentation/widgets/live_rates_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/features/earn/earn_fakes.dart';

class _Auth implements AuthRepository {
  @override
  Stream<void> get signedOut => const Stream.empty();
  @override
  Future<bool> hasSession() async => true;
  @override
  Future<Result<void>> sendLink(String email) async => const Ok(null);
  @override
  Future<Result<User>> verifyLink(String token) async => const Ok(_user);
  @override
  Future<Result<User>> signInWithGoogle(String idToken, {required String publicKey}) async => const Ok(_user);
  @override
  Future<Result<User>> currentUser() async => const Ok(_user);
  @override
  Future<Result<PasskeyChallenge>> passkeyChallenge(PasskeyPurpose purpose) async =>
      const Ok(PasskeyChallenge(challengeId: 'chl_1', options: {}));
  @override
  Future<Result<User>> finishPasskey(
    PasskeyPurpose purpose,
    String challengeId,
    Map<String, dynamic> credential,
  ) async => const Ok(_user);
  @override
  Future<void> signOut() async {}
}

class _Passkeys implements PasskeyCeremony {
  @override
  Future<PasskeyResult> register(Map<String, dynamic> options) => throw const PasskeyCancelled();
  @override
  Future<PasskeyResult> signIn(Map<String, dynamic> options, {List<String> allowed = const []}) =>
      throw const PasskeyCancelled();
}

class _GoogleKey implements GoogleAccountKey {
  @override
  Future<String> publicKeyHex() async => '0394e549c71fa99dd5cf752fba623090be314949b74e4cdf7ca72031dd638e281a';
  @override
  Future<String> sign(String body) async => '3045';
}

class _Google implements GoogleSignInGateway {
  @override
  bool get isConfigured => true;
  @override
  Future<String?> idToken({required String nonce}) async => null;
}

class _Balances implements BalanceRepository {
  @override
  Future<Result<DollarBalance>> balance() async =>
      const Ok(DollarBalance(usd: '248.50', onTheWayUsd: '0', nairaPerDollar: 1520));
}

class _Activity implements ActivityRepository {
  @override
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25}) async => Ok(ActivityPage(items: _items));
  @override
  ActivityPage? get last => null;
  @override
  Future<ActivityPage?> remembered() async => null;
  @override
  Future<void> forget() async {}
}

class _EmptyActivity implements ActivityRepository {
  @override
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25}) async => const Ok(ActivityPage(items: []));
  @override
  ActivityPage? get last => null;
  @override
  Future<ActivityPage?> remembered() async => null;
  @override
  Future<void> forget() async {}
}

class _Sends implements DollarSendRepository {
  @override
  Future<Result<DollarSendDraft>> draft(Payee payee, String usd) async => Ok(
    DollarSendDraft(
      sendId: 's1',
      toName: payee.name,
      usd: usd,
      feeUsd: payee is BankPayee ? '0.10' : '0',
      receiveAmount: payee is BankPayee ? '30400' : usd,
      receiveCurrency: payee is BankPayee ? 'NGN' : 'USD',
      approval: const Approval(body: '{}', rpId: 'fliq.cash', credentialIds: []),
    ),
  );
  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof) async => const Ok(DollarSendState.done);
}

class _Stamper implements PasskeyStamper {
  @override
  Future<String> stamp(Approval approval) async => 'stamp';
}

class _TopUps implements TopUpRepository {
  _TopUps({this.needsIdentity = false});

  final bool needsIdentity;

  @override
  Future<Result<BankTopUp>> create(int naira, {Kyc? kyc}) async => needsIdentity
      ? const Err(ServerFailure('Identity needed', status: 403, code: 'kyc_required'))
      : Ok(
          BankTopUp(
            id: 't1',
            naira: '$naira',
            usd: '3.28',
            bankName: 'Sample Bank',
            accountNumber: '0000000001',
            accountName: 'fliq top up',
            payBy: DateTime.now().add(const Duration(minutes: 29)),
          ),
        );
  @override
  Future<Result<BankTopUp>> status(String id) => create(5000);
  @override
  Future<Result<KycStatus>> kycStatus() async => Ok(needsIdentity ? KycStatus.required : KycStatus.done);
  @override
  Future<Result<void>> saveKyc(Kyc kyc) async => const Ok(null);
}

/// A top-up as Paycrest returns it: the exact naira with its fee, in one state.
class _TopUpIn extends _TopUps {
  _TopUpIn(this.state);

  final TopUpState state;

  @override
  Future<Result<BankTopUp>> create(int naira, {Kyc? kyc}) async => Ok(
    BankTopUp(
      id: 't1',
      naira: '${naira + 30}.14',
      usd: '3.28',
      bankName: 'Sample Bank',
      accountNumber: '0000000001',
      accountName: 'Sample Paycrest Account',
      payBy: DateTime.now().add(const Duration(minutes: 29, seconds: 41)),
      state: state,
    ),
  );
  @override
  Future<Result<BankTopUp>> status(String id) => create(5000);
}

class _Wallets implements WalletRepository {
  @override
  Future<Result<MoneyWallet>> wallet() async =>
      const Ok(MoneyWallet(address: 'SampLeAddre55ooooooooooooooooooooooooooooo1', balance: '0', canReceive: true));
}

class _Deposits implements DepositRepository {
  _Deposits({this.stage = DepositStage.waiting});

  final DepositStage stage;

  static const base = DepositSource(
    tokenId: 'usdc',
    chainId: 'base',
    group: DepositGroup.dollars,
    minimum: '1',
    etaSeconds: 35,
  );

  @override
  Future<Result<List<DepositSource>>> sources() async => const Ok([
    base,
    DepositSource(tokenId: 'usdc', chainId: 'ethereum', group: DepositGroup.dollars, minimum: '1', etaSeconds: 90),
    DepositSource(tokenId: 'usdt', chainId: 'tron', group: DepositGroup.dollars, minimum: '110', etaSeconds: 60),
    DepositSource(tokenId: 'usdt', chainId: 'bnb', group: DepositGroup.dollars, minimum: '1', etaSeconds: 40),
  ]);

  @override
  Future<Result<DepositAddress>> reserve(DepositSource source) async => Ok(
    DepositAddress(
      source: source,
      depositId: 'dep_1',
      address: '0x5amp1eAddre55000000000000000000000000001',
      minimum: source.minimum,
      fee: '0.12',
      reservedUntil: DateTime.now().add(const Duration(minutes: 10)),
      etaSeconds: source.etaSeconds,
    ),
  );

  @override
  Future<Result<DepositStatus>> status(DepositAddress deposit) async => Ok(
    DepositStatus(
      stage: stage,
      received: '25.00',
      seenAt: DateTime(2026, 12, 19, 14, 2, 11),
      bridgingAt: stage == DepositStage.bridging ? DateTime(2026, 12, 19, 14, 2, 30) : null,
    ),
  );
}

class _People implements PeopleRepository {
  @override
  Future<Result<List<FliqPerson>>> recent() async => const Ok([FliqPerson(handle: 'ada', displayName: 'Ada Lovelace')]);
  @override
  Future<Result<List<FliqPerson>>> find(String query) => recent();
  @override
  Future<Result<FliqPerson>> lookup(String handle) async => const Ok(FliqPerson(handle: 'ada'));
}

class _NoRecipients implements RecipientsRepository {
  @override
  Future<Result<List<SavedBank>>> savedBanks() async => const Ok([]);
  @override
  Future<Result<List<Institution>>> institutions() async => const Ok([]);
  @override
  Future<Result<VerifiedAccount>> verify({required String bankCode, required String number}) async =>
      const Err(ServerFailure('Not found', status: 404));
  @override
  Future<Result<SavedBank>> save(VerifiedAccount account) async => const Err(OfflineFailure());
  @override
  Future<Result<void>> markOwn(String recipientId, {required bool own}) async => const Ok(null);
  @override
  Future<Result<void>> remove(String recipientId) async => const Ok(null);
}

class _NoPeople implements PeopleRepository {
  @override
  Future<Result<List<FliqPerson>>> recent() async => const Ok([]);
  @override
  Future<Result<List<FliqPerson>>> find(String query) => recent();
  @override
  Future<Result<FliqPerson>> lookup(String handle) async => const Err(OfflineFailure());
}

class _Devices implements DevicesRepository {
  @override
  Future<Result<DeviceKeyState>> startDeviceKey(String publicKeyHex, {required String idempotencyKey}) async =>
      const Ok(DeviceKeyState(id: 'sdk_1', state: 'active'));
  @override
  Future<Result<DeviceKeyState>> approveDeviceKey(String id, String stamp, {required String idempotencyKey}) async =>
      const Ok(DeviceKeyState(id: 'sdk_1', state: 'active'));
  @override
  Future<Result<List<DeviceSession>>> sessions() async => Ok([
    DeviceSession(
      id: 'fam_1',
      device: 'Android',
      current: true,
      createdAt: DateTime(2026, 12, 1),
      lastActiveAt: DateTime.now(),
    ),
    DeviceSession(
      id: 'fam_2',
      device: 'Chrome on Mac',
      current: false,
      createdAt: DateTime(2026, 11, 1),
      lastActiveAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ]);
  @override
  Future<Result<void>> signOut(String sessionId) async => const Ok(null);
}

class _SendKey implements DeviceSendKey {
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<String?> publicKeyHex() async => '02aa';
  @override
  Future<String> sign(String body, {required String reason}) async => '3045';
  @override
  Future<void> forget() async {}
}

DevicesCubit _devices() => DevicesCubit(
  signer: DeviceSendSigner(
    key: _SendKey(),
    memory: MemoryDeviceKeyMemory('02aa'),
    devices: _Devices(),
    stamper: _Stamper(),
  ),
  devices: _Devices(),
);

class _Limits implements LimitsRepository {
  const _Limits({this.pending = true});

  final bool pending;

  @override
  Future<Result<Limits>> limits() async => Ok(
    Limits(
      limitCents: 50000,
      spentCents: 12000,
      remainingCents: 38000,
      pending: pending ? PendingLimit(limitCents: 100000, effectiveAt: DateTime(2026, 12, 20, 9)) : null,
    ),
  );

  @override
  Future<Result<Limits>> setDailyLimit(int? cents) => limits();

  @override
  Future<Result<Limits>> cancelPending() => limits();
}

class _Recovery implements RecoveryRepository {
  const _Recovery();

  @override
  Future<Result<List<Passkey>>> passkeys() async => Ok([
    Passkey(
      id: 'pk_1',
      transports: const ['internal', 'hybrid'],
      createdAt: DateTime(2026, 12, 3),
      lastUsedAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ]);
}

class _Recipients implements RecipientsRepository {
  @override
  Future<Result<List<SavedBank>>> savedBanks() async => const Ok(_banks);
  @override
  Future<Result<List<Institution>>> institutions() async => const Ok([]);
  @override
  Future<Result<VerifiedAccount>> verify({required String bankCode, required String number}) async =>
      const Err(ServerFailure('Not found', status: 404));
  @override
  Future<Result<SavedBank>> save(VerifiedAccount account) async => Ok(_banks.last);
  @override
  Future<Result<void>> markOwn(String recipientId, {required bool own}) async => const Ok(null);
  @override
  Future<Result<void>> remove(String recipientId) async => const Ok(null);
}

class _CashOuts implements CashOutRepository {
  _CashOuts({this.stage = CashOutStage.settled});

  final CashOutStage stage;

  @override
  Future<Result<CashOutRate>> rate(PayoutCountry country) async =>
      const Ok(CashOutRate(currency: 'NGN', perDollarE4: 14977160));
  @override
  Future<Result<CashOutQuote>> draft({
    required String recipientId,
    required String usd,
    required String idempotencyKey,
  }) async => const Ok(
    CashOutQuote(
      sendId: 'sos_1',
      cashOutId: 'coo_1',
      toName: 'TUNDE BELLO',
      usdCents: 2000,
      feeCents: 10,
      receiveHundredths: 2995432,
      currency: 'NGN',
      approval: Approval(body: '{}', rpId: 'fliq.cash', credentialIds: []),
    ),
  );
  @override
  Future<Result<Approval>> renew(String sendId) async =>
      const Ok(Approval(body: '{}', rpId: 'fliq.cash', credentialIds: []));
  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof, {required String idempotencyKey}) async =>
      const Ok(DollarSendState.sending);
  @override
  Future<Result<CashOut>> cashOut(String cashOutId) async =>
      Ok(CashOut(id: cashOutId, stage: stage, reference: stage == CashOutStage.settled ? '000013261219093512' : null));
}

class _WalletBook implements WalletBookRepository {
  @override
  Future<Result<List<SavedWallet>>> saved() async => const Ok(_savedWallets);
  @override
  Future<Result<SavedWallet>> save({
    required String label,
    required WalletChain chain,
    required String address,
  }) async => Ok(SavedWallet(walletId: 'w9', label: label, chain: chain.code, address: address));
  @override
  Future<Result<WalletSendProgress>> progress(String sendId) async =>
      const Ok(WalletSendProgress(state: 'confirmed', signature: '5xY'));
  @override
  Future<Result<String>> crossing(String crossingId) async => const Ok('delivered');
}

const _savedWallets = [
  SavedWallet(
    walletId: 'w1',
    label: 'My Binance',
    chain: 'solana',
    address: '7xKXtg2CW87d97TXJSDpbD5jBkheTqA83TZRuJosgAsU',
  ),
  SavedWallet(
    walletId: 'w2',
    label: 'Base wallet',
    chain: 'base',
    address: '0x52908400098527886E0F7030069857D2E4169EE7',
  ),
];

class _PayoutAccounts implements PayoutAccountsRepository {
  @override
  Future<Result<List<Institution>>> institutions(PayoutCountry country) async => const Ok([
    Institution(code: '999992', name: 'OPay', logoKey: 'opay'),
    Institution(code: '090405', name: 'Moniepoint', logoKey: 'moniepoint'),
    Institution(code: '100033', name: 'PalmPay', logoKey: 'palmpay'),
    Institution(code: '058', name: 'GTBank', logoKey: 'gtbank'),
    Institution(code: '044', name: 'Access Bank', logoKey: 'access-bank'),
    Institution(code: 'mpesa', name: 'M-Pesa', logoKey: 'mpesa', isMobileMoney: true),
  ]);
  @override
  Future<Result<VerifiedAccount>> verify(
    PayoutCountry country, {
    required String bankCode,
    required String number,
  }) async {
    const names = {
      '999992': 'OPay',
      '090405': 'Moniepoint',
      '100033': 'PalmPay',
      '058': 'GTBank',
      '044': 'Access Bank',
    };
    return Ok(
      VerifiedAccount(
        bankCode: bankCode,
        number: number,
        accountName: 'TUNDE BELLO',
        bankName: names[bankCode] ?? 'GTBank',
      ),
    );
  }

  @override
  Future<Result<SavedBank>> save(PayoutCountry country, VerifiedAccount account) async => Ok(_banks.last);
}

const _user = User(id: 'u1', fliqName: 'sample', displayName: 'Sample User');

class _OnboardNames implements NamesRepository {
  _OnboardNames({this.taken = const {}, this.slow = false});

  final Set<String> taken;
  final bool slow;

  @override
  Future<Result<bool>> isAvailable(FliqName name) async => Ok(!taken.contains(name.value));
  @override
  Future<Result<NameClaim>> claim(FliqName name, {required String idempotencyKey}) async {
    if (slow) await Completer<void>().future;
    return Ok(NameClaimed(User(id: 'u2', fliqName: '${name.value}.fliq.near')));
  }

  @override
  Future<Result<User>> saveProfile({String? displayName, String? occupation}) async => const Ok(_user);
}

class _FoundFinder extends BankFinder {
  _FoundFinder() : super(_Recipients());

  @override
  Future<VerifiedAccount?> find(String number, {List<String> savedCodes = const []}) async =>
      VerifiedAccount(bankCode: '058', number: number, accountName: 'ADA OBI', bankName: 'GTBank', logoKey: 'gtbank');
}

class _Biometrics implements Biometrics {
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<bool> canAuthenticate() async => true;
  @override
  Future<BiometricKind> kind() async => BiometricKind.fingerprint;
  @override
  Future<bool> authenticate(String reason, {required bool allowDeviceCredential}) async => false;
}

AppLockCubit _lock(Map<String, String> saved) => AppLockCubit(
  biometrics: _Biometrics(),
  store: MemoryLockStore(saved),
  hasher: const PasscodeHasher(rounds: 10, background: false),
);

final _out = Platform.environment['SHOTS_DIR'] ?? '/private/tmp/claude-501/s/256165601475/scratchpad/flutter-shots';
final _step = Platform.environment['SHOTS_STEP'] ?? 'shot';

/// SHOTS_THEME=light renders the light appearance; anything else renders dark.
final _light = Platform.environment['SHOTS_THEME'] == 'light';

AppearanceCubit _appearance() {
  final cubit = AppearanceCubit(MemoryAppearanceStore());
  unawaited(cubit.choose(_light ? Appearance.light : Appearance.dark));
  return cubit;
}

final _fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';

final _now = DateTime(2026, 12, 12, 10, 30);

final _items = [
  ActivityItem(
    id: 'a1',
    kind: ActivityKind.transferIn,
    status: 'received',
    at: _now.subtract(const Duration(minutes: 20)),
    partyName: 'Ada Lovelace',
    nearAccount: 'ada.fliq.near',
    usd: '25.00',
  ),
  ActivityItem(
    id: 'a2',
    kind: ActivityKind.payout,
    status: 'paid',
    at: _now.subtract(const Duration(hours: 3)),
    partyName: 'TUNDE BELLO',
    institution: '058',
    last4: '1234',
    usd: '40.00',
    localAmount: '60800.00',
    localCurrency: 'NGN',
    provider: 'paycrest',
    seconds: 12,
  ),
  ActivityItem(
    id: 'a3',
    kind: ActivityKind.transferOut,
    status: 'sent',
    at: _now.subtract(const Duration(days: 1)),
    partyName: 'Kemi Ade',
    nearAccount: 'kemi.fliq.near',
    usd: '12.50',
  ),
  ActivityItem(
    id: 'a4',
    kind: ActivityKind.deposit,
    status: 'received',
    at: _now.subtract(const Duration(days: 2)),
    partyName: 'Received from Solana',
    token: '100 USDC',
    usd: '100.00',
    seconds: 31,
  ),
];

const _banks = [
  SavedBank(
    recipientId: 'r1',
    accountName: 'SAMPLE USER',
    bankCode: '999992',
    bankName: 'OPay',
    last4: '0001',
    logoKey: 'opay',
    isOwn: true,
  ),
  SavedBank(
    recipientId: 'r2',
    accountName: 'TUNDE BELLO',
    bankCode: '058',
    bankName: 'GTBank',
    last4: '1234',
    logoKey: 'gtbank',
  ),
];

const _person = PersonPayee(handle: 'ada', displayName: 'Ada Lovelace');
const _bankPayee = BankPayee(
  recipientId: 'r2',
  accountName: 'Tunde Bello',
  bankName: 'GTBank',
  last4: '1234',
  logoKey: 'gtbank',
);

PaymentRequest _request(
  RequestState state, {
  String amount = '25',
  String note = 'Dinner on Friday',
  int daysAgo = 0,
}) => PaymentRequest(
  requestId: 'req_${state.name}_$amount',
  code: 'ab12',
  link: 'https://fliq.cash/pay/ada/ab12',
  amount: amount,
  note: note,
  state: state,
  createdAt: _now.subtract(Duration(days: daysAgo)),
  paid: state == RequestState.paid
      ? RequestPayment(paidAt: _now, payer: 'tunde.fliq.near', token: 'USDC', chain: 'base', landed: amount)
      : null,
);

class _Requests implements RequestRepository {
  @override
  Future<Result<PaymentRequest>> create({
    required int cents,
    required String note,
    required String idempotencyKey,
  }) async => Ok(_request(RequestState.open));
  @override
  Future<Result<List<PaymentRequest>>> list() async => Ok([
    _request(RequestState.open),
    _request(RequestState.open, amount: '40', note: '', daysAgo: 1),
    _request(RequestState.paid, amount: '12.5', note: 'Cinema', daysAgo: 3),
    _request(RequestState.cancelled, amount: '100', note: 'Rent share', daysAgo: 6),
  ]);
  @override
  Future<Result<PaymentRequest>> request(String requestId) async => Ok(_request(RequestState.open));
  @override
  Future<Result<PaymentRequest>> cancel(String requestId) async => Ok(_request(RequestState.cancelled));
  @override
  Future<Result<PublicRequest>> public(PayLink link) async =>
      const Ok(PublicRequest(nearAccount: 'ada.fliq.near', amount: '25', note: '', state: 'open'));
}


class _Referrals implements ReferralRepository {
  @override
  Future<Result<ReferralOverview>> overview() async => Ok(
    ReferralOverview.fromJson({
      'enabled': true,
      'code': 'sample',
      'link': 'https://fliq.cash/i/sample',
      'qualify_usd': '5.00',
      'window_days': 14,
      'invited': 2,
      'qualified': 1,
      'inviter_points': 100,
      'friend_points': 50,
      'points': 100,
      'this_month_points': 100,
      'total_points': 150,
      'can_set_inviter': true,
      'friends': [
        {
          'name': 'ada',
          'display_name': 'Ada Obi',
          'status': 'paid',
          'joined_at': '2026-12-20T09:12:00Z',
          'earned_usd': '0.00',
          'points': 100,
        },
        {
          'name': 'femi',
          'display_name': 'Femi Ajayi',
          'status': 'joined',
          'joined_at': '2026-12-22T18:40:00Z',
          'earned_usd': '0.00',
          'points': 0,
        },
      ],
    }),
  );

  @override
  Future<Result<ReferralJoined>> lookup(String code) async => const Err(OfflineFailure());

  @override
  Future<Result<ReferralJoined>> setInviter(String code) async => const Err(OfflineFailure());
}

class _Profile implements ProfileRepository {
  @override
  Future<Result<User>> removePhoto() async => const Ok(_user);
  @override
  Future<Result<NotificationSettings>> notificationSettings() async => Ok(
    NotificationSettings.newUser.turned(Notice.rateAlert, true).withRate(1460, 'NGN'),
  );
  @override
  Future<Result<NotificationSettings>> saveNotificationSettings(NotificationSettings settings) async => Ok(settings);
  @override
  Future<Result<LiveRate>> rate(String currency) async => const Ok(
    LiveRate(currency: 'NGN', rate: 1452.3, beforeFees: 1468.1, provider: 'paycrest', official: 1471.25, p2p: 1489.5, change24h: 0.0042),
  );
}

Future<void> _loadFonts() async {
  // The app's own font, as on a phone.
  final inter = FontLoader('Inter');
  for (final weight in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(File('assets/fonts/Inter-$weight.ttf').readAsBytes().then(ByteData.sublistView));
  }
  await inter.load();
  for (final family in ['Roboto', 'FlutterTest']) {
    final roboto = FontLoader(family);
    for (final weight in ['Light', 'Regular', 'Medium', 'Bold']) {
      roboto.addFont(File('$_fonts/Roboto-$weight.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await roboto.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(File('$_fonts/MaterialIcons-Regular.otf').readAsBytes().then(ByteData.sublistView));
  await icons.load();
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget screen, {
  List<BlocProvider> providers = const [],
  Future<void> Function()? drive,
  Future<void> Function()? act,
  Duration settle = const Duration(milliseconds: 600),
}) async {
  final boundary = GlobalKey();
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  final session = SessionCubit(_Auth());
  await tester.runAsync(() async {
    await session.start();
    await drive?.call();
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundary,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SessionCubit>.value(value: session),
          BlocProvider<AppearanceCubit>.value(value: _appearance()),
          ...providers,
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _light ? AppTheme.light : AppTheme.dark,
          home: screen,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pump(const Duration(milliseconds: 400));
  if (act != null) {
    await act();
    await _frames(tester, settle);
  }
  await tester.runAsync(() async {
    final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/$_step-$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

Future<void> _frames(WidgetTester tester, Duration total) async {
  for (var elapsed = Duration.zero; elapsed < total; elapsed += const Duration(milliseconds: 16)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

PayCubit _pay(Payee payee) =>
    PayCubit(payee: payee, sends: _Sends(), balances: _Balances(), signer: PasskeySendSigner(_Stamper()));

ActivityCubit _activity() => ActivityCubit(_Activity());

void main() {
  setUpAll(_loadFonts);

  testWidgets('welcome', (tester) async {
    await _shot(
      tester,
      'welcome',
      const WelcomeScreen(playsVideo: false),
      providers: [
        BlocProvider<WelcomeCubit>(
          create: (_) => WelcomeCubit(
            auth: _Auth(),
            passkeys: _Passkeys(),
            memory: MemoryPasskeyMemory(),
            google: _Google(),
            googleKey: _GoogleKey(),
            googleMemory: MemoryGoogleAccountMemory(),
          ),
        ),
      ],
    );
  });

  Future<void> onboard(
    WidgetTester tester,
    String name, {
    _OnboardNames? names,
    Future<void> Function()? after,
    Duration settle = const Duration(milliseconds: 600),
    Duration capture = const Duration(milliseconds: 600),
  }) async {
    final claim = ClaimNameCubit(names ?? _OnboardNames(), checkDelay: Duration.zero, pendingDelay: Duration.zero);
    await _shot(
      tester,
      name,
      ClaimNameScreen(
        invite: () => InviteCodeCubit(_Referrals(), checkDelay: Duration.zero),
        ownAccount: () => OwnAccountCubit(recipients: _Recipients(), finder: _FoundFinder()),
      ),
      providers: [BlocProvider<ClaimNameCubit>.value(value: claim)],
      settle: capture,
      act: () async {
        await tester.enterText(find.byType(TextField), 'kemi');
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await _frames(tester, settle);
        await after?.call();
      },
    );
  }

  Future<void> tapText(WidgetTester tester, String text, {Duration then = const Duration(milliseconds: 600)}) async {
    await tester.tap(find.text(text).last);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await _frames(tester, then);
  }

  testWidgets('claim-name', (tester) => onboard(tester, 'claim-name'));

  testWidgets(
    'claim-name-tint-mid',
    (tester) => onboard(tester, 'claim-name-tint-mid', settle: const Duration(milliseconds: 110)),
  );

  testWidgets(
    'claim-name-taken',
    (tester) => onboard(tester, 'claim-name-taken', names: _OnboardNames(taken: {'kemi', 'kemi-pay'})),
  );

  testWidgets(
    'claim-name-claiming',
    (tester) => onboard(
      tester,
      'claim-name-claiming',
      names: _OnboardNames(slow: true),
      after: () => tapText(tester, 'Continue', then: const Duration(milliseconds: 300)),
    ),
  );

  testWidgets(
    'profile-push-mid',
    (tester) => onboard(
      tester,
      'profile-push-mid',
      capture: const Duration(milliseconds: 16),
      after: () => tapText(tester, 'Continue', then: const Duration(milliseconds: 150)),
    ),
  );

  testWidgets('invite-step', (tester) => onboard(tester, 'invite-step', after: () => tapText(tester, 'Continue')));

  testWidgets(
    'profile',
    (tester) => onboard(
      tester,
      'profile',
      after: () async {
        await tapText(tester, 'Continue');
        await tapText(tester, 'Skip');
      },
    ),
  );

  testWidgets(
    'own-account',
    (tester) => onboard(
      tester,
      'own-account',
      after: () async {
        await tapText(tester, 'Continue');
        await tapText(tester, 'Skip');
        await tapText(tester, 'Continue');
        await tester.enterText(find.byType(TextField).last, '0123456789');
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await _frames(tester, const Duration(milliseconds: 400));
      },
    ),
  );

  Future<void> root(
    WidgetTester tester,
    String name, {
    RootTab tab = RootTab.home,
    EarnOverview? earn,
    bool empty = false,
    bool recipients = false,
    FlightCubit? flight,
    Future<void> Function()? act,
    bool verify = false,
  }) async {
    final home = HomeCubit(_Balances());
    final kyc = KycCubit(_TopUps(needsIdentity: verify));
    final activity = empty ? ActivityCubit(_EmptyActivity()) : _activity();
    final earnCubit = EarnCubit(
      earn: FakeEarn(overview: earn),
      balances: FakeBalances(),
    );
    final invite = InviteCubit(_Referrals());
    final saved = empty
        ? RecipientsCubit(recipients: _NoRecipients(), people: _NoPeople())
        : RecipientsCubit(recipients: _Recipients(), people: _People());
    await _shot(
      tester,
      name,
      RootScreen(initial: tab, recipientsOpen: ValueNotifier(recipients)),
      providers: [
        BlocProvider<HomeCubit>.value(value: home),
        BlocProvider<ActivityCubit>.value(value: activity),
        BlocProvider<EarnCubit>.value(value: earnCubit),
        BlocProvider<InviteCubit>.value(value: invite),
        BlocProvider<RecipientsCubit>.value(value: saved),
        BlocProvider<KycCubit>.value(value: kyc),
        if (flight != null) BlocProvider<FlightCubit>.value(value: flight),
      ],
      drive: () => Future.wait([
        kyc.load(),
        home.refresh(),
        activity.refresh(),
        earnCubit.load(),
        invite.load(),
        saved.load(),
        CoinImages.ensure(),
      ]),
      act: act ?? () async {},
      settle: const Duration(milliseconds: 2400),
    );
  }

  testWidgets('home', (tester) => root(tester, 'home'));

  testWidgets('home-empty', (tester) => root(tester, 'home-empty', empty: true));

  testWidgets('home-verify', (tester) => root(tester, 'home-verify', verify: true));

  testWidgets('recipients', (tester) => root(tester, 'recipients', recipients: true));

  testWidgets('recipients-empty', (tester) => root(tester, 'recipients-empty', empty: true, recipients: true));

  testWidgets(
    'recipients-search',
    (tester) => root(
      tester,
      'recipients-search',
      recipients: true,
      act: () async {
        await tester.tap(find.bySemanticsLabel('Search recipients'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.enterText(find.byType(TextField).last, 'tunde');
        await tester.pump(const Duration(milliseconds: 300));
      },
    ),
  );

  testWidgets('invite-tab', (tester) => root(tester, 'invite-tab', tab: RootTab.invite));

  FlightTrip sending() => FlightTrip(
    to: 'Tunde Bello',
    amount: '₦29,954',
    dollars: 20,
    arriving: 29954,
    symbol: '₦',
    decimals: 0,
    coin: naira,
    place: const FlightPlace(name: 'GTBank', logoKey: 'gtbank', holder: 'Tunde Bello', detail: '•••• 1234'),
    key: 'coo_1',
  );

  for (final (name, sent) in [('home-sending', false), ('home-sent', true)]) {
    testWidgets(name, (tester) async {
      final flight = FlightCubit(_CashOuts(stage: CashOutStage.settled));
      final trip = sending();
      await tester.runAsync(() async {
        flight.begin(trip, animated: false);
        await flight.accept(trip.id, key: 'coo_1');
        if (sent) await flight.finish(trip.id, FlightOutcome.sent);
      });
      await root(tester, name, flight: flight);
      await flight.close();
    });
  }

  testWidgets('send-flight', (tester) async {
    // Four seconds in: the coins over the card, dropping in.
    final flight = FlightCubit(
      _CashOuts(stage: CashOutStage.settled),
      clock: () => DateTime.now().subtract(const Duration(milliseconds: 4000)),
    );
    await tester.runAsync(CoinImages.ensure);
    flight.begin(sending());
    await _shot(
      tester,
      'send-flight',
      const FlightLayer(child: Scaffold()),
      providers: [BlocProvider<FlightCubit>.value(value: flight)],
    );
    await flight.close();
  });

  testWidgets('earn', (tester) => root(tester, 'earn', tab: RootTab.earn));

  testWidgets(
    'earn-empty',
    (tester) => root(tester, 'earn-empty', tab: RootTab.earn, earn: sampleOverview(empty: true)),
  );

  testWidgets(
    'earn-not-open',
    (tester) => root(tester, 'earn-not-open', tab: RootTab.earn, earn: sampleOverview(enabled: false, empty: true)),
  );

  Future<void> earnMove(
    WidgetTester tester,
    String name, {
    EarnDirection direction = EarnDirection.into,
    List<String> keys = const ['5'],
    bool all = false,
    bool slide = false,
  }) async {
    final move = EarnMoveCubit(
      product: kamino,
      direction: direction,
      choices: direction == EarnDirection.into ? const [kamino, jupiter] : const [kamino],
      availableCents: 5000,
      earn: FakeEarn(),
      balances: FakeBalances(),
      signer: PasskeySendSigner(_Stamper()),
      pollInterval: Duration.zero,
    );
    await _shot(
      tester,
      name,
      Builder(
        builder: (context) => ColoredBox(
          color: Colors.black26,
          child: Padding(
            padding: const EdgeInsets.only(top: 60),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              child: Material(
                color: context.colors.sheet,
                child: SafeArea(top: false, child: EarnMoveScreen(onClose: () {})),
              ),
            ),
          ),
        ),
      ),
      providers: [BlocProvider<EarnMoveCubit>.value(value: move)],
      drive: () async {
        await CoinImages.ensure();
        for (final key in keys) {
          move.type(key);
        }
        if (all) move.useAll();
        if (slide) await move.move();
      },
      settle: const Duration(milliseconds: 1600),
      act: () async {},
    );
  }

  testWidgets('earn-move', (tester) => earnMove(tester, 'earn-move', keys: const []));
  testWidgets('earn-move-amount', (tester) => earnMove(tester, 'earn-move-amount'));
  testWidgets(
    'earn-withdraw',
    (tester) => earnMove(tester, 'earn-withdraw', direction: EarnDirection.out, keys: const [], all: true),
  );
  testWidgets('earn-done', (tester) => earnMove(tester, 'earn-done', slide: true));

  for (final (index, name) in [(1, 'home-get-paid'), (2, 'home-earn-card'), (3, 'home-invite-card'), (4, 'home-month')]) {
    testWidgets(name, (tester) async {
      await root(
        tester,
        name,
        act: () async {
          for (var i = 0; i < index; i++) {
            await tester.timedDrag(find.byType(PageView), const Offset(-300, 0), const Duration(milliseconds: 400));
            for (var frame = 0; frame < 50; frame++) {
              await tester.pump(const Duration(milliseconds: 16));
            }
          }
        },
      );
    });
  }

  testWidgets('send', (tester) async {
    final send = SendCubit(
      recipients: _Recipients(),
      people: _People(),
      finder: BankFinder(_Recipients()),
      wallets: _WalletBook(),
      debounce: Duration.zero,
    );
    await _shot(
      tester,
      'send',
      const SendScreen(),
      providers: [BlocProvider<SendCubit>.value(value: send)],
      drive: send.load,
    );
  });

  testWidgets('send-search', (tester) async {
    final send = SendCubit(
      recipients: _Recipients(),
      people: _People(),
      finder: BankFinder(_Recipients()),
      wallets: _WalletBook(),
      debounce: Duration.zero,
    );
    await _shot(
      tester,
      'send-search',
      const SendScreen(),
      providers: [BlocProvider<SendCubit>.value(value: send)],
      drive: () async {
        await send.load();
        await send.queryChanged('a');
      },
    );
  });

  testWidgets('pay', (tester) async {
    final pay = _pay(_bankPayee);
    await _shot(
      tester,
      'pay',
      const PayScreen(),
      providers: [BlocProvider<PayCubit>.value(value: pay)],
      drive: () async {
        await pay.loadBalance();
        pay.amountChanged('20');
      },
    );
  });

  testWidgets('pay-review', (tester) async {
    final pay = _pay(_bankPayee);
    await _shot(
      tester,
      'pay-review',
      const PayScreen(),
      providers: [BlocProvider<PayCubit>.value(value: pay)],
      drive: () async {
        await pay.loadBalance();
        pay.amountChanged('20');
        await pay.review();
      },
    );
  });

  testWidgets('pay-done', (tester) async {
    final pay = _pay(_person);
    await _shot(
      tester,
      'pay-done',
      const PayScreen(),
      providers: [BlocProvider<PayCubit>.value(value: pay)],
      drive: () async {
        await pay.loadBalance();
        pay.amountChanged('20');
        await pay.review();
        await pay.approve();
      },
    );
  });

  for (final (name, steps, stage) in [
    ('cash-out', 1, CashOutStage.settled),
    ('cash-out-confirm', 2, CashOutStage.settled),
    ('cash-out-moving', 3, CashOutStage.payingOut),
    ('cash-out-paid', 4, CashOutStage.settled),
    ('cash-out-refunded', 4, CashOutStage.refunded),
  ]) {
    testWidgets(name, (tester) async {
      final cash = CashOutCubit(
        payee: _bankPayee,
        cashOuts: _CashOuts(stage: stage),
        balances: _Balances(),
        signer: PasskeySendSigner(_Stamper()),
        tickEvery: const Duration(hours: 1),
        pollEvery: const Duration(hours: 1),
      );
      await _shot(
        tester,
        name,
        const CashOutScreen(),
        providers: [BlocProvider<CashOutCubit>.value(value: cash)],
        drive: () async {
          await cash.load();
          cash.type('20');
          if (steps > 1) await cash.quote();
          if (steps > 2) await cash.send();
          if (steps > 3) await cash.poll();
        },
      );
      await cash.close();
    });
  }

  Future<AccountEntryCubit> entry({String? number, PayoutCountry country = PayoutCountry.ng}) async {
    final cubit = AccountEntryCubit(_PayoutAccounts(), country: country, pause: Duration.zero, grace: Duration.zero);
    await cubit.load();
    if (number != null) await cubit.numberChanged(number);
    return cubit;
  }

  for (final (name, number) in [('add-account', null), ('add-account-found', '8031234567')]) {
    testWidgets(name, (tester) async {
      late AccountEntryCubit cubit;
      await _shot(
        tester,
        name,
        Builder(
          builder: (_) => BlocProvider.value(value: cubit, child: const AddAccountScreen()),
        ),
        drive: () async => cubit = await entry(number: number),
      );
    });
  }

  testWidgets('recipient-currency', (tester) => _shot(tester, 'recipient-currency', const RecipientCurrencyScreen()));

  testWidgets(
    'recipient-method',
    (tester) => _shot(tester, 'recipient-method', const SendMethodScreen(country: PayoutCountry.ke)),
  );

  for (final (name, number) in [('recipient-form', null), ('recipient-form-found', '0123456789')]) {
    testWidgets(name, (tester) async {
      late AccountEntryCubit cubit;
      await _shot(
        tester,
        name,
        Builder(
          builder: (_) => BlocProvider.value(
            value: cubit,
            child: const RecipientFormScreen(country: PayoutCountry.ng, method: SendMethod.bank),
          ),
        ),
        drive: () async => cubit = await entry(number: number),
      );
    });
  }

  WalletSendCubit walletSend({String address = ''}) => WalletSendCubit(
    sends: _Sends(),
    wallets: _WalletBook(),
    balances: _Balances(),
    signer: PasskeySendSigner(_Stamper()),
    address: address,
    pollEvery: Duration.zero,
  );

  for (final (name, address, amount, send) in [
    ('wallet-send', '', null, false),
    ('wallet-send-evm', '0x52908400098527886E0F7030069857D2E4169EE7', null, false),
    ('wallet-send-amount', '7xKXtg2CW87d97TXJSDpbD5jBkheTqA83TZRuJosgAsU', '25', false),
    ('wallet-send-done', '7xKXtg2CW87d97TXJSDpbD5jBkheTqA83TZRuJosgAsU', '25', true),
  ]) {
    testWidgets(name, (tester) async {
      final cubit = walletSend();
      await _shot(
        tester,
        name,
        BlocProvider.value(value: cubit, child: const WalletSendScreen()),
        drive: () async {
          await cubit.load();
          if (address.isNotEmpty) cubit.addressChanged(address);
          if (amount != null) {
            cubit
              ..toAmount()
              ..type(amount);
          }
          if (send) await cubit.send();
        },
        settle: const Duration(seconds: 2),
        act: send ? () async {} : null,
      );
      await cubit.close();
    });
  }

  testWidgets('person', (tester) async {
    final activity = _activity();
    final pay = _pay(_person);
    await _shot(
      tester,
      'person',
      const PersonScreen(person: _person),
      providers: [
        BlocProvider<ActivityCubit>.value(value: activity),
        BlocProvider<PayCubit>.value(value: pay),
      ],
      drive: () => Future.wait([activity.refresh(), pay.loadBalance()]),
    );
    await pay.close();
  });

  for (final choice in MoneyChoice.values) {
    testWidgets('money-choice-${choice.name}', (tester) async {
      final send = SendCubit(
        recipients: _Recipients(),
        people: _People(),
        finder: _FoundFinder(),
        debounce: Duration.zero,
      );
      await _shot(
        tester,
        'money-choice-${choice.name}',
        Scaffold(
          backgroundColor: _light ? Colors.black26 : Colors.black,
          body: Align(alignment: Alignment.bottomCenter, child: MoneyChoiceCard(choice: choice)),
        ),
        providers: [BlocProvider<SendCubit>.value(value: send)],
        drive: send.load,
      );
    });
  }

  for (final (name, typed) in [('number', '0123456789'), ('part', '01234'), ('person', '@ada')]) {
    testWidgets('money-choice-paste-$name', (tester) async {
      final send = SendCubit(
        recipients: _Recipients(),
        people: _People(),
        finder: _FoundFinder(),
        debounce: Duration.zero,
      );
      await _shot(
        tester,
        'money-choice-paste-$name',
        Scaffold(
          backgroundColor: _light ? Colors.black26 : Colors.black,
          body: const Align(alignment: Alignment.bottomCenter, child: MoneyChoiceCard(choice: MoneyChoice.paste)),
        ),
        providers: [BlocProvider<SendCubit>.value(value: send)],
        drive: send.load,
        act: () async {
          await tester.enterText(find.byKey(const ValueKey('send.box')), typed);
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await tester.pump();
        },
      );
    });
  }

  testWidgets('add-money', (tester) async {
    final add = AddMoneyCubit(_TopUps(), recipients: _Recipients(), balances: _Balances())..amountChanged('5000');
    await _shot(
      tester,
      'add-money',
      const AddMoneyScreen(),
      providers: [BlocProvider<AddMoneyCubit>.value(value: add)],
      drive: add.load,
    );
  });

  testWidgets('add-money-no-bank', (tester) async {
    final add = AddMoneyCubit(_TopUps(needsIdentity: true))..amountChanged('1000');
    await _shot(
      tester,
      'add-money-no-bank',
      const AddMoneyScreen(),
      providers: [BlocProvider<AddMoneyCubit>.value(value: add)],
      drive: add.load,
    );
  });

  for (final (name, state, sent) in [
    ('paying', TopUpState.created, false),
    ('paying-sent', TopUpState.created, true),
    ('paying-received', TopUpState.paidIn, false),
  ]) {
    testWidgets('add-money-$name', (tester) async {
      final add = AddMoneyCubit(_TopUpIn(state), recipients: _Recipients(), pollEvery: const Duration(days: 1))
        ..amountChanged('5000');
      await _shot(
        tester,
        'add-money-$name',
        const AddMoneyScreen(),
        providers: [BlocProvider<AddMoneyCubit>.value(value: add)],
        drive: () async {
          await add.load();
          add.identitySaved('Sample User');
          await add.start();
        },
        act: sent
            ? () async {
                await tester.tap(find.text("I've sent it"));
                await tester.pump();
              }
            : null,
      );
      await tester.pumpWidget(const SizedBox());
      await add.close();
    });
  }

  for (final state in [TopUpState.delivered, TopUpState.refunded, TopUpState.expired]) {
    testWidgets('add-money-${state.name}', (tester) async {
      final add = AddMoneyCubit(_TopUpIn(state), recipients: _Recipients(), pollEvery: const Duration(days: 1))
        ..amountChanged('5000');
      await _shot(
        tester,
        'add-money-${state.name}',
        const AddMoneyScreen(),
        providers: [BlocProvider<AddMoneyCubit>.value(value: add)],
        drive: () async {
          await add.load();
          await add.start();
          await add.check();
        },
      );
      await add.close();
    });
  }

  testWidgets('add-money-identity', (tester) async {
    final add = AddMoneyCubit(_TopUps(needsIdentity: true), recipients: _Recipients())..amountChanged('5000');
    await _shot(
      tester,
      'add-money-identity',
      const AddMoneyScreen(),
      providers: [BlocProvider<AddMoneyCubit>.value(value: add)],
      drive: () async {
        await add.load();
        add.identitySaved('');
        await add.start();
      },
    );
  });

  for (final step in ['about', 'check']) {
    testWidgets('verify-identity-$step', (tester) async {
      await _shot(
        tester,
        'verify-identity-$step',
        Scaffold(
          backgroundColor: _light ? Colors.black26 : Colors.black,
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => VerifyIdentitySheet.show(context, save: (_) async => const Ok(null), onSaved: (_) {}),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        act: () async {
          await tester.tap(find.text('open'));
          await _frames(tester, const Duration(milliseconds: 500));
          if (step == 'check') {
            await tester.enterText(find.byType(TextField).at(0), 'Sample');
            await tester.enterText(find.byType(TextField).at(1), 'User');
            await tester.enterText(find.byKey(const ValueKey('identity.number')), '00000000001');
            await tester.pump();
            await tester.tap(find.text('Continue'));
          }
        },
      );
    });
  }

  testWidgets('own-bank', (tester) async {
    await _shot(
      tester,
      'own-bank',
      Scaffold(
        backgroundColor: _light ? Colors.black26 : Colors.black,
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => OwnBankSheet.show(
                context,
                cubit: () => OwnAccountCubit(recipients: _Recipients(), finder: _FoundFinder()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      act: () async {
        await tester.tap(find.text('open'));
        await _frames(tester, const Duration(milliseconds: 500));
        await tester.enterText(find.byType(TextField), '0123456789');
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      },
    );
  });

  testWidgets('fliq-name', (tester) async {
    await _shot(tester, 'fliq-name', const FliqNameScreen());
  });

  testWidgets('receive', (tester) async {
    final receive = ReceiveCubit(_Wallets(), _Deposits(), pollEvery: const Duration(hours: 1));
    await _shot(
      tester,
      'receive',
      const ReceiveScreen(),
      providers: [BlocProvider<ReceiveCubit>.value(value: receive)],
      drive: receive.load,
    );
    await receive.close();
  });

  testWidgets('receive-base', (tester) async {
    final receive = ReceiveCubit(_Wallets(), _Deposits(), pollEvery: const Duration(hours: 1));
    await _shot(
      tester,
      'receive-base',
      const ReceiveScreen(),
      providers: [BlocProvider<ReceiveCubit>.value(value: receive)],
      drive: () async {
        await receive.load();
        await receive.pick(_Deposits.base);
      },
    );
    await receive.close();
  });

  for (final stage in [DepositStage.bridging, DepositStage.refunded]) {
    testWidgets('receive-${stage.name}', (tester) async {
      final receive = ReceiveCubit(_Wallets(), _Deposits(stage: stage), pollEvery: const Duration(hours: 1));
      await _shot(
        tester,
        'receive-${stage.name}',
        const ReceiveScreen(),
        providers: [BlocProvider<ReceiveCubit>.value(value: receive)],
        drive: () async {
          await receive.load();
          await receive.pick(_Deposits.base);
          await receive.tick();
        },
      );
      await tester.pumpWidget(const SizedBox());
      await receive.close();
    });
  }

  testWidgets('activity', (tester) async {
    final activity = _activity();
    await _shot(
      tester,
      'activity',
      const ActivityScreen(),
      providers: [BlocProvider<ActivityCubit>.value(value: activity)],
      drive: activity.refresh,
    );
  });

  testWidgets('activity-detail', (tester) async {
    if (!getIt.isRegistered<ActivityDetailCubit>()) getIt.registerFactory(() => ActivityDetailCubit(_CashOuts()));
    final activity = _activity();
    await _shot(
      tester,
      'activity-detail',
      const ActivityScreen(),
      providers: [BlocProvider<ActivityCubit>.value(value: activity)],
      drive: activity.refresh,
      act: () async {
        await tester.tap(find.text('TUNDE BELLO'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      },
    );
  });

  testWidgets('receipt', (tester) async {
    final line = ActivityLine.of(_items[1], bankReference: '000013261219093512');
    await _shot(
      tester,
      'receipt',
      SingleChildScrollView(
        child: FittedBox(
          child: ReceiptPage(document: ReceiptDocument.of(line), issued: _now),
        ),
      ),
    );
  });

  for (final (name, scrolled) in [('settings', false), ('settings-bottom', true)]) {
    testWidgets(name, (tester) async {
      final settings = SettingsCubit(recipients: _Recipients(), finder: BankFinder(_Recipients()));
      final backup = BackupCubit(const _Recovery());
      final limit = DailyLimitCubit(limits: const _Limits(), biometrics: _Biometrics());
      final devices = _devices();
      final invite = InviteCubit(_Referrals());
      await _shot(
        tester,
        name,
        const SettingsScreen(),
        providers: [
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<BackupCubit>.value(value: backup),
          BlocProvider<DailyLimitCubit>.value(value: limit),
          BlocProvider<DevicesCubit>.value(value: devices),
          BlocProvider<InviteCubit>.value(value: invite),
        ],
        drive: () async {
          await devices.load();
          await settings.load();
          await backup.load();
          await limit.load();
          await invite.load();
        },
        act: scrolled ? () => tester.drag(find.byType(ListView), const Offset(0, -2000)) : null,
      );
    });
  }

  for (final (name, scrolled) in [('security', false), ('security-bottom', true)]) {
    testWidgets(name, (tester) async {
      final lock = _lock({'asked': 'true', 'biometrics': 'true'});
      final backup = BackupCubit(const _Recovery());
      final devices = _devices();
      await _shot(
        tester,
        name,
        const SecurityScreen(),
        providers: [
          BlocProvider<AppLockCubit>.value(value: lock),
          BlocProvider<BackupCubit>.value(value: backup),
          BlocProvider<DevicesCubit>.value(value: devices),
        ],
        drive: () async {
          await devices.load();
          await lock.load();
          await backup.load();
        },
        act: scrolled ? () => tester.drag(find.byType(ListView), const Offset(0, -2000)) : null,
      );
    });
  }

  testWidgets('notifications', (tester) async {
    final notifications = NotificationsCubit(_Profile());
    await _shot(
      tester,
      'notifications',
      const NotificationsScreen(),
      providers: [BlocProvider<NotificationsCubit>.value(value: notifications)],
      drive: notifications.load,
    );
  });

  Widget sheet(Widget child, {double height = 0.5}) => Builder(
    builder: (context) => Scaffold(
      backgroundColor: Colors.black54,
      body: Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          heightFactor: height,
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.sheet,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: SafeArea(top: false, child: child),
          ),
        ),
      ),
    ),
  );

  testWidgets('live-rates', (tester) async {
    final rates = LiveRateCubit(_Profile());
    await _shot(
      tester,
      'live-rates',
      sheet(const LiveRatesSheet()),
      providers: [BlocProvider<LiveRateCubit>.value(value: rates)],
      drive: rates.load,
    );
  });

  testWidgets('edit-avatar', (tester) => _shot(tester, 'edit-avatar', sheet(EditAvatarSheet(profile: _Profile()))));

  testWidgets('custody', (tester) => _shot(tester, 'custody', sheet(const CustodySheet(), height: 0.4)));

  testWidgets('invite', (tester) async {
    final invite = InviteCubit(_Referrals());
    await _shot(
      tester,
      'invite',
      const InviteScreen(),
      providers: [BlocProvider<InviteCubit>.value(value: invite)],
      drive: invite.load,
      settle: const Duration(seconds: 2),
      act: () async {},
    );
  });

  testWidgets('daily-limit', (tester) async {
    final limit = DailyLimitCubit(limits: const _Limits(), biometrics: _Biometrics());
    await _shot(
      tester,
      'daily-limit',
      const DailyLimitScreen(),
      providers: [BlocProvider<DailyLimitCubit>.value(value: limit)],
      drive: limit.load,
    );
  });

  testWidgets('daily-limit-edit', (tester) async {
    final limit = DailyLimitCubit(limits: const _Limits(pending: false), biometrics: _Biometrics());
    await _shot(
      tester,
      'daily-limit-edit',
      const DailyLimitEditorScreen(),
      providers: [BlocProvider<DailyLimitCubit>.value(value: limit)],
      drive: () async {
        await limit.load();
        limit.amountChanged('1000');
      },
    );
  });

  testWidgets('backup', (tester) => _shot(tester, 'backup', const BackupScreen()));

  testWidgets('secure-fliq', (tester) async {
    final lock = _lock({});
    await _shot(
      tester,
      'secure-fliq',
      const SecureFliqScreen(),
      providers: [BlocProvider<AppLockCubit>.value(value: lock)],
      drive: lock.load,
    );
  });

  testWidgets('lock', (tester) async {
    final lock = _lock({'asked': 'true', 'biometrics': 'true'});
    await _shot(
      tester,
      'lock',
      LockScreen(onForgot: () {}),
      providers: [BlocProvider<AppLockCubit>.value(value: lock)],
      drive: () async {
        await lock.load();
        await lock.setPasscode('123456');
      },
    );
  });

  testWidgets('accounts', (tester) async {
    final settings = SettingsCubit(recipients: _Recipients(), finder: BankFinder(_Recipients()));
    await _shot(
      tester,
      'accounts',
      const AccountsScreen(),
      providers: [BlocProvider<SettingsCubit>.value(value: settings)],
      drive: settings.load,
    );
  });

  testWidgets('request', (tester) async {
    final flow = RequestCubit(_Requests(), pollEvery: const Duration(hours: 1));
    await _shot(
      tester,
      'request',
      const RequestScreen(),
      providers: [BlocProvider<RequestCubit>.value(value: flow)],
      drive: () async => flow
        ..amountChanged('25')
        ..noteChanged('Dinner on Friday'),
    );
    await flow.close();
  });

  for (final (name, state) in [
    ('request-link', RequestState.open),
    ('request-paid', RequestState.paid),
    ('request-cancelled', RequestState.cancelled),
  ]) {
    testWidgets(name, (tester) async {
      final flow = RequestCubit(_Requests(), opened: _request(state), pollEvery: const Duration(hours: 1));
      await _shot(tester, name, const RequestScreen(), providers: [BlocProvider<RequestCubit>.value(value: flow)]);
      await flow.close();
    });
  }

  testWidgets('requests', (tester) async {
    final list = RequestsCubit(_Requests());
    await _shot(
      tester,
      'requests',
      const RequestsScreen(),
      providers: [BlocProvider<RequestsCubit>.value(value: list)],
      drive: list.load,
    );
  });
}
