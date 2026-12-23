import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/activity/presentation/cubit/activity_cubit.dart';
import '../../features/activity/presentation/screens/activity_screen.dart';
import '../../features/add_money/presentation/cubit/add_money_cubit.dart';
import '../../features/add_money/presentation/screens/add_money_screen.dart';
import '../../features/auth/presentation/bloc/session_cubit.dart';
import '../../features/auth/presentation/bloc/sign_in_cubit.dart';
import '../../features/auth/presentation/bloc/welcome_cubit.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/cash_out/presentation/cubit/cash_out_cubit.dart';
import '../../features/cash_out/presentation/screens/cash_out_screen.dart';
import '../../features/devices/presentation/cubit/devices_cubit.dart';
import '../../features/earn/presentation/cubit/earn_cubit.dart';
import '../../features/home/presentation/cubit/home_cubit.dart';
import '../../features/home/presentation/cubit/recipients_cubit.dart';
import '../../features/identity/presentation/cubit/kyc_cubit.dart';
import '../../features/invite/presentation/cubit/invite_cubit.dart';
import '../../features/invite/presentation/screens/invite_screen.dart';
import '../../features/limits/presentation/cubit/daily_limit_cubit.dart';
import '../../features/onboarding/presentation/cubit/claim_name_cubit.dart';
import '../../features/onboarding/presentation/screens/claim_name_screen.dart';
import '../../features/pay/domain/entities/pay_args.dart';
import '../../features/pay/domain/entities/payee.dart';
import '../../features/pay/presentation/cubit/pay_cubit.dart';
import '../../features/pay/presentation/screens/pay_screen.dart';
import '../../features/person/presentation/screens/person_screen.dart';
import '../../features/plan/presentation/cubit/plan_cubit.dart';
import '../../features/receive/presentation/cubit/receive_cubit.dart';
import '../../features/receive/presentation/screens/fliq_name_screen.dart';
import '../../features/receive/presentation/screens/receive_screen.dart';
import '../../features/recovery/presentation/cubit/backup_cubit.dart';
import '../../features/request/domain/entities/pay_link.dart';
import '../../features/request/domain/entities/payment_request.dart';
import '../../features/request/presentation/cubit/pay_link_cubit.dart';
import '../../features/request/presentation/cubit/request_cubit.dart';
import '../../features/request/presentation/cubit/requests_cubit.dart';
import '../../features/request/presentation/screens/pay_link_screen.dart';
import '../../features/request/presentation/screens/request_screen.dart';
import '../../features/request/presentation/screens/requests_screen.dart';
import '../../features/root/presentation/screens/root_screen.dart';
import '../../features/send/domain/entities/saved_wallet.dart';
import '../../features/send/presentation/cubit/send_cubit.dart';
import '../../features/send/presentation/screens/new_recipient_screens.dart';
import '../../features/send/presentation/screens/send_screen.dart';
import '../../features/send/presentation/screens/wallet_send_screen.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../di/injection.dart';
import 'routes.dart';
import 'session_listenable.dart';

const _entry = {Routes.loading, Routes.signIn, Routes.email, Routes.claimName};

String? sessionRedirect(SessionState session, String at) => switch (session) {
  SessionUnknown() => at == Routes.loading ? null : Routes.loading,
  SignedOut() => at == Routes.signIn || at == Routes.email ? null : Routes.signIn,
  SignedIn(:final user) when user != null && !user.hasName => at == Routes.claimName ? null : Routes.claimName,
  SignedIn() => _entry.contains(at) ? Routes.home : null,
};

/// A pay link that arrived before the app could open it: while the session loads, or before sign-in. It opens once
/// the user is home.
final class PendingLink {
  PayLink? link;
}

/// Where a location goes, given the session. A pay link from outside (`https://fliq.cash/pay/...` or
/// `fliq://pay/...`) becomes the app's own `/pay/{name}/{code}`, and waits in [pending] until the user is signed in
/// with a name.
String? linkRedirect(SessionState session, Uri uri, PendingLink pending) {
  final link = PayLink.parse(uri);
  if (link != null) {
    final target = sessionRedirect(session, link.location);
    if (target == null) return uri.hasScheme ? link.location : null;
    pending.link = link;
    return target;
  }
  final target = sessionRedirect(session, uri.path);
  if (target == Routes.home && pending.link != null) {
    final waiting = pending.link!;
    pending.link = null;
    return waiting.location;
  }
  return target;
}

GoRouterRedirect _redirect(SessionCubit session, PendingLink pending) =>
    (_, state) => linkRedirect(session.state, state.uri, pending);

