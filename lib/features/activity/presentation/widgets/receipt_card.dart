import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../domain/entities/receipt_document.dart';

/// The receipt people actually send each other: a tall card for chats and stories, as the iPhone draws it. A headline
/// that says what happened, a white ticket with the five facts, a tear line, then the status. The proof of payment
/// page stays the formal one.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.document});

  static const width = 360.0;
  static const height = 640.0;

  static const _ground = Color(0xFF0B0B0C);
  static const _ink = Color(0xFF0A0A0A);
  static const _muted = Color(0xFF6B6B6B);
  static const _hairline = Color(0xFFE6E6E6);
  static const _stub = Color(0xFFF4F4F5);
  static const _good = Color(0xFF23944A);
  static const _warn = Color(0xFFB87D06);
  static const _bad = Color(0xFFD9363B);
  static const _mono = 'monospace';

  final ReceiptDocument document;

  static final _when = DateFormat('MMM d, y, HH:mm', 'en_US');

  /// "Dec 23, 2026, 14:05".
  static String when(DateTime at) => _when.format(at);

  static String year(DateTime at) => at.year.toString();

  Color get _toneColor => switch (document.tone) {
    ReceiptTone.good => _good,
    ReceiptTone.moving => _warn,
    ReceiptTone.bad => _bad,
  };

  String get _toneIcon => switch (document.tone) {
    ReceiptTone.good => 'checkmark.circle.fill',
    ReceiptTone.moving => 'clock',
    ReceiptTone.bad => 'xmark.circle.fill',
  };

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: const MediaQueryData(textScaler: TextScaler.noScaling),
    child: DefaultTextStyle(
      style: const TextStyle(fontFamily: AppType.family, color: Colors.white, fontSize: 15, height: 1.15),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: _ground)),
              const Positioned.fill(child: _Glow()),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 40, 26, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _headline(),
                    // The ticket sits at the foot. Should it ever be taller than the room left, it scales down rather
                    // than running off the card.
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomCenter,
                          child: SizedBox(
                            width: width - 52,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 24),
                                _ticket(),
                                Padding(padding: const EdgeInsets.only(top: 22), child: _footer()),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _headline() {
    final bank = document.headlineBank;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'fliq receipt',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.6)),
        ),
        const SizedBox(height: 10),
        if (bank != null) ...[
          const _HeadlineText('Cashed out'),
          Row(
            children: [
              Flexible(child: _HeadlineText('to $bank')),
              const SizedBox(width: 10),
              InstitutionLogo(name: bank, logoKey: document.bankLogoKey, size: 38),
            ],
          ),
        ] else
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _HeadlineText(document.headline)),
      ],
    );
  }

  Widget _ticket() => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: _ink),
      child: ColoredBox(
        color: Colors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 6),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: Row(
                      children: [
                        const _Wordmark(size: 22, color: _ink),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: const ShapeDecoration(color: _stub, shape: StadiumBorder()),
                          child: Text(
                            document.kindTitle,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: _ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _row(
                    'Amount',
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        document.amount,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.8,
                          fontFeatures: AppType.tabular,
                        ),
                      ),
                    ),
                  ),
                  for (final item in document.cardRows)
                    _row(
                      item.label,
                      Text(
                        item.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: item.mono
                            ? const TextStyle(fontSize: 14, fontFamily: _mono)
                            : const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ),
                ],
              ),
            ),
            const _Tear(),
            ColoredBox(
              color: _stub,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Status', style: TextStyle(fontSize: 13, color: _muted)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              FliqIcon(_toneIcon, size: 15, color: _toneColor),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  document.status,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Reference', style: TextStyle(fontSize: 13, color: _muted)),
                        const SizedBox(height: 8),
                        Text(
                          document.shortReference,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, fontFamily: _mono),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _row(String label, Widget value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: _hairline)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(label, style: const TextStyle(fontSize: 15, color: _muted)),
        const SizedBox(width: 16),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: value),
        ),
      ],
    ),
  );

  Widget _footer() => Row(
    children: [
      const _Wordmark(size: 18, color: Colors.white),
      const Spacer(),
      Text(
        'fliq.cash · ${year(document.date)}',
        style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.55)),
      ),
    ],
  );
}

class _HeadlineText extends StatelessWidget {
  const _HeadlineText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1, color: Colors.white),
  );
}

/// fliq's brand colours, blurred into the top of the card. Still, because it is a picture.
class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) => ShaderMask(
    shaderCallback: (bounds) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Colors.black, Colors.black, Color(0x99000000), Colors.transparent],
    ).createShader(bounds),
    blendMode: BlendMode.dstIn,
    child: ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 60, sigmaY: 60),
      child: const Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: -60, top: -140, child: _Blob(color: Color(0x8C1E2CFF), width: 300, height: 220)),
          Positioned(left: 100, top: -160, child: _Blob(color: Color(0x807158FF), width: 320, height: 240)),
          Positioned(left: 60, top: -20, child: _Blob(color: Color(0x47C9AAFF), width: 240, height: 180)),
        ],
      ),
    ),
  );
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.width, required this.height});

  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.all(Radius.elliptical(width / 2, height / 2))),
  );
}

