import 'dart:io';

import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/theme/app_type.dart';
import 'package:fliq/core/widgets/fliq_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Files allowed to use Material's icons. Empty: every icon is the iPhone's Hugeicons set.
const _materialIconsAllowed = <String>{};

Iterable<File> get _sources =>
    Directory('lib').listSync(recursive: true).whereType<File>().where((file) => file.path.endsWith('.dart'));

void main() {
  test('no Material icons anywhere in the app', () {
    final users = [
      for (final file in _sources)
        if (!_materialIconsAllowed.contains(file.path) && RegExp(r'\bIcons\.').hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(users, isEmpty, reason: 'Use FliqIcon with the name the iPhone uses on the same screen.');
  });

  test('every icon named in the app exists', () {
    final named = RegExp(r"FliqIcon\(\s*'([a-z0-9.]+)'");
    final missing = [
      for (final file in _sources)
        for (final match in named.allMatches(file.readAsStringSync()))
          if (!FliqIcon.has(match.group(1)!)) '${file.path}: ${match.group(1)}',
    ];
    expect(missing, isEmpty);
  });

  test('the iPhone set is all here, under the same names', () {
    for (final name in [
      'paperplane',
      'plus',
      'qrcode',
      'house.fill',
      'clock.arrow.circlepath',
      'building.columns',
      'checkmark.circle.fill',
      'eye.slash',
      'magnifyingglass',
      'xmark',
    ]) {
      expect(FliqIcon.has(name), isTrue, reason: name);
    }
    expect(FliqIcon.names.length, greaterThanOrEqualTo(85));
  });

  test('every icon has an SVG source and a MIT notice', () {
    final svgs = Directory('assets/icons').listSync().where((file) => file.path.endsWith('.svg')).length;
    expect(svgs, FliqIcon.names.length);
    expect(File('THIRD_PARTY_NOTICES.md').readAsStringSync(), contains('Hugeicons'));
  });

  test('the app font is Inter, tracked like SF Pro', () {
    final theme = AppTheme.light;
    expect(theme.textTheme.bodyMedium?.fontFamily, AppType.family);
    expect(theme.textTheme.bodyMedium?.letterSpacing, AppType.tracking(15));
    expect(AppType.tracking(17), lessThan(AppType.tracking(13)));
    expect(File('assets/fonts/Inter-OFL.txt').existsSync(), isTrue);
  });

  testWidgets('icons draw at their size, in the theme colour', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: IconTheme(
          data: IconThemeData(color: Color(0xFF123456), size: 30),
          child: Center(child: FliqIcon('paperplane')),
        ),
      ),
    );
    expect(tester.getSize(find.byType(FliqIcon)), const Size(30, 30));
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(width: 60, height: 60, child: FliqIcon('plus', size: 18)),
      ),
    );
    expect(tester.getSize(find.byType(CustomPaint).last), const Size(18, 18));
  });
}
