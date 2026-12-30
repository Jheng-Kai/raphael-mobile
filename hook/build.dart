import 'package:code_assets/code_assets.dart';
import 'package:flutter_rust_bridge_hooks/flutter_rust_bridge_hooks.dart';

Future<void> main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets ||
      !{OS.android, OS.iOS}.contains(input.config.code.targetOS)) {
    return;
  }
  await const FlutterRustBridgeNativeAssetsBuilder(
    extraCargoBuildArgs: ['--lib', '--locked'],
  ).run(input: input, output: output);
});