/// The perforation: a dashed line with a half-circle bitten out of each edge, the way a paper stub tears.
class _Tear extends StatelessWidget {
  const _Tear();

  @override
  Widget build(BuildContext context) => SizedBox(height: 22, child: CustomPaint(painter: _TearPainter()));
}

class _TearPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height / 2), Paint()..color = Colors.white);
    canvas.drawRect(Rect.fromLTWH(0, size.height / 2, size.width, size.height / 2), Paint()..color = ReceiptCard._stub);
    final dash = Paint()
      ..color = ReceiptCard._hairline
      ..strokeWidth = 1.5;
    for (var x = 11.0; x < size.width - 11; x += 12) {
      canvas.drawLine(Offset(x, size.height / 2), Offset(x + 6, size.height / 2), dash);
    }
    final bite = Paint()..color = ReceiptCard._ground;
    canvas.drawCircle(Offset(0, size.height / 2), 11, bite);
    canvas.drawCircle(Offset(size.width, size.height / 2), 11, bite);
  }

  @override
  bool shouldRepaint(_TearPainter old) => false;
}

/// The wordmark in a fixed colour: the card is a picture, so it never follows the appearance.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.02 * size,
      color: color,
      height: 1,
      fontFamily: AppType.family,
    );
    final dot = size * 0.27;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text('fl', style: style),
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Text('ı', style: style),
            Positioned(
              top: size * 0.04,
              child: Container(
                width: dot,
                height: dot,
                decoration: const BoxDecoration(color: Color(0xFF7158FF), shape: BoxShape.circle),
              ),
            ),
          ],
        ),
        Text('q', style: style),
      ],
    );
  }
}

extension ReceiptCardWords on ReceiptDocument {
  /// "Sent to Dapper", "Received from Frank", "Cashed out to GTBank": what the picture is about, in one line.
  String get headline {
    final who = party.firstOrNull?.value ?? '';
    return switch (kind) {
      'CASH OUT' => 'Cashed out to ${_party('Bank') ?? who}',
      'DEPOSIT' => 'Added $amount',
      'SEND' => 'Sent to a ${(_party('Network') ?? '').split(' on ').last} wallet',
      'REFUSED' => 'Refused: $who',
      _ => partyHeading == 'FROM' ? 'Received from $who' : 'Sent to $who',
    };
  }

  /// The bank a cash-out went to, so the headline can show its logo after the name.
  String? get headlineBank => kind == 'CASH OUT' ? _party('Bank') ?? party.firstOrNull?.value : null;

  String get kindTitle => switch (kind) {
    'TRANSFER' || 'SEND' => 'Transfer',
    'CASH OUT' => 'Cash out',
    _ => _capitalized(kind),
  };

  /// The facts under the amount: when, who paid, who got it, and what it cost, or the rate or dollars for a cash-out.
  List<ReceiptItem> get cardRows {
    final first = party.firstOrNull;
    final who = first == null
        ? ''
        : first.label == 'Wallet'
        ? first.value
        : _capitalized(first.value);
    final incoming = partyHeading == 'FROM';
    final account = _party('fliq account') ?? _party('Account') ?? _party('Wallet');
    final counterparty = account == null || who == account ? who : '$who · $account';
    final rate = _detail('Rate after fees');
    final fromBalance = _detail('From your balance');
    final fee = _detail('Fee') ?? _detail('Network fee') ?? 'Free';
    return [
      ReceiptItem('Date', ReceiptCard.when(date)),
      ReceiptItem('From', incoming ? counterparty : 'fliq account'),
      ReceiptItem('To', incoming ? 'fliq account' : counterparty),
      if (rate != null)
        ReceiptItem('Rate', rate)
      else if (fromBalance != null)
        ReceiptItem('From balance', fromBalance)
      else
        ReceiptItem('Fee', fee),
    ];
  }

  /// "tr_01jb…c4e6": enough to find it, short enough to read in a picture.
  String get shortReference =>
      reference.length > 16 ? '${reference.substring(0, 6)}…${reference.substring(reference.length - 4)}' : reference;

  String? _party(String label) => party.where((item) => item.label == label).firstOrNull?.value;

  String? _detail(String label) => details.where((item) => item.label == label).firstOrNull?.value;

  static String _capitalized(String text) => text
      .toLowerCase()
      .split(' ')
      .map((word) => word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}
