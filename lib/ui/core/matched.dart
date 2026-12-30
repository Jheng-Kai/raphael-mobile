import 'package:flutter/material.dart';

TextSpan matched(String text, String query, {int? before}) {
  final index = query.isEmpty ? -1 : text.toLowerCase().indexOf(query);
  final end = index + query.length;
  if (index < 0 || end > text.length) return TextSpan(text: text);
  final start = text.substring(0, index);
  return TextSpan(
    children: [
      TextSpan(
        text: before != null && start.characters.length > before
            ? '…${start.characters.takeLast(before)}'
            : start,
      ),
      TextSpan(
        text: text.substring(index, end),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      TextSpan(text: text.substring(end)),
    ],
  );
}
