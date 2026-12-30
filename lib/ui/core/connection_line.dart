import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../data/repositories/phone_repository.dart';

class ConnectionLine extends StatelessWidget {
  const ConnectionLine({super.key});
  @override
  Widget build(BuildContext context) {
    final (state, problem) = context.select(
      (PhoneRepository r) => (r.state, r.problem),
    );
    if (state == LinkState.connected) return const SizedBox.shrink();
    final w = context.words;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: gap),
        child: Text(
          {'phone_older', 'computer_older'}.contains(problem)
              ? w.updateToConnect
              : state == LinkState.connecting
              ? w.connecting
              : w.offline,
          style: context.type.bodySmall,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
