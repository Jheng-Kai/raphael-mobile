import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/face.dart';
import '../core/wait.dart';
import 'pairing_model.dart';
import 'scanner.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => PairingModel(context.read()),
    child: Consumer<PairingModel>(
      builder: (context, model, _) {
        final w = context.words;
        final error = switch (model.error) {
          'expired' => w.expiredCode,
          'unauthorized' => w.usedCode,
          'phone_older' || 'computer_older' => w.updateToConnect,
          null => null,
          _ => w.retry,
        };
        return Scaffold(
          body: LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth;
              final height = box.maxHeight;
              final compact =
                  height < 600 ||
                  MediaQuery.textScalerOf(context).scale(brandSize) > width / 6;
              Widget slime(
                int id,
                double x,
                double y,
                double size,
                double angle,
              ) {
                final edge = size * (compact ? 0.64 : 1.0);
                return Positioned(
                  left: width * x - edge / 2,
                  top: height * y - edge / 2,
                  child: Transform.rotate(
                    angle: angle,
                    child: Face(Member({'id': id}), size: edge),
                  ),
                );
              }

              return Stack(
                children: [
                  slime(5, .24, .21, 92, .22),
                  slime(8, .61, .20, 70, -.2),
                  slime(4, .92, .33, 68, .45),
                  slime(1, .03, .38, 70, .48),
                  slime(9, 1.02, .52, 85, -.4),
                  slime(3, 0, .57, 95, -.48),
                  if (!compact) ...[
                    slime(6, .93, .69, 68, .15),
                    slime(7, .14, .75, 74, .15),
                    slime(2, .53, .75, 91, .4),
                  ],
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment(0, compact ? -.28 : -.08),
                      child: Text(
                        w.raphael,
                        textAlign: TextAlign.center,
                        style: context.type.headlineLarge?.copyWith(
                          fontSize: brandSize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(30, 0, 30, 10),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (model.waiting) ...[
                              Text(
                                w.waitingForApproval,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 44, child: Wait()),
                              TextButton(
                                onPressed: model.cancel,
                                child: Text(w.cancel),
                              ),
                            ] else ...[
                              if (error != null)
                                Semantics(
                                  liveRegion: true,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      error,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              DecoratedBox(
                                decoration: const ShapeDecoration(
                                  shape: pill,
                                  shadows: shadow,
                                ),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: () async {
                                      final code = await Navigator.push<String>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const Scanner(),
                                        ),
                                      );
                                      if (code != null && context.mounted) {
                                        await model.scan(code);
                                      }
                                    },
                                    child: Text(
                                      error == null ? w.scanCode : w.scanAgain,
                                    ),
                                  ),
                                ),
                              ),
                              TextButton(
                                key: const Key('paste'),
                                onPressed: model.paste,
                                child: Text(
                                  w.pasteCode,
                                  style: context.type.bodySmall,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    ),
  );
}
