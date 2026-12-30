<div align="center">

<img src="assets/raphael.png" width="96" alt="Raphael">

# Raphael 手机版

**走到哪里都能找你的成员，工作仍在你自己的电脑上。**

[English](README.md) &nbsp;·&nbsp; [繁體中文](README.zh-TW.md) &nbsp;·&nbsp; 简体中文

</div>

这是 [Raphael](https://github.com/Jheng-Kai/Raphael) 的 iPhone 和 Android 手机版。你可以和成员聊天、回答他们的问题、
查看工作进度，也能看到他们正在操作的画面。工作都在你的电脑上进行，手机直接连接电脑，全程加密。不需要账号，也没有服务器保存你的消息。

## 构建

需要 [Flutter 3.47.1](https://docs.flutter.dev/install)、[rustup](https://rustup.rs)、Node.js 22 和 Python 3.12 以上。
构建 Android 版还需要 Android Studio，构建 iPhone 版则需要装有 Xcode 26 的 Mac。

```sh
git config core.hooksPath .githooks
npm ci --prefix tool
flutter pub get
flutter run
```

第一次构建会编译 Rust 编写的连接程序，需要几分钟。要安装到自己的 iPhone，请先用 Xcode 打开 `ios/Runner.xcworkspace`，在
Signing & Capabilities 中选择你的团队，只需要设置一次。

## 检查

```sh
node tool/verify.mjs
node tool/verify.mjs android
node tool/verify.mjs ios
```

第一行检查所有代码，第二行构建 Android 版。第三行需要 Mac，会让 iPhone 模拟器和一台模拟的电脑配对，并构建真机版本。

## 各部分的关系

和电脑的连接、史莱姆、图标和大部分文字，都来自电脑版的同一个 commit。需要更新时，先安装 [uv](https://docs.astral.sh/uv/)
和电脑版的依赖包，再运行 `node tool/sync.mjs <电脑版的文件夹>`。修改 `rust/src/api.rs` 之后，请运行
`flutter_rust_bridge_codegen generate`（2.13.0），再运行 `cargo fmt --manifest-path rust/Cargo.toml`。

[AGENTS.md](AGENTS.md) 说明如何修改，[架构](.agents/product/ARCHITECTURE.md)说明 app 的组成，
[产品规则](.agents/product/RULES.md)列出它必须遵守的事。
