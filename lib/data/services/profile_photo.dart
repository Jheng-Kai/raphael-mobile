import 'dart:convert';
import 'dart:ui';

import 'package:image_picker/image_picker.dart';

Future<String?> profilePhoto() async {
  final photo = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    requestFullMetadata: false,
    maxWidth: 720,
    maxHeight: 720,
  );
  if (photo == null) return null;
  final codec = await instantiateImageCodec(await photo.readAsBytes());
  try {
    final image = (await codec.getNextFrame()).image;
    final recorder = PictureRecorder();
    final bounds = Size(image.width.toDouble(), image.height.toDouble());
    const side = 256;
    try {
      Canvas(recorder).drawImageRect(
        image,
        Rect.fromCenter(
          center: bounds.center(Offset.zero),
          width: bounds.shortestSide,
          height: bounds.shortestSide,
        ),
        const Rect.fromLTWH(0, 0, 256, 256),
        Paint()..filterQuality = FilterQuality.high,
      );
    } finally {
      image.dispose();
    }
    final picture = recorder.endRecording();
    try {
      final framed = await picture.toImage(side, side);
      try {
        final bytes = await framed.toByteData(format: ImageByteFormat.png);
        if (bytes == null) throw const FormatException();
        return 'data:image/png;base64,${base64Encode(bytes.buffer.asUint8List())}';
      } finally {
        framed.dispose();
      }
    } finally {
      picture.dispose();
    }
  } finally {
    codec.dispose();
  }
}
