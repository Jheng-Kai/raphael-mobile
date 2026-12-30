import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import 'computer_model.dart';

class RemoteKeyboard extends StatefulWidget {
  const RemoteKeyboard({super.key});
  @override
  State<RemoteKeyboard> createState() => _RemoteKeyboardState();
}

class _RemoteKeyboardState extends State<RemoteKeyboard> {
  static const anchor = '\u200b';
  final field = TextEditingController(text: anchor);
  final focus = FocusNode();
  @override
  void initState() {
    super.initState();
    field.addListener(edit);
  }

  void edit() {
    final value = field.value;
    if (!value.composing.isCollapsed || value.text == anchor) return;
    final m = context.read<ComputerModel>();
    if (value.text.isEmpty) {
      m.key('Backspace');
    } else {
      m.type(value.text.replaceFirst(anchor, ''));
    }
    field.value = const TextEditingValue(
      text: anchor,
      selection: TextSelection.collapsed(offset: 1),
    );
  }

  @override
  void dispose() {
    field.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = context.watch<ComputerModel>();
    return SizedBox(
      height: 48,
      child: Stack(
        children: [
          SizedBox(
            width: 1,
            height: 1,
            child: TextField(
              controller: field,
              focusNode: focus,
              autofocus: true,
              obscureText: true,
              showCursor: false,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(hintText: context.words.keyboard),
              onSubmitted: (_) {
                m.key('Enter');
                focus.requestFocus();
              },
            ),
          ),
          ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final (key, name) in [
                ('Escape', 'Esc'),
                ('Tab', 'Tab'),
                ('Control', 'Ctrl'),
              ])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: gap),
                  child: TextButton(
                    onPressed: () {
                      if (key == 'Control') {
                        m.controlKey = !m.controlKey;
                        m.refresh();
                      } else {
                        m.key(key);
                      }
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: key == 'Control' && m.controlKey
                          ? mentionColor
                          : pictureButton,
                    ),
                    child: Text(name),
                  ),
                ),
              for (final (key, name, icon) in [
                ('ArrowLeft', '←', Lucide.arrowLeft),
                ('ArrowUp', '↑', Lucide.arrowUp),
                ('ArrowDown', '↓', Lucide.arrowDown),
                ('ArrowRight', '→', Lucide.arrowRight),
              ])
                IconButton(
                  tooltip: name,
                  onPressed: () => m.key(key),
                  icon: Icon(icon),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
