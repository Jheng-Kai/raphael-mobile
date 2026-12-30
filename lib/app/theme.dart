import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models/wire.dart';
import '../l10n/app_localizations.dart';
import 'lucide.dart';

extension Words on BuildContext {
  AppLocalizations get words => AppLocalizations.of(this)!;
  ColorScheme get colors => Theme.of(this).colorScheme;
  Color get inset => colors.brightness == Brightness.dark
      ? colors.surfaceContainerHigh
      : colors.surfaceContainerLowest;
  TextTheme get type => Theme.of(this).textTheme;
  Color get action =>
      colors.brightness == Brightness.dark ? actionColorDark : actionColor;
}

ThemeData sheetTheme(BuildContext context) {
  final base = Theme.of(context);
  if (base.brightness == Brightness.light) {
    return base.copyWith(
      appBarTheme: base.appBarTheme.copyWith(toolbarHeight: sheetBarHeight),
    );
  }
  final colors = base.colorScheme;
  final raised = colors.surfaceContainer;
  return base.copyWith(
    colorScheme: colors.copyWith(
      surface: raised,
      surfaceContainer: colors.surfaceContainerHigh,
      surfaceContainerLowest: const Color(0xff303030),
      surfaceContainerHigh: const Color(0xff393939),
    ),
    scaffoldBackgroundColor: raised,
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: raised,
      toolbarHeight: sheetBarHeight,
    ),
  );
}

Color dimBehind(BuildContext context) =>
    context.colors.brightness == Brightness.dark
    ? Colors.black54
    : sheetBarrier;

BoxDecoration fadeDown(Color color, {double solid = .47}) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [color, color.withValues(alpha: .93), color.withValues(alpha: 0)],
    stops: [0, solid, 1],
  ),
);

const sheetBarHeight = 76.0;
const sheetTitleSize = 24.0;
const brandSize = 38.0;
const timeSize = 14.0;
const emojiSize = 21.0;
const blockRadius = BorderRadius.all(Radius.circular(16));
const tagRadius = BorderRadius.all(Radius.circular(7));
const choiceRadius = BorderRadius.all(Radius.circular(13));
const sheetCorners = BorderRadius.all(Radius.circular(42));
const menuRadius = BorderRadius.all(Radius.circular(33));
const menuShadow = Color(0x3d000000);
const sheetBarrier = Color(0x33000000);
const pictureBackdrop = Colors.black;
const pictureButton = Color(0xff242424);
const pictureMenu = Color(0xffb3b3b3);
const pictureText = Colors.white;
const recordingColor = Color(0xffdf3030);
const mentionColor = Color(0xff3478ec);
const actionColor = Color(0xff2f69de);
const actionColorDark = Color(0xff6aa0ff);
const positive = Color(0xff30a963);
const messageWidth = 317.0;
const rowInset = 18.0;
const fieldRadius = BorderRadius.all(Radius.circular(26));
const quoteRadius = BorderRadius.all(Radius.circular(12));
const quoteBackground = Colors.black12;
const gutter = 16.0;
const iconIndent = 52.0;
const gap = 8.0;
const radius = BorderRadius.all(Radius.circular(20));
const pill = StadiumBorder();
const shadow = [
  BoxShadow(color: Color(0x1a000000), blurRadius: 30, offset: Offset(0, 6)),
];
const glassShadow = [
  BoxShadow(
    color: Color(0x1a000000),
    blurRadius: 30,
    blurStyle: BlurStyle.outer,
  ),
];
final glass = ImageFilter.blur(sigmaX: 8, sigmaY: 8);
const glassOpacity = .8;

