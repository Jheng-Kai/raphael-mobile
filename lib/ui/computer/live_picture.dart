import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../core/wait.dart';
import 'computer_model.dart';
import 'trackpad.dart';

class LivePicture extends StatelessWidget {
  const LivePicture(this.name, {super.key});
  final String name;
  @override
  Widget build(BuildContext context) {
    final m = context.watch<ComputerModel>();
    final image = m.image;
    if (image == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(dimension: 20, child: Wait()),
            const SizedBox(height: gutter),
            Text(
              m.failed ? context.words.desktopLost : context.words.connecting,
              style: context.type.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    final p = m.pointer;
    return Semantics(
      label: context.words.screenOf(name),
      image: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            key: ValueKey(m.held),
            panEnabled: !m.held,
            scaleEnabled: !m.held,
            child: Center(
              child: AspectRatio(
                aspectRatio: m.size.aspectRatio,
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    fit: StackFit.expand,
                    children: [
                      RawImage(image: image, fit: BoxFit.contain),
                      if (p != null)
                        Positioned(
                          left: p.dx * box.maxWidth / m.size.width,
                          top: p.dy * box.maxHeight / m.size.height,
                          child: Transform.rotate(
                            angle: -0.6,
                            child: const Icon(
                              Icons.navigation_rounded,
                              color: pictureBackdrop,
                              size: 18,
                              shadows: [
                                Shadow(blurRadius: 3, color: pictureText),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (m.ready) Trackpad(m),
        ],
      ),
    );
  }
}
