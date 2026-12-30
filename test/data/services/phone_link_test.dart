import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/services/phone_link.dart';

void main() {
  test('a new installation starts unpaired', () async {
    FlutterSecureStorage.setMockInitialValues({'pair': 'earlier'});
    final directory = await Directory.systemTemp.createTemp('phone');
    addTearDown(() => directory.delete(recursive: true));
    final database = File('${directory.path}/conversations.sqlite');
    await database.create();
    await PhoneLink.database(directory.path);
    expect(await PhoneLink().saved(), 'earlier');
    await database.delete();
    await PhoneLink.database(directory.path);
    expect(await PhoneLink().saved(), isNull);
  });
}
