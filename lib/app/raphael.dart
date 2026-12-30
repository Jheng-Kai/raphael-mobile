import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/repositories/phone_repository.dart';
import '../l10n/app_localizations.dart';
import '../ui/conversation/in_view.dart';
import '../ui/members/home.dart';
import '../ui/pairing/welcome.dart';
import 'theme.dart';

class Raphael extends StatefulWidget {
  const Raphael(this.repo, {super.key});
  final PhoneRepository repo;

  @override
  State<Raphael> createState() => _RaphaelState();
}

class _RaphaelState extends State<Raphael> {
  late final AppLifecycleListener listener;
  @override
  void initState() {
    super.initState();
    listener = AppLifecycleListener(
      onStateChange: (state) =>
          widget.repo.visibility(state == AppLifecycleState.resumed),
    );
    widget.repo.visibility(
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
    );
  }

  @override
  void dispose() {
    listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: widget.repo,
    child: Selector<PhoneRepository, (bool, Object?, Object?)>(
      selector: (_, r) => (r.paired, r.options['language'], r.options['theme']),
      builder: (_, state, child) => MaterialApp(
        key: ValueKey(state.$1),
        debugShowCheckedModeBanner: false,
        navigatorObservers: [pages],
        theme: phoneTheme(Brightness.light),
        darkTheme: phoneTheme(Brightness.dark),
        highContrastTheme: phoneTheme(Brightness.light, contrast: true),
        highContrastDarkTheme: phoneTheme(Brightness.dark, contrast: true),
        themeMode: ThemeMode.values.firstWhere(
          (m) => m.name == state.$3,
          orElse: () => ThemeMode.system,
        ),
        locale: AppLocalizations.supportedLocales
            .where((l) => l.toLanguageTag() == state.$2)
            .firstOrNull,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: state.$1 ? const Home() : const Welcome(),
      ),
    ),
  );
}