GoRouter buildRouter(SessionCubit session, {PendingLink? pending}) => GoRouter(
  initialLocation: Routes.loading,
  refreshListenable: BlocListenable(session),
  redirect: _redirect(session, pending ?? PendingLink()),
  routes: [
    GoRoute(path: Routes.loading, builder: (_, _) => const Scaffold()),
    GoRoute(
      path: Routes.signIn,
      builder: (_, _) => BlocProvider(create: (_) => getIt<WelcomeCubit>(), child: const WelcomeScreen()),
      routes: [
        GoRoute(
          path: 'email',
          builder: (_, _) => BlocProvider(create: (_) => getIt<SignInCubit>(), child: const SignInScreen()),
        ),
      ],
    ),
    GoRoute(
      path: Routes.claimName,
      builder: (_, _) => BlocProvider(create: (_) => getIt<ClaimNameCubit>(), child: const ClaimNameScreen()),
    ),
    GoRoute(
      path: Routes.home,
      builder: (_, _) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => getIt<HomeCubit>()..refresh()),
          BlocProvider(create: (_) => getIt<ActivityCubit>()..refresh()),
          BlocProvider(create: (_) => getIt<EarnCubit>()..load()),
          BlocProvider.value(value: getIt<PlanCubit>()..load()),
          BlocProvider(create: (_) => getIt<RecipientsCubit>()),
          BlocProvider(create: (_) => getIt<InviteCubit>()..load()),
          BlocProvider(create: (_) => getIt<KycCubit>()..load()),
        ],
        child: const RootScreen(),
      ),
    ),
    GoRoute(
      path: Routes.send,
      builder: (_, _) => BlocProvider(create: (_) => getIt<SendCubit>()..load(), child: const SendScreen()),
    ),
    GoRoute(
      path: Routes.walletSend,
      builder: (_, state) => switch (state.extra) {
        final SavedWallet wallet => WalletSendScreen.page(wallet: wallet),
        final String address => WalletSendScreen.page(address: address),
        _ => WalletSendScreen.page(),
      },
    ),
    GoRoute(
      path: Routes.activity,
      builder: (_, _) => BlocProvider(create: (_) => getIt<ActivityCubit>()..refresh(), child: const ActivityScreen()),
    ),
    GoRoute(
      path: Routes.receive,
      builder: (_, _) => BlocProvider(create: (_) => getIt<ReceiveCubit>()..load(), child: const ReceiveScreen()),
    ),
    GoRoute(path: Routes.fliqName, builder: (_, _) => const FliqNameScreen()),
    GoRoute(
      path: Routes.settings,
      builder: (_, _) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => getIt<SettingsCubit>()..load()),
          BlocProvider(create: (_) => getIt<BackupCubit>()..load()),
          BlocProvider(create: (_) => getIt<DailyLimitCubit>()..load()),
          BlocProvider(create: (_) => getIt<DevicesCubit>()..load()),
          BlocProvider.value(value: getIt<PlanCubit>()..load()),
          BlocProvider(create: (_) => getIt<InviteCubit>()..load()),
        ],
        child: const SettingsScreen(),
      ),
    ),
    GoRoute(
      path: Routes.invite,
      builder: (_, _) => BlocProvider(create: (_) => getIt<InviteCubit>()..load(), child: const InviteScreen()),
    ),
    GoRoute(
      path: Routes.addMoney,
      builder: (_, _) => BlocProvider(create: (_) => getIt<AddMoneyCubit>()..load(), child: const AddMoneyScreen()),
    ),
    GoRoute(
      path: Routes.pay,
      redirect: (_, state) => PayArgs.from(state.extra) == null ? Routes.send : null,
      builder: (_, state) {
        final args = PayArgs.from(state.extra)!;
        return MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) {
                final cubit = getIt<PayCubit>(param1: args.payee)..loadBalance();
                if (args.amount case final amount?) cubit.amountChanged(amount);
                return cubit;
              },
            ),
            BlocProvider.value(value: getIt<PlanCubit>()),
          ],
          child: const PayScreen(),
        );
      },
    ),
    GoRoute(
      path: Routes.cashOut,
      redirect: (_, state) => state.extra is BankPayee ? null : Routes.send,
      builder: (_, state) => BlocProvider(
        create: (_) => getIt<CashOutCubit>(param1: state.extra! as BankPayee)..load(),
        child: const CashOutScreen(),
      ),
    ),
    GoRoute(path: Routes.newAccount, builder: (_, _) => const RecipientCurrencyScreen()),
    GoRoute(
      path: Routes.person,
      redirect: (_, state) => state.extra is PersonPayee ? null : Routes.send,
      builder: (_, state) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => getIt<ActivityCubit>()..refresh()),
          BlocProvider(create: (_) => getIt<PayCubit>(param1: state.extra! as PersonPayee)..loadBalance()),
        ],
        child: PersonScreen(person: state.extra! as PersonPayee),
      ),
    ),
    GoRoute(
      path: Routes.request,
      builder: (_, state) => BlocProvider(
        create: (_) =>
            getIt<RequestCubit>(param1: state.extra is PaymentRequest ? state.extra! as PaymentRequest : null),
        child: const RequestScreen(),
      ),
    ),
    GoRoute(
      path: Routes.requests,
      builder: (_, _) => BlocProvider(create: (_) => getIt<RequestsCubit>()..load(), child: const RequestsScreen()),
    ),
    GoRoute(
      path: '${Routes.pay}/:name/:code',
      builder: (context, state) {
        final link = PayLink(name: state.pathParameters['name']!.toLowerCase(), code: state.pathParameters['code']!);
        final me = switch (session.state) {
          SignedIn(:final user) => user?.fliqName,
          _ => null,
        };
        final person = PersonPayee(handle: link.name);
        return MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => getIt<PayCubit>(param1: person)..loadBalance()),
            BlocProvider(create: (_) => getIt<PayLinkCubit>()..open(link, me: me)),
            BlocProvider(create: (_) => getIt<ActivityCubit>()..refresh()),
          ],
          child: PayLinkScreen(person: person),
        );
      },
    ),
  ],
);
