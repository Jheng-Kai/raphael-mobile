import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'computer_model.dart';

class Trackpad extends StatefulWidget {
  const Trackpad(this.model, {super.key});
  final ComputerModel model;
  @override
  State<Trackpad> createState() => _TrackpadState();
}

class _TrackpadState extends State<Trackpad> {
  final fingers = <int, Offset>{};
  Timer? hold;
  Duration? lastTap;
  Offset origin = Offset.zero, wheel = Offset.zero;
  bool moving = false, dragging = false, secondTap = false, scrolling = false;
  ComputerModel get m => widget.model;

  void down(PointerDownEvent e) {
    fingers[e.pointer] = e.localPosition;
    if (fingers.length > 1) {
      hold?.cancel();
      moving = scrolling = true;
      wheel = Offset.zero;
      if (dragging) {
        m.mouse('up');
        dragging = false;
      }
      return;
    }
    final previous = lastTap;
    lastTap = null;
    secondTap =
        previous != null &&
        e.timeStamp - previous < kDoubleTapTimeout &&
        (e.localPosition - origin).distance < kDoubleTapSlop;
    moving = scrolling = false;
    origin = e.localPosition;
    hold = Timer(kLongPressTimeout, () {
      moving = true;
      m.mouse('click', button: 'right');
    });
  }

  void move(PointerMoveEvent e) {
    final from = fingers[e.pointer];
    if (from == null || !m.ready) return;
    fingers[e.pointer] = e.localPosition;
    final delta = e.localPosition - from;
    if (fingers.length > 1) {
      wheel -= delta / fingers.length.toDouble();
      final x = wheel.dx.abs() >= kTouchSlop ? wheel.dx.sign.toInt() : 0;
      final y = wheel.dy.abs() >= kTouchSlop ? wheel.dy.sign.toInt() : 0;
      if (x != 0 || y != 0) {
        m.mouse('scroll', dx: x, dy: y);
        wheel -= Offset(x * kTouchSlop, y * kTouchSlop);
      }
      return;
    }
    if (scrolling) return;
    if (!moving) {
      if ((e.localPosition - origin).distance < kTouchSlop) return;
      moving = true;
      hold?.cancel();
      if (secondTap) {
        dragging = true;
        m.mouse('down');
      }
    }
    final size = context.size!;
    final source = m.size;
    final factor = source.width / size.width > source.height / size.height
        ? source.width / size.width
        : source.height / size.height;
    m.move((m.pointer ?? source.center(Offset.zero)) + delta * factor);
  }

  void up(PointerEvent e) {
    fingers.remove(e.pointer);
    hold?.cancel();
    if (fingers.isNotEmpty) return;
    if (dragging) {
      m.mouse('up');
      dragging = false;
    } else if (!moving && e is PointerUpEvent) {
      m.mouse('click');
      lastTap = e.timeStamp;
    }
  }

  @override
  void dispose() {
    hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: down,
    onPointerMove: move,
    onPointerUp: up,
    onPointerCancel: up,
  );
}
