import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app/raphael.dart';
import 'data/repositories/phone_repository.dart';
import 'data/services/phone_link.dart';
import 'app/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadArtwork();
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('emojibase-data', 'assets/licenses/emojibase-data.txt'),
      ('lucide', 'assets/licenses/lucide.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString(file));
    }
  });
  final repo = PhoneRepository(PhoneLink(), await PhoneLink.initialize());
  repo.timeZone = await PhoneLink.timeZone();
  repo.zones = await PhoneLink.zones();
  repo.version = (await PackageInfo.fromPlatform()).version;
  await repo.start();
  runApp(Raphael(repo));
}
