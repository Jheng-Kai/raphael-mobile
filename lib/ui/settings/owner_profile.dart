import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import 'owner_face.dart';
import 'owner_model.dart';

class OwnerProfile extends StatelessWidget {
  const OwnerProfile({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => OwnerModel(context.read()),
    child: Consumer<OwnerModel>(
      builder: (context, m, _) {
        final w = context.words;
        return ListPage(
          bar: sheetBar(
            context,
            w.profile,
            back: true,
            action: FilledButton(
              key: const Key('owner-save'),
              onPressed: !m.ready
                  ? null
                  : () async {
                      if (await m.save() && context.mounted) {
                        Navigator.pop(context);
                      }
                    },
              child: Text(w.save),
            ),
          ),
          padding: const EdgeInsets.all(gutter),
          children: [
            const ConnectionLine(),
            if (m.failed) Text(w.saveFailed),
            Center(
              child: Semantics(
                button: true,
                label: w.portrait,
                child: InkWell(
                  onTap: m.editable ? m.photo : null,
                  child: Stack(
                    children: [
                      OwnerFace(m.name, m.picture, size: 92),
                      if (m.editable)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor:
                                context.colors.surfaceContainerHigh,
                            child: Icon(
                              Lucide.edit,
                              color: context.colors.onSurface,
                              size: 18,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (m.editable && m.picture.isNotEmpty)
              TextButton(onPressed: m.removePhoto, child: Text(w.removePhoto)),
            const SizedBox(height: 22),
            Block([
              for (final name in [true, false])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: gutter),
                  child: TextField(
                    key: Key(name ? 'owner-name' : 'owner-about'),
                    controller: name ? m.owner : m.about,
                    readOnly: !m.editable,
                    minLines: name ? 1 : 4,
                    maxLines: name ? 1 : null,
                    decoration: InputDecoration(
                      labelText: name ? w.yourName : w.ownerAbout,
                    ),
                  ),
                ),
            ]),
          ],
        );
      },
    ),
  );
}
