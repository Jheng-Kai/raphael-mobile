import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';

Json? _marks;
final _logos = <String, MemoryImage>{};
final providerMarks = rootBundle
    .loadString('assets/providers.json')
    .then((s) => _marks = decodeObject(s));

class ProviderMark extends StatelessWidget {
  const ProviderMark(this.provider, {super.key});
  final String provider;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 28,
    child: FutureBuilder(
      future: providerMarks,
      initialData: _marks,
      builder: (context, data) {
        final catalog = data.data ?? {};
        final name = provider
            .toLowerCase()
            .replaceAll(RegExp(r'[\s-]+'), '_')
            .replaceFirst(RegExp(r'_cn$'), '');
        final images = catalog.object('images');
        final key = catalog.object('aliases')[name] ?? name;
        final dark = context.colors.brightness == Brightness.dark;
        final image = images[dark ? '$key.dark' : key] ?? images[key];
        if (image is! String) return const Icon(Lucide.bot);
        if (image.trimLeft().startsWith('<')) {
          return SvgPicture.string(
            image,
            theme: SvgTheme(currentColor: context.colors.onSurface),
          );
        }
        return Image(
          image: _logos.putIfAbsent(
            image,
            () => MemoryImage(base64Decode(image)),
          ),
          excludeFromSemantics: true,
        );
      },
    ),
  );
}
