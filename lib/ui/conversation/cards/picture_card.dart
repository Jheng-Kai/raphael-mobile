import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/lucide.dart';
import '../../../app/theme.dart';
import '../../../data/models/wire.dart';
import '../../../data/repositories/phone_repository.dart';
import '../../core/wait.dart';
import 'file_card.dart';

class PictureCard extends StatefulWidget {
  const PictureCard(this.file, {super.key});
  final Json file;
  @override
  State<PictureCard> createState() => _PictureCardState();
}

class _PictureCardState extends State<PictureCard> {
  late Future<File> file;
  @override
  void initState() {
    super.initState();
    file = context.read<PhoneRepository>().download(widget.file);
  }

  @override
  void didUpdateWidget(PictureCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file['id'] != widget.file['id']) {
      file = context.read<PhoneRepository>().download(widget.file);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: file,
    builder: (context, snapshot) {
      if (snapshot.hasError) return FileCard(widget.file);
      if (!snapshot.hasData) return const SizedBox(height: 120, child: Wait());
      final image = Image.file(
        snapshot.data!,
        semanticLabel: widget.file.str('name'),
        errorBuilder: (_, _, _) => FileCard(widget.file),
      );
      return InkWell(
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (context) => Theme(
              data: phoneTheme(Brightness.dark)
                  .copyWith(platform: Theme.of(context).platform),
              child: Scaffold(
                backgroundColor: pictureBackdrop,
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    InteractiveViewer(child: Center(child: image)),
                    Positioned(
                      top: 0,
                      right: gutter,
                      child: SafeArea(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Builder(
                              builder: (context) => IconButton.filledTonal(
                                tooltip: MaterialLocalizations.of(context)
                                    .shareButtonLabel,
                                icon: const Icon(Lucide.share),
                                onPressed: () => shareFile(
                                  context,
                                  snapshot.data!,
                                  widget.file,
                                ),
                              ),
                            ),
                            const SizedBox(width: gap),
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              style: TextButton.styleFrom(
                                backgroundColor: pictureButton,
                              ),
                              child: Text(
                                context.words.close,
                                style: context.type.labelLarge?.copyWith(
                                  color: pictureText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        child: image,
      );
    },
  );
}
