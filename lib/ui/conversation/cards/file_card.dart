import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/lucide.dart';
import '../../../app/theme.dart';
import '../../../data/models/wire.dart';
import '../../../data/repositories/phone_repository.dart';
import '../../core/matched.dart';
import '../../core/wait.dart';
import '../../core/sheet_bar.dart';
import '../../files/file_preview.dart';

Future<void> shareFile(BuildContext context, File file, Json info) async {
  final box = context.findRenderObject()! as RenderBox;
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: info.str('mime'))],
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}

class FileCard extends StatefulWidget {
  const FileCard(this.file, {super.key, this.query = ''});
  final String query;
  final Json file;
  @override
  State<FileCard> createState() => _FileCardState();
}

class _FileCardState extends State<FileCard> {
  bool busy = false, failed = false;
  Future<void> open() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final file = await context.read<PhoneRepository>().download(widget.file);
      if (!mounted) return;
      if (previewKind(widget.file) == PreviewKind.other) {
        await shareFile(context, file, widget.file);
      } else {
        await showPanel<void>(context, FilePreview(widget.file, file));
      }
    } on Exception {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.file.number('size');
    final display = size < 1024 ? '$size B' : '${(size / 1024).ceil()} KB';
    return InkWell(
      onTap: busy ? null : open,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Lucide.file, size: 32),
            const SizedBox(width: gap),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    matched(widget.file.str('name'), widget.query),
                    style: context.type.titleSmall,
                  ),
                  Text(
                    failed ? context.words.retry : display,
                    style: context.type.bodySmall,
                  ),
                ],
              ),
            ),
            if (busy) const SizedBox.square(dimension: 24, child: Wait()),
          ],
        ),
      ),
    );
  }
}
