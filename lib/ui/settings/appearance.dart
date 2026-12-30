import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../core/sheet_bar.dart';
import 'settings_model.dart';

class Appearance extends StatelessWidget {
  const Appearance({super.key});
  static Map<String, String> labels(BuildContext context) => {
    'system': context.words.system,
    'light': context.words.light,
    'dark': context.words.dark,
  };

  @override
  Widget build(BuildContext context) {
    final m = context.watch<SettingsModel>();
    return Scaffold(
      appBar: sheetBar(context, context.words.appearance, back: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 38, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, option) in labels(context).entries.indexed) ...[
              if (i > 0) const SizedBox(width: gap),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final selected = option.key == m.selected('theme');
                    final color = selected
                        ? context.colors.onSurface
                        : context.colors.onSurfaceVariant;
                    return Semantics(
                      selected: selected,
                      button: true,
                      child: InkWell(
                        borderRadius: blockRadius,
                        onTap: () => m.choose('theme', option.key),
                        child: Column(
                          children: [
                            Container(
                              height: 76,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? context.colors.surfaceContainerHigh
                                    : context.colors.surface,
                                border: Border.all(
                                  color: selected
                                      ? Colors.transparent
                                      : context.colors.outlineVariant,
                                ),
                                borderRadius: blockRadius,
                              ),
                              child: Icon(
                                [Lucide.contrast, Lucide.sun, Lucide.moon][i],
                                size: 27,
                                color: color,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              option.value,
                              textAlign: TextAlign.center,
                              style: context.type.bodySmall?.copyWith(
                                color: color,
                                fontWeight: selected
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
