import 'dart:typed_data';

import '../models/wire.dart';

typedef LiveFrame = ({Json header, Uint8List bytes});

abstract interface class Link {
  Future<String?> saved();
  Future<void> save(String? record);
  Future<void> open({String? code, String? record});
  Stream<String?> connections();
  Stream<Change> get events;
  Future<Json> request(String method, [Json params = const {}]);
  Future<void> protectPicture(bool value);
  Future<LiveFrame?> nextPicture();
  Future<void> stopPictures();
  Future<void> close();
}