ThemeData phoneTheme(Brightness brightness, {bool contrast = false}) {
  final apple = defaultTargetPlatform == TargetPlatform.iOS;
  final dark = brightness == Brightness.dark;
  final ink = dark ? Colors.white : Colors.black;
  final paper = dark ? const Color(0xff141414) : const Color(0xfffdfdfd);
  final muted = dark ? const Color(0xffa6a6a6) : const Color(0xff757575);
  final strong = dark ? const Color(0xffc7c7c7) : const Color(0xff595959);
  final scheme = ColorScheme.fromSeed(seedColor: ink, brightness: brightness)
      .copyWith(
        primary: ink,
        surfaceTint: Colors.transparent,
        onPrimary: paper,
        surface: paper,
        onSurface: ink,
        onSurfaceVariant: contrast ? strong : muted,
        surfaceContainerLowest: dark ? const Color(0xff202020) : Colors.white,
        secondaryContainer: dark
            ? const Color(0xff242424)
            : const Color(0xffefefef),
        onSecondaryContainer: ink,
        surfaceContainer: dark
            ? const Color(0xff1f1f1f)
            : const Color(0xfff2f2f2),
        surfaceContainerHigh: dark
            ? const Color(0xff2b2b2d)
            : const Color(0xffececec),
        outline: contrast
            ? strong
            : dark
            ? const Color(0xff7a7a7a)
            : const Color(0xffb3b3b3),
        outlineVariant: dark
            ? const Color(0xff343434)
            : const Color(0xffe1e1e1),
      );
  final theme = ThemeData(
    colorScheme: scheme,
    typography: Typography.material2021(
      platform: defaultTargetPlatform,
      englishLike: _spacing(Typography.englishLike2021, apple),
      dense: _spacing(Typography.dense2021),
      tall: _spacing(Typography.tall2021),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icon(Lucide.back, size: 28),
    ),
    scaffoldBackgroundColor: paper,
    dividerColor: scheme.outlineVariant,
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: muted,
      minTileHeight: 50,
      horizontalTitleGap: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: gutter),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shadowColor: menuShadow,
      shape: const RoundedSuperellipseBorder(borderRadius: menuRadius),
    ),
    iconTheme: IconThemeData(size: 21, color: ink),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      modalBackgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
    ),
    appBarTheme: AppBarTheme(backgroundColor: paper, scrolledUnderElevation: 0),
    textTheme: TextTheme(
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      titleSmall: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      bodyLarge: TextStyle(
        fontSize: 17,
        height: 1.3,
        fontWeight: FontWeight.w400,
        color: ink,
      ),
      labelLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      bodyMedium: TextStyle(fontSize: 17, height: 1.3, color: ink),
      bodySmall: TextStyle(fontSize: 15, height: 1.25, color: muted),
    ),
    inputDecorationTheme: const InputDecorationTheme(border: InputBorder.none),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(44, 44)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size.square(44)),
    ),
  );
  return theme.copyWith(
    listTileTheme: theme.listTileTheme.copyWith(
      subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
        letterSpacing: apple ? -.23 : 0,
      ),
    ),
  );
}

TextTheme _spacing(TextTheme text, [bool apple = false]) {
  TextStyle? space(TextStyle? style, [double tight = 0]) =>
      style?.copyWith(letterSpacing: apple ? tight : 0);
  return text.copyWith(
    displayLarge: space(text.displayLarge),
    displayMedium: space(text.displayMedium),
    displaySmall: space(text.displaySmall),
    headlineLarge: space(text.headlineLarge),
    headlineMedium: space(text.headlineMedium),
    headlineSmall: space(text.headlineSmall),
    titleLarge: space(text.titleLarge, -.45),
    titleMedium: space(text.titleMedium, -.43),
    titleSmall: space(text.titleSmall, -.23),
    bodyLarge: space(text.bodyLarge, -.43),
    bodyMedium: space(text.bodyMedium, -.43),
    bodySmall: space(text.bodySmall, -.23),
    labelLarge: space(text.labelLarge, -.31),
    labelMedium: space(text.labelMedium),
    labelSmall: space(text.labelSmall),
  );
}

late final Json artwork;
late final Json speechCatalog;

Future<void> loadArtwork() async {
  speechCatalog = decodeObject(
    await rootBundle.loadString('assets/speech.json'),
  );
  artwork = decodeObject(await rootBundle.loadString('assets/slimes.json'));
}

extension MemberColors on Member {
  Json get face {
    if (id == 0) return artwork.object('raphael');
    final defaults = artwork.list('defaults');
    final key = artwork.object('aliases')[avatar] ?? avatar;
    final faces = artwork.object('faces');
    return (faces[key] ?? faces[defaults[id.abs() % defaults.length]])! as Json;
  }

  Color accent(Brightness mode) {
    final channels = face.object('accent').list(mode.name).cast<int>();
    return Color.fromARGB(255, channels[0], channels[1], channels[2]);
  }

  Color get fill => Color(
    0xff000000 |
        int.parse(face.object('bubble').str('fill').substring(1), radix: 16),
  );
  Color get ink =>
      face.object('bubble')['words'] == 'dark' ? Colors.black : Colors.white;
}
