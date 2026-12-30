import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../conversation/cards/file_card.dart';
import '../core/float_button.dart';
import '../core/markdown.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';

enum PreviewKind { picture, pdf, markdown, text, other }

PreviewKind previewKind(Json info) {
  final mime = info.str('mime'), name = info.str('name').toLowerCase();
  if (mime.startsWith('image/')) return PreviewKind.picture;
  if (mime == 'application/pdf' || name.endsWith('.pdf')) {
    return PreviewKind.pdf;
  }
  if (mime == 'text/markdown' ||
      name.endsWith('.md') ||
      name.endsWith('.markdown')) {
    return PreviewKind.markdown;
  }
  if (mime.startsWith('text/') || name.endsWith('.txt')) {
    return PreviewKind.text;
  }
  return PreviewKind.other;
}

class FilePreview extends StatefulWidget {
  const FilePreview(this.info, this.file, {super.key});
  final Json info;
  final File file;
  @override
  State<FilePreview> createState() => _FilePreviewState();
}

class _FilePreviewState extends State<FilePreview> {
  late final Future<String> text = widget.file.readAsString();

  @override
  Widget build(BuildContext context) {
    final info = widget.info, file = widget.file;
    final kind = previewKind(info);
    final name = info.str('name');
    return Scaffold(
      appBar: sheetBar(
        context,
        name,
        action: Builder(
          builder: (context) => FloatButton(
            MaterialLocalizations.of(context).shareButtonLabel,
            const Icon(Lucide.share),
            () => shareFile(context, file, info),
          ),
        ),
      ),
      body: switch (kind) {
        PreviewKind.pdf => PdfViewer.file(file.path),
        PreviewKind.picture => InteractiveViewer(
          child: Center(child: Image.file(file, semanticLabel: name)),
        ),
        _ => FutureBuilder(
          future: text,
          builder: (context, s) {
            if (s.hasError) {
              return Center(child: Text(context.words.openOnComputer));
            }
            if (!s.hasData) return const Wait();
            if (s.data!.isEmpty) {
              return Center(child: Text(context.words.emptyFile));
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.all(gutter),
              child: kind == PreviewKind.markdown
                  ? Markdown(s.data!, selectable: true)
                  : SelectableText(s.data!),
            );
          },
        ),
      },
    );
  }
}
