import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../groups/group_faces.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';

class Face extends StatefulWidget {
  const Face(this.member, {super.key, this.size = 54, this.moving = false});
  final Member member;
  final double size;
  final bool moving;
  @override
  State<Face> createState() => _FaceState();
}

class _FaceState extends State<Face> with SingleTickerProviderStateMixin {
  late final motion = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: artwork.object('working').number('ms')),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate();
  }

  @override
  void didUpdateWidget(Face oldWidget) {
    super.didUpdateWidget(oldWidget);
    _animate();
  }

  void _animate() {
    if (widget.moving &&
        widget.member is! Room &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!motion.isAnimating) motion.repeat();
    } else {
      motion.stop();
      motion.value = 0;
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.member;
    if (m is Room) return GroupFaces(m, widget.size);
    final bytes = context.select<PhoneRepository, Uint8List?>(
      (r) => r.pictures[m.id],
    );
    final art = artwork;
    final face = m.face;
    final body =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="${art["viewBox"]}">${face.str('back')}<path d="${art["body"]}" fill="${face["color"]}"/>${face.str('front')}</svg>';
    final eyes =
        face['eyes'] as String? ??
        art
            .object('eyes')
            .object(widget.moving ? 'working' : 'idle')
            .str('svg');
    Widget portrait = Stack(
      fit: StackFit.expand,
      children: [SvgPicture.string(body), SvgPicture.string(eyes)],
    );
    if (m.id == 0) portrait = Image.asset(art.object('raphael').str('image'));
    if (bytes != null) {
      portrait = ClipOval(child: Image.memory(bytes, fit: BoxFit.cover));
    }
    final frames = art.object('working').rows('frames');
    final icon = ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: motion,
            child: portrait,
            builder: (context, child) {
              if (!motion.isAnimating) return child!;
              final index = frames
                  .lastIndexWhere((f) => (f['at']! as num) < motion.value)
                  .clamp(0, frames.length - 2);
              final a = frames[index], b = frames[index + 1];
              final start = (a['at']! as num).toDouble();
              final t = (motion.value - start) / ((b['at']! as num) - start);
              final from = a.object('values').list('scale'),
                  to = b.object('values').list('scale');
              double scale(int i) =>
                  (from[i]! as num) * (1 - t) + (to[i]! as num) * t;
              return Transform.scale(
                scaleX: scale(0),
                scaleY: scale(1),
                alignment: Alignment.bottomCenter,
                child: child,
              );
            },
          ),
        ),
      ),
    );
    if (!m.busy || widget.size < 42) return icon;
    return Stack(
      children: [
        icon,
        PositionedDirectional(
          bottom: 0,
          end: 0,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: positive,
              border: Border.all(color: context.colors.surface, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
