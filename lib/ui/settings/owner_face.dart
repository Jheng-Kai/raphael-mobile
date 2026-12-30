import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';

class OwnerFace extends StatefulWidget {
  const OwnerFace(this.name, this.photo, {required this.size, super.key});
  final String name, photo;
  final double size;
  @override
  State<OwnerFace> createState() => _OwnerFaceState();
}

class _OwnerFaceState extends State<OwnerFace> {
  late Uint8List? picture = decoded();

  Uint8List? decoded() =>
      widget.photo.isEmpty ? null : base64Decode(widget.photo.split(',').last);

  @override
  void didUpdateWidget(OwnerFace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo != widget.photo) picture = decoded();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.name, size = widget.size;
    Widget initials() => name.trim().isEmpty
        ? const Icon(Lucide.person)
        : Text(
            name
                .trim()
                .split(RegExp(r'\s+'))
                .take(2)
                .map((s) => s.characters.first)
                .join()
                .toUpperCase(),
            style: context.type.titleSmall,
            maxLines: 1,
          );
    return ExcludeSemantics(
      child: ClipOval(
        child: ColoredBox(
          color: context.colors.surfaceContainerHigh,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: switch (picture) {
                null => initials(),
                final bytes => Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  width: size,
                  height: size,
                  errorBuilder: (_, _, _) => initials(),
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}
