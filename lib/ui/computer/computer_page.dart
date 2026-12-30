import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/face.dart';
import '../core/float_button.dart';
import 'computer_model.dart';
import 'live_picture.dart';
import 'remote_keyboard.dart';

class ComputerPage extends StatelessWidget {
  const ComputerPage(this.member, this.thread, {super.key});
  final Member member;
  final Thread thread;
  @override
  Widget build(BuildContext context) {
    final w = context.words;
    final route = ModalRoute.of(context)!;
    final pale =
        Theme.of(context).platform == TargetPlatform.iOS &&
        context.colors.brightness == Brightness.light;
    void leave() {
      if (!route.isActive || !context.mounted) return;
      Navigator.of(context).popUntil((r) => r == route);
      if (!route.isFirst) Navigator.of(context).pop();
    }

    return ChangeNotifierProvider(
      create: (context) => ComputerModel(context.read(), thread, leave),
      child: Theme(
        data: phoneTheme(Brightness.dark).copyWith(
          platform: Theme.of(context).platform,
          textTheme: context.type.apply(
            bodyColor: pictureText,
            displayColor: pictureText,
          ),
        ),
        child: Consumer<ComputerModel>(
          builder: (context, m, _) {
            Widget entry(IconData icon, String text, {bool active = true}) {
              final menuText = (pale ? pictureBackdrop : pictureText)
                  .withValues(alpha: active ? 1 : .38);
              return Row(
                children: [
                  Icon(icon, size: 20, color: menuText),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      text,
                      style: context.type.bodyMedium?.copyWith(color: menuText),
                    ),
                  ),
                ],
              );
            }

            Future<void> keyboard() async {
              if (!m.held) {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog.adaptive(
                    title: Text(w.takeControl, style: context.type.titleMedium),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(w.cancel),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(w.takeControl),
                      ),
                    ],
                  ),
                );
                if (yes != true || !context.mounted) return;
                await m.take(true);
              }
              if (m.ready) {
                m.keyboard = !m.keyboard;
                m.refresh();
              }
            }

            return PopScope<void>(
              onPopInvokedWithResult: (popped, _) {
                if (popped) unawaited(m.close());
              },
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle.light,
                child: Scaffold(
                  backgroundColor: pictureBackdrop,
                  body: Stack(
                    fit: StackFit.expand,
                    children: [
                      LivePicture(context.words.nameOf(member)),
                      Positioned(
                        top: 0,
                        left: rowInset,
                        right: rowInset,
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                FloatButton(
                                  w.back,
                                  const BackButtonIcon(),
                                  leave,
                                ),
                                const SizedBox(width: 12),
                                Face(member, size: 30),
                                const SizedBox(width: gap),
                                Expanded(
                                  child: Text(
                                    context.words.nameOf(member),
                                    style: context.type.titleMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (m.allowed)
                                  FloatButton(
                                    w.keyboard,
                                    Icon(
                                      m.keyboard
                                          ? Lucide.keyboardOff
                                          : Lucide.keyboard,
                                    ),
                                    keyboard,
                                  )
                                else
                                  IconButton(
                                    tooltip: w.keyboard,
                                    onPressed: null,
                                    style: IconButton.styleFrom(
                                      disabledBackgroundColor: pictureButton,
                                    ),
                                    icon: const Icon(Lucide.keyboard),
                                  ),
                                const SizedBox(width: gap),
                                PopupMenuButton<String>(
                                  tooltip: w.more,
                                  color: pale ? pictureMenu : pictureButton,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 250,
                                  ),
                                  onSelected: (value) async {
                                    switch (value) {
                                      case 'take':
                                        await m.take(!m.held);
                                      case 'paste':
                                        await m.paste();
                                      case 'center':
                                        if (m.ready) {
                                          m.move(m.size.center(Offset.zero));
                                        }
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'take',
                                      enabled: m.allowed && !m.busy,
                                      child: entry(
                                        m.held ? Lucide.check : Lucide.mouse,
                                        m.held ? w.giveBack : w.takeControl,
                                        active: m.allowed && !m.busy,
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'paste',
                                      enabled: m.ready,
                                      child: entry(
                                        Lucide.paste,
                                        w.paste,
                                        active: m.ready,
                                      ),
                                    ),
                                    if (m.held)
                                      PopupMenuItem(
                                        value: 'center',
                                        child: entry(Lucide.fit, w.recenter),
                                      ),
                                  ],
                                  icon: const Icon(Lucide.more),
                                  style: IconButton.styleFrom(
                                    backgroundColor: pictureButton,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (m.keyboard && m.held)
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: SafeArea(top: false, child: RemoteKeyboard()),
                        ),
                      if (m.held && !m.keyboard)
                        Positioned(
                          bottom: 12,
                          left: 0,
                          right: 0,
                          child: SafeArea(
                            top: false,
                            child: Center(
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  backgroundColor: pictureButton,
                                ),
                                onPressed: () => m.take(false),
                                label: Text(w.giveBack),
                                icon: const Icon(Lucide.mouse),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
