import 'dart:io';

import 'package:fliq/core/theme/app_type.dart';
import 'package:flutter/services.dart';

/// Loads the app's own font, so a layout test measures text as a phone does, not in the test font's square glyphs.
Future<void> loadInter() async {
  final inter = FontLoader(AppType.family);
  for (final weight in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(File('assets/fonts/Inter-$weight.ttf').readAsBytes().then(ByteData.sublistView));
  }
  await inter.load();
}
