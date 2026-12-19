import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../domain/entities/receipt_document.dart';

/// The shared receipt. Light on purpose: receipts get printed, forwarded and opened in apps with white backgrounds.
/// As tall as its content, at the width of an A4 page.
class ReceiptPage extends StatelessWidget {
  const ReceiptPage({super.key, required this.document, required this.issued});

  static const width = 595.0;

  static const _ink = Color(0xFF111214);
  static const _muted = Color(0xFF6B6F76);
  static const _line = Color(0xFFE6E7EA);
  static const _card = Color(0xFFF4F5F7);
  static const _brand = Color(0xFF5B45F5);
  static const _good = Color(0xFF1E8E4A);
  static const _bad = Color(0xFFB4232A);
  static const _mono = 'monospace';

  final ReceiptDocument document;
  final DateTime issued;

  Color get _tone => switch (document.tone) {
    ReceiptTone.good => _good,
    ReceiptTone.moving => _muted,
    ReceiptTone.bad => _bad,
  };

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: const MediaQueryData(textScaler: TextScaler.noScaling),
    child: DefaultTextStyle(
      style: const TextStyle(
        fontFamily: AppType.family,
        color: _ink,
        fontSize: 12,
        decoration: TextDecoration.none,
        height: 1.25,
      ),
      child: Container(
        width: width,
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(52, 42, 52, 34),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(),
            const Padding(padding: EdgeInsets.only(top: 18), child: _Divider()),
            Padding(padding: const EdgeInsets.only(top: 22), child: _chips()),
            Padding(padding: const EdgeInsets.only(top: 18), child: _hero()),
            Padding(padding: const EdgeInsets.only(top: 24), child: _partyCard()),
            Padding(padding: const EdgeInsets.only(top: 28), child: _details()),
            const SizedBox(height: 30),
            ?_proof(),
            Padding(padding: const EdgeInsets.only(top: 22), child: _footer()),
          ],
        ),
      ),
    ),
  );

  Widget _header() => Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.asset('assets/icon/app_icon.png', width: 34, height: 34),
      ),
      const SizedBox(width: 10),
      const Text('fliq', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: -0.5)),
      const Spacer(),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text('Proof of payment', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text(
              document.reference,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9.5, fontFamily: _mono, color: _muted),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _chips() => Row(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: const ShapeDecoration(color: _card, shape: StadiumBorder()),
        child: Text(document.kind, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1)),
      ),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: ShapeDecoration(color: _tone.withValues(alpha: 0.1), shape: const StadiumBorder()),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: _tone, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              document.status.toUpperCase(),
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1, color: _tone),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _hero() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(document.amountLabel, style: const TextStyle(fontSize: 11, color: _muted)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                document.amount,
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(document.caption, maxLines: 2, style: const TextStyle(fontSize: 12, color: _muted)),
          ],
        ),
      ),
      const SizedBox(width: 20),
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(document.status, style: const TextStyle(fontSize: 11, color: _muted)),
          const SizedBox(height: 5),
          Text(ReceiptDocument.day(document.date), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          Text(ReceiptDocument.clock(document.date), style: const TextStyle(fontSize: 11, color: _muted)),
        ],
      ),
    ],
  );

  Widget _partyCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
    decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          document.partyHeading,
          style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: _muted),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, item) in document.party.indexed) ...[
              if (index > 0) const SizedBox(width: 18),
              _sized(
                first: index == 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.label, style: const TextStyle(fontSize: 10, color: _muted)),
                    const SizedBox(height: 5),
                    Text(
                      item.value,
                      maxLines: 2,
                      style: item.mono
                          ? const TextStyle(fontSize: 10.5, fontFamily: _mono)
                          : const TextStyle(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );

  Widget _sized({required bool first, required Widget child}) =>
      first ? Expanded(child: child) : SizedBox(width: 150, child: child);

  Widget _details() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Text('Transaction details', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
      ),
      const _Divider(),
      for (final item in document.details) ...[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 150,
                child: Text(item.label, style: const TextStyle(fontSize: 11, color: _muted)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  item.value,
                  maxLines: 2,
                  style: item.mono
                      ? TextStyle(
                          fontSize: 10,
                          fontFamily: _mono,
                          color: item.label.endsWith('ransaction') ? _brand : _ink,
                        )
                      : const TextStyle(fontSize: 11.5),
                ),
              ),
            ],
          ),
        ),
        const _Divider(),
      ],
    ],
  );

  Widget? _proof() => switch (document.proof) {
    ExplorerProof(:final url, :final network) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: _brand.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
            child: QrImageView(data: url.toString(), size: 76, padding: EdgeInsets.zero),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Check it on $network', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(
                  'This payment is recorded on the $network blockchain. Scan the code or open the link to see it on '
                  "a public explorer that fliq doesn't run.",
                  style: const TextStyle(fontSize: 10.5, color: _muted),
                ),
                const SizedBox(height: 6),
                Text(
                  '${url.host}${url.path}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w500, fontFamily: _mono, color: _brand),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    BankProof(:final reference, :final label) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: _good.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(color: _good, shape: BoxShape.circle),
            child: const FliqIcon('checkmark', size: 16, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Check it with the bank', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(
                  'The $label is the bank\'s own reference for this transfer. The receiving bank can confirm it.',
                  style: const TextStyle(fontSize: 10.5, color: _muted),
                ),
                const SizedBox(height: 6),
                Text(
                  reference,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, fontFamily: _mono, color: _good),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    null => null,
  };

  Widget _footer() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(padding: EdgeInsets.only(bottom: 10), child: _Divider()),
      Text(
        'Issued ${ReceiptDocument.day(issued)}, ${ReceiptDocument.clock(issued)} · fliq.cash',
        style: const TextStyle(fontSize: 8.5, color: _muted),
      ),
      const SizedBox(height: 5),
      const Text(
        "fliq issued this receipt at the account holder's request. It shows the payment as recorded when it was "
        'issued.',
        style: TextStyle(fontSize: 8.5, color: _muted),
      ),
    ],
  );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 1,
    width: double.infinity,
    child: ColoredBox(color: ReceiptPage._line),
  );
}
