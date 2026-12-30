import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/block.dart';
import '../core/face.dart';

class Look extends StatelessWidget {
  const Look(this.avatar, this.choose, {super.key});
  final String avatar;
  final ValueChanged<String>? choose;
  @override
  Widget build(BuildContext context) {
    final names = artwork.object('faces').keys.toList();
    final faces = [...names];
    final first = faces.indexOf(avatar);
    if (first > 0) faces.insert(0, faces.removeAt(first));
    return Block([
      SizedBox(
        height: 116,
        child: GridView.count(
          scrollDirection: Axis.horizontal,
          crossAxisCount: 2,
          padding: const EdgeInsets.all(6),
          children: [
            for (final key in faces)
              Semantics(
                button: true,
                selected: key == avatar,
                label: '${context.words.portrait} ${names.indexOf(key) + 1}',
                child: InkWell(
                  onTap: choose == null ? null : () => choose!(key),
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    decoration: ShapeDecoration(
                      shape: CircleBorder(
                        side: key == avatar
                            ? BorderSide(color: context.colors.outline)
                            : BorderSide.none,
                      ),
                    ),
                    child: Center(
                      child: Face(Member({'id': -1, 'avatar': key}), size: 39),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      ListTile(
        textColor: context.action,
        title: Text(context.words.resetLook),
        onTap: choose == null ? null : () => choose!(''),
      ),
    ]);
  }
}
