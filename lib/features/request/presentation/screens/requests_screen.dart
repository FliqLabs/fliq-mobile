import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/day_title.dart';
import '../../../../core/format/money.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/payment_request.dart';
import '../cubit/requests_cubit.dart';

/// Every request the user made: open ones to share or cancel, then what became of the rest.
class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  static String status(PaymentRequest request) => switch (request.state) {
    RequestState.open => 'Waiting',
    RequestState.paid => 'Paid',
    RequestState.cancelled => 'Cancelled',
  };

  Future<void> _open(BuildContext context, PaymentRequest request) async {
    final cubit = context.read<RequestsCubit>();
    await context.push(Routes.request, extra: request);
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RequestsCubit>();
    return BlocBuilder<RequestsCubit, RequestsState>(
      builder: (context, state) => FliqScreen(
        bottom: state.load == RequestsLoad.ready && state.items.isEmpty
            ? PrimaryButton(label: 'Request an amount', onPressed: () => context.pushReplacement(Routes.request))
            : null,
        body: RefreshIndicator(
          color: context.colors.textPrimary,
          backgroundColor: context.colors.surface,
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              const Text('Requests', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.52)),
              ...switch (state.load) {
                RequestsLoad.loading => [
                  for (var index = 0; index < 4; index++)
                    Container(
                      height: 58,
                      margin: const EdgeInsets.only(top: 12),
                      decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(18)),
                    ),
                ],
                RequestsLoad.failed => [
                  const SizedBox(height: 40),
                  Text(
                    "We couldn't load your requests. Try again in a moment.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.colors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(label: 'Try again', filled: false, onPressed: () => unawaited(cubit.load())),
                ],
                RequestsLoad.ready when state.items.isEmpty => [
                  const SizedBox(height: 40),
                  const Text(
                    'No requests yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ask for an amount and share the link. Anyone can pay it from any chain.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
                  ),
                ],
                RequestsLoad.ready => [
                  if (state.open.isNotEmpty) ...[
                    const SectionHeader('Open'),
                    for (final request in state.open) _Row(request: request, onTap: () => _open(context, request)),
                  ],
                  if (state.finished.isNotEmpty) ...[
                    const SectionHeader('Earlier'),
                    for (final request in state.finished) _Row(request: request, onTap: () => _open(context, request)),
                  ],
                ],
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.request, required this.onTap});

  final PaymentRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final when = DayTitle.of(request.createdAt);
    final color = switch (request.state) {
      RequestState.open => context.colors.textSecondary,
      RequestState.paid => context.colors.confirmed,
      RequestState.cancelled => context.colors.textTertiary,
    };
    return ListRow(
      title: Money.dollars(request.amount),
      subtitle: request.note.isEmpty ? when : '${request.note} · $when',
      leading: RoundMark(
        child: FliqIcon(request.state == RequestState.cancelled ? 'link.slash' : 'link'),
      ),
      trailing: Text(
        RequestsScreen.status(request),
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color),
      ),
      onTap: onTap,
    );
  }
}
