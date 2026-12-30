import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import 'message.dart';

class Unsent extends StatelessWidget {
  const Unsent(this.item, {super.key, this.side = false});
  final Json item;
  final bool side;
  @override
  Widget build(BuildContext context) {
    final repo = context.watch<PhoneRepository>(), w = context.words;
    final id = item.str('request_id');
    final text = item.str(side ? 'question' : 'text');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Message(
          text.isEmpty ? item.rows('attachments').first.str('name') : text,
          mine: true,
          side: side,
        ),
        if (repo.failed.contains(id))
          TextButton(onPressed: () => repo.retry(id), child: Text(w.retry))
        else
          Text(w.queued, style: context.type.bodySmall),
      ],
    );
  }
}
