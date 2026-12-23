import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../domain/entities/recent_recipient.dart';
import '../cubit/recipients_cubit.dart';

/// Swiped in from Home: everyone you pay, most recent first. The grid holds the newest few, the sheet below holds
/// all. The iPhone's RecipientsView. Swiping back has no button; Android's back gesture does the same.
class RecipientsView extends StatefulWidget {
  const RecipientsView({
    super.key,
    required this.isShown,
    required this.onBack,
    required this.onAdd,
    required this.onSend,
    required this.onPay,
  });

  static const gridCount = 6;

  final bool isShown;
  final VoidCallback onBack;
  final VoidCallback onAdd;
  final VoidCallback onSend;
  final ValueChanged<RecentRecipient> onPay;

  @override
  State<RecipientsView> createState() => _RecipientsViewState();
}

class _RecipientsViewState extends State<RecipientsView> with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  final _search = TextEditingController();
  var _filter = RecipientFilter.all;
  var _isSearching = false;

  @override
  void initState() {
    super.initState();
    if (widget.isShown) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _shown(widget.isShown) : null);
  }

  @override
  void didUpdateWidget(RecipientsView old) {
    super.didUpdateWidget(old);
    if (old.isShown != widget.isShown) _shown(widget.isShown);
  }

  @override
  void dispose() {
    _entrance.dispose();
    _search.dispose();
    super.dispose();
  }

  void _shown(bool shown) {
    if (shown) {
      context.read<RecipientsCubit?>()?.load();
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _entrance.value = 1;
      } else {
        _entrance.forward(from: 0);
      }
    } else {
      _entrance.value = 0;
    }
  }

  List<RecentRecipient> _recipients(BuildContext context) {
    final saved = context.watch<RecipientsCubit?>()?.state ?? const RecipientsState();
    return RecentRecipients.merge(
      banks: saved.banks,
      people: saved.people,
      history: context.watch<ActivityCubit>().state.items,
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipients = _recipients(context);
    return Semantics(
      onDismiss: widget.onBack,
      child: Ground(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(onAdd: widget.onAdd),
              if (recipients.isEmpty)
                _Empty(onSend: widget.onSend)
              else ...[
                const SizedBox(height: 20),
                _grid(recipients),
                const SizedBox(height: 24),
                Expanded(child: _sheet(context, recipients)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _grid(List<RecentRecipient> recipients) {
    final shown = recipients.take(RecipientsView.gridCount).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, box) {
          final width = (box.maxWidth - 16) / 3;
          return Wrap(
            spacing: 8,
            runSpacing: 20,
            children: [
              for (final (index, recipient) in shown.indexed)
                SizedBox(
                  width: width,
                  child: _Rise(
                    animation: _entrance,
                    index: index,
                    child: Semantics(
                      button: true,
                      label: recipient.accessibilityLabel,
                      child: ExcludeSemantics(
                        child: Pressable(
                          scale: 0.92,
                          onTap: () => widget.onPay(recipient),
                          child: _Tile(recipient: recipient),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _sheet(BuildContext context, List<RecentRecipient> recipients) {
    final c = context.colors;
    final listed = RecentRecipients.filter(recipients, _filter, _search.text);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 5,
            decoration: ShapeDecoration(color: c.wash(0.2), shape: const StadiumBorder()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _FilterControl(
                        selection: _filter,
                        onChanged: (filter) => setState(() => _filter = filter),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: _isSearching ? 'Close search' : 'Search recipients',
                  child: Pressable(
                    onTap: () => setState(() {
                      _isSearching = !_isSearching;
                      if (!_isSearching) _search.clear();
                    }),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: c.surfaceRaised, shape: BoxShape.circle),
                      child: FliqIcon(_isSearching ? 'xmark' : 'magnifyingglass', size: 18, color: c.textPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: _isSearching
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _SearchField(controller: _search, onChanged: (_) => setState(() {})),
                  )
                : const SizedBox(width: double.infinity),
          ),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(top: 8, bottom: 40 + bottom),
              children: [
                for (final (index, recipient) in listed.indexed)
                  _Row(recipient: recipient, isLast: index == listed.length - 1, onTap: () => widget.onPay(recipient)),
                if (listed.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: Text(
                      _search.text.isEmpty ? _filter.emptyText : 'No one matches “${_search.text}”',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: c.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The deep ring that cuts a badge out of the avatar behind it: the iPhone's `Theme.sheetDeep`.
Color _ring(FliqColors c) => c.isDark ? const Color(0xFF141414) : Colors.white;

class _Header extends StatelessWidget {
  const _Header({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                'Recipients',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: c.textPrimary),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Add a bank account',
            child: ExcludeSemantics(
              child: Pressable(
                onTap: onAdd,
                child: GlassSurface(
                  borderRadius: BorderRadius.circular(18),
                  tint: c.primaryGlass,
                  highlight: c.isDark ? 0.35 : 0.22,
                  child: SizedBox(
                    height: 36,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FliqIcon('plus', size: 16, color: c.onInverse),
                          const SizedBox(width: 6),
                          Text(
                            'Add',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.onInverse),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.recipient, required this.size});

  final RecentRecipient recipient;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badge = size * 0.32;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PersonAvatar(name: recipient.name, photoUrl: recipient.photoUrl, size: size),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: badge,
              height: badge,
              foregroundDecoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _ring(c), width: 2),
              ),
              child: switch (recipient) {
                BankRecipient(:final bank) => InstitutionLogo(name: bank.bankName, logoKey: bank.logoKey, size: badge),
                PersonRecipient() => ClipOval(
                  child: ColoredBox(
                    color: Colors.black,
                    child: Image.asset('assets/images/fliq_mark.png', width: badge, height: badge, fit: BoxFit.cover),
                  ),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.recipient});

  final RecentRecipient recipient;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        _Avatar(recipient: recipient, size: 68),
        const SizedBox(height: 8),
        Text(
          recipient.firstName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          recipient.detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: c.textSecondary),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.recipient, required this.isLast, required this.onTap});

  final RecentRecipient recipient;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: recipient.accessibilityLabel,
      child: ExcludeSemantics(
        child: Pressable(
          scale: 0.98,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            foregroundDecoration: isLast ? null : _Divider(color: c.wash(0.06)),
            child: Row(
              children: [
                _Avatar(recipient: recipient, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    recipient.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
                  ),
                ),
                const SizedBox(width: 8),
                switch (recipient) {
                  BankRecipient(:final bank) => Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(bank.bankName, maxLines: 1, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                      const SizedBox(height: 2),
                      Text(
                        bank.last4,
                        style: TextStyle(
                          fontSize: 13,
                          color: c.textTertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  PersonRecipient(:final handle) => Text(
                    handle,
                    maxLines: 1,
                    style: TextStyle(fontSize: 14, color: c.textSecondary),
                  ),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A hairline along the bottom that starts after the avatar, as the iPhone's row divider does.
class _Divider extends Decoration {
  const _Divider({required this.color});

  final Color color;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _DividerPainter(color);
}

class _DividerPainter extends BoxPainter {
  _DividerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    canvas.drawRect(
      Rect.fromLTWH(offset.dx + 80, offset.dy + size.height - 1, size.width - 80, 1),
      Paint()..color = color,
    );
  }
}

/// "All", "Banks" and "Stablecoins", in the same capsules as the Pay to chips.
class _FilterControl extends StatelessWidget {
  const _FilterControl({required this.selection, required this.onChanged});

  final RecipientFilter selection;
  final ValueChanged<RecipientFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, filter) in RecipientFilter.values.indexed) ...[
            if (index > 0) const SizedBox(width: 4),
            Semantics(
              button: true,
              selected: filter == selection,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(filter),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: filter == selection ? c.inverse : Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    filter.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: filter == selection ? c.onInverse : c.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      radius: 14,
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          FliqIcon('magnifyingglass', size: 18, color: c.textTertiary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              autocorrect: false,
              onChanged: onChanged,
              style: TextStyle(fontSize: 16, color: c.textPrimary),
              cursorColor: c.textPrimary,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Name, bank or fliq name',
                hintStyle: TextStyle(fontSize: 16, color: c.textTertiary),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            Semantics(
              button: true,
              label: 'Clear search',
              child: GestureDetector(
                onTap: () {
                  controller.clear();
                  onChanged('');
                },
                child: FliqIcon('xmark.circle.fill', size: 18, color: c.textTertiary),
              ),
            ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onSend});

  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 96),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: c.surfaceRaised, shape: BoxShape.circle),
              child: FliqIcon('person.2', size: 28, color: c.textTertiary),
            ),
            const SizedBox(height: 14),
            Text(
              'People you pay show up here',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.textPrimary),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 180,
              child: PrimaryButton(label: 'Send', onPressed: onSend),
            ),
          ],
        ),
      ),
    );
  }
}

/// Each tile fades up a little after the one before, as Recipients slides in.
class _Rise extends StatelessWidget {
  const _Rise({required this.animation, required this.index, required this.child});

  final Animation<double> animation;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = math.min(index * 40 / 520, 0.4);
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(start, start + 0.58, curve: Curves.easeOut),
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Opacity(
        opacity: curved.value,
        child: Transform.translate(offset: Offset(0, 10 * (1 - curved.value)), child: child),
      ),
      child: child,
    );
  }
}
