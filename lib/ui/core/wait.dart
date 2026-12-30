import 'dart:async';

import 'package:flutter/material.dart';

class Wait extends StatefulWidget {
  const Wait({super.key});
  @override
  State<Wait> createState() => _WaitState();
}

class _WaitState extends State<Wait> {
  Timer? timer;
  bool show = false;
  @override
  void initState() {
    super.initState();
    timer = Timer(
      const Duration(milliseconds: 400),
      () => setState(() => show = true),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => show
      ? Center(
          child: CircularProgressIndicator.adaptive(
            value: MediaQuery.disableAnimationsOf(context) ? 0.5 : null,
          ),
        )
      : const SizedBox.shrink();
}
