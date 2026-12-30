import 'package:flutter/material.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';

InputDecoration searchField(BuildContext context, String hint) =>
    InputDecoration(
      hintText: hint,
      hintStyle: context.type.bodyMedium?.copyWith(
        color: context.colors.outline,
      ),
      filled: true,
      fillColor: context.colors.surfaceContainer,
      prefixIcon: const Icon(Lucide.search, size: 20),
      prefixIconConstraints: const BoxConstraints(minWidth: 40),
      contentPadding: const EdgeInsets.symmetric(vertical: 11),
      isDense: true,
      border: const OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide.none,
      ),
    );
