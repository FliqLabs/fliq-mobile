import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/sheet_row.dart';
import '../../domain/entities/receipt_document.dart';
import 'receipt_card.dart';
import 'receipt_page.dart';

/// "Share receipt": the card for chats, the proof of payment page, or plain text, all made on the phone.
abstract final class ReceiptShare {
  static Future<void> choose(BuildContext context, ReceiptDocument document) async {
    final choice = await showModalBottomSheet<_Choice>(
      context: context,
      backgroundColor: context.colors.sheet,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetRow(
                mark: FliqIcon('photo', size: 24, color: context.colors.textPrimary),
                title: 'Share as image',
                detail: 'A card for chats and stories',
                onTap: () => Navigator.of(sheet).pop(_Choice.image),
              ),
              SheetRow(
                mark: FliqIcon('doc.text', size: 24, color: context.colors.textPrimary),
                title: 'Share as proof of payment',
                detail: 'The full receipt, as a picture',
                onTap: () => Navigator.of(sheet).pop(_Choice.page),
              ),
              SheetRow(
                mark: FliqIcon('text.alignleft', size: 24, color: context.colors.textPrimary),
                title: 'Share as text',
                detail: 'The receipt as a message',
                onTap: () => Navigator.of(sheet).pop(_Choice.text),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _Choice.image:
        await _shareImage(await image(context, document), document.fileName);
      case _Choice.page:
        await _shareImage(await page(context, document), '${document.fileName}-proof');
      case _Choice.text:
        await SharePlus.instance.share(ShareParams(text: document.asText(), subject: 'fliq receipt'));
    }
  }

  static Future<void> _shareImage(Uint8List? bytes, String name) async {
    if (bytes == null) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png', name: '$name.png')],
        fileNameOverrides: ['$name.png'],
      ),
    );
  }

  /// The card, as a sharp PNG for chats and stories.
  static Future<Uint8List?> image(BuildContext context, ReceiptDocument document, {double pixelRatio = 3}) async {
    if (document.bankLogoKey case final key?) {
      await precacheImage(AssetImage('assets/logos/banks/$key.png'), context, onError: (_, _) {});
    }
    if (!context.mounted) return null;
    return _render(
      context,
      ReceiptCard(document: document),
      width: ReceiptCard.width,
      pixelRatio: pixelRatio,
    );
  }

  /// The proof of payment page as a PNG, the formal receipt.
  static Future<Uint8List?> page(BuildContext context, ReceiptDocument document, {double pixelRatio = 3}) async {
    await precacheImage(const AssetImage('assets/icon/app_icon.png'), context);
    if (!context.mounted) return null;
    final page = ReceiptPage(document: document, issued: DateTime.now());
    return _render(context, page, width: ReceiptPage.width, pixelRatio: pixelRatio);
  }

  /// Draws a widget off screen and reads it back as a PNG, [pixelRatio] times its size for a sharp image.
  static Future<Uint8List?> _render(
    BuildContext context,
    Widget widget, {
    required double width,
    required double pixelRatio,
  }) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    final boundary = GlobalKey();
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -width * 4,
        top: 0,
        child: RepaintBoundary(key: boundary, child: widget),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final render = boundary.currentContext?.findRenderObject();
      if (render is! RenderRepaintBoundary) return null;
      final picture = await render.toImage(pixelRatio: pixelRatio);
      final data = await picture.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      return data?.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }
}

enum _Choice { image, page, text }
