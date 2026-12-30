import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';

void main() {
  for (final (platform, locale, spacing) in [
    (TargetPlatform.iOS, const Locale('en'), -.43),
    (TargetPlatform.iOS, const Locale('zh', 'TW'), 0.0),
    (TargetPlatform.android, const Locale('en'), 0.0),
  ]) {
    testWidgets('letters are spaced for ${platform.name} $locale', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      late TextTheme type;
      await tester.pumpWidget(
        MaterialApp(
          theme: phoneTheme(Brightness.light),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              type = context.type;
              return const SizedBox();
            },
          ),
        ),
      );
      debugDefaultTargetPlatformOverride = null;
      expect(type.bodyMedium!.letterSpacing, spacing);
      expect(type.titleMedium!.letterSpacing, spacing);
    });
  }

  test('higher contrast keeps every grey readable', () {
    for (final mode in Brightness.values) {
      final colors = phoneTheme(mode, contrast: true).colorScheme;
      final paper = colors.surfaceContainer.computeLuminance();
      for (final grey in [colors.outline, colors.onSurfaceVariant]) {
        final ink = grey.computeLuminance();
        final ratio = ink > paper
            ? (ink + .05) / (paper + .05)
            : (paper + .05) / (ink + .05);
        expect(ratio, greaterThan(4.5));
      }
    }
  });
}
