<div align="center">

<img src="assets/raphael.png" width="96" alt="Raphael">

# Raphael for phones

**Your members, from anywhere, on your own computer.**

English &nbsp;·&nbsp; [繁體中文](README.zh-TW.md) &nbsp;·&nbsp; [简体中文](README.zh-CN.md)

[![CI](https://github.com/Jheng-Kai/raphael-mobile/actions/workflows/ci.yml/badge.svg)](https://github.com/Jheng-Kai/raphael-mobile/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MIT-22a06b)](LICENSE)

</div>

The phone app of [Raphael](https://github.com/Jheng-Kai/Raphael) for iPhone and Android. Chat with your members, answer
what they ask, follow their work and watch their screen. The work itself stays on your computer, and the phone connects
to it directly, sealed end to end. There is no account and no server that stores your messages.

The app is not in the stores yet, and it needs a desktop version with phone pairing, which is not released yet.

## Build it

You need [Flutter 3.47.1](https://docs.flutter.dev/install), [rustup](https://rustup.rs), Node.js 22 and Python 3.12
or newer, with Android Studio for Android or a Mac with Xcode 26 for iPhone.

```sh
git config core.hooksPath .githooks
npm ci --prefix tool
flutter pub get
flutter run
```

The first build compiles the link in Rust and takes a few minutes. To run on your own iPhone, open
`ios/Runner.xcworkspace` in Xcode once and choose your team under Signing & Capabilities.

## Check it

```sh
node tool/verify.mjs
node tool/verify.mjs android
node tool/verify.mjs ios
```

The first runs every check of the code, the second builds for Android. The third needs a Mac: it pairs an iPhone
simulator with a synthetic computer and builds for a device.

## How it fits together

The link to the computer, the slimes, the icons and most words come from the desktop at one recorded commit.
`node tool/sync.mjs <desktop checkout>` brings them up to date, with [uv](https://docs.astral.sh/uv/) installed and the
desktop's own packages in place. After changing `rust/src/api.rs`, run `flutter_rust_bridge_codegen generate` (2.13.0)
and then `cargo fmt --manifest-path rust/Cargo.toml`.

[AGENTS.md](AGENTS.md) says how a change is made, [the architecture](.agents/product/ARCHITECTURE.md) how the app is
built, and [the product rules](.agents/product/RULES.md) what it must always do.

## Contributing and license

[CONTRIBUTING.md](CONTRIBUTING.md) covers bug reports and pull requests, and [SECURITY.md](SECURITY.md) how to report a
vulnerability privately. Raphael is released under the [MIT License](LICENSE); the icons are
[Lucide](assets/licenses/lucide.txt). The [disclaimer](https://github.com/Jheng-Kai/Raphael#disclaimer) of the desktop
app applies here too.
