import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/face.dart';

class GroupFaces extends StatelessWidget {
  const GroupFaces(this.room, this.size, {super.key});
  final Room room;
  final double size;
  @override
  Widget build(BuildContext context) {
    final people = context
        .watch<PhoneRepository>()
        .participants(room)
        .take(3)
        .toList();
    final places = people.length < 3
        ? [Alignment.topLeft, Alignment.bottomRight]
        : [Alignment.topCenter, Alignment.bottomLeft, Alignment.bottomRight];
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          for (final (i, m) in people.indexed)
            Align(
              alignment: places[i],
              child: Face(m, size: size * (people.length < 3 ? .63 : .54)),
            ),
        ],
      ),
    );
  }
}
