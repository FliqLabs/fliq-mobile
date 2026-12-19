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
import 'receipt_page.dart';

/// "Share receipt": a choice of image or text, both made on the phone.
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
                detail: 'The receipt as a picture',
                onTap: () => Navigator.of(sheet).pop(_Choice.image),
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
        final bytes = await image(context, document);
        if (bytes == null) return;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(bytes, mimeType: 'image/png', name: '${document.fileName}.png')],
            fileNameOverrides: ['${document.fileName}.png'],
          ),
        );
      case _Choice.text:
        await SharePlus.instance.share(ShareParams(text: document.asText(), subject: 'fliq receipt'));
    }
  }

  /// Draws the receipt page off screen and reads it back as a PNG, three times its size for a sharp image.
  static Future<Uint8List?> image(BuildContext context, ReceiptDocument document, {double pixelRatio = 3}) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    final boundary = GlobalKey();
    final page = ReceiptPage(document: document, issued: DateTime.now());
    await precacheImage(const AssetImage('assets/icon/app_icon.png'), context);
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -ReceiptPage.width * 4,
        top: 0,
        child: RepaintBoundary(key: boundary, child: page),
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

enum _Choice { image, text }
