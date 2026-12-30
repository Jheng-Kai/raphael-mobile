import 'dart:typed_data';

import 'package:record/record.dart';

class Microphone {
  final recorder = AudioRecorder();
  Stream<void> get interruptions => recorder
      .onStateChanged()
      .where((s) => s == RecordState.pause || s == RecordState.stop)
      .map((_) {});
  Future<bool> permission() => recorder.hasPermission();
  Future<Stream<Uint8List>> start() => recorder.startStream(
    const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: 16000,
      numChannels: 1,
    ),
  );
  Future<void> stop() async {
    await recorder.stop();
  }

  Future<void> cancel() => recorder.cancel();
  Future<void> dispose() => recorder.dispose();
}
