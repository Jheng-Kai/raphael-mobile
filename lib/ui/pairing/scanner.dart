import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/theme.dart';
import '../core/sheet_bar.dart';

class Scanner extends StatefulWidget {
  const Scanner({super.key});
  @override
  State<Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<Scanner> {
  final camera = MobileScannerController(
    formats: [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool read = false;
  @override
  void dispose() {
    camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: sheetBar(context, context.words.scanCode),
    body: MobileScanner(
      controller: camera,
      errorBuilder: (_, error) => Center(
        child: TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.words.back),
        ),
      ),
      onDetect: (capture) {
        final value = capture.barcodes.firstOrNull?.rawValue;
        if (!read && value != null) {
          read = true;
          Navigator.pop(context, value);
        }
      },
    ),
  );
}
