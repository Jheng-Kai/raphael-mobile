import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class PreviewCamera extends MobileScannerPlatform {
  @override
  Stream<BarcodeCapture?> get barcodesStream => const Stream.empty();
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async =>
      const MobileScannerViewAttributes(
        cameraDirection: CameraFacing.back,
        currentTorchMode: TorchState.off,
        size: Size(393, 852),
      );
  @override
  Widget buildCameraView() => const ColoredBox(
    color: Colors.black,
    child: Center(child: Icon(Icons.qr_code_2, size: 180, color: Colors.white)),
  );
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<void> updateScanWindow(Rect? window) async {}
}
