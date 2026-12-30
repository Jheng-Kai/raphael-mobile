import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';

Widget phoneApp(
  PhoneRepository repo,
  Widget home, {
  Locale? locale,
  TargetPlatform? platform,
}) => ChangeNotifierProvider.value(
  value: repo,
  child: MaterialApp(
    theme: phoneTheme(Brightness.dark).copyWith(platform: platform),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);
