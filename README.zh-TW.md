<div align="center">

<img src="assets/raphael.png" width="96" alt="Raphael">

# Raphael 手機版

**走到哪裡都能找你的成員，工作仍在你自己的電腦上。**

[English](README.md) &nbsp;·&nbsp; 繁體中文 &nbsp;·&nbsp; [简体中文](README.zh-CN.md)

[![CI](https://github.com/Jheng-Kai/raphael-mobile/actions/workflows/ci.yml/badge.svg)](https://github.com/Jheng-Kai/raphael-mobile/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MIT-22a06b)](LICENSE)

</div>

這是 [Raphael](https://github.com/Jheng-Kai/Raphael) 的 iPhone 和 Android 手機版。你可以和成員聊天、回答他們的問題、
查看工作進度，也能看到他們正在操作的畫面。工作都在你的電腦上進行，手機直接連到電腦，全程加密。不需要帳號，也沒有伺服器保存你的訊息。

目前還沒有上架，也需要支援手機配對的電腦版，那個版本還沒推出。

## 建置

需要 [Flutter 3.47.1](https://docs.flutter.dev/install)、[rustup](https://rustup.rs)、Node.js 22 和 Python 3.12 以上。
建置 Android 版另外需要 Android Studio，建置 iPhone 版則需要裝有 Xcode 26 的 Mac。

```sh
git config core.hooksPath .githooks
npm ci --prefix tool
flutter pub get
flutter run
```

第一次建置會編譯 Rust 寫的連線程式，需要幾分鐘。要裝到自己的 iPhone，請先用 Xcode 開啟 `ios/Runner.xcworkspace`，在
Signing & Capabilities 選擇你的團隊，只需要設定一次。

## 檢查

```sh
node tool/verify.mjs
node tool/verify.mjs android
node tool/verify.mjs ios
```

第一行檢查所有程式碼，第二行建置 Android 版。第三行需要 Mac，會讓 iPhone 模擬器和一台模擬的電腦配對，並建置實機版本。

## 各部分的關係

和電腦的連線、史萊姆、圖示和大部分的文字，都來自電腦版的同一個 commit。要更新時，先安裝 [uv](https://docs.astral.sh/uv/)
和電腦版的套件，再執行 `node tool/sync.mjs <電腦版的資料夾>`。修改 `rust/src/api.rs` 之後，請執行
`flutter_rust_bridge_codegen generate`（2.13.0），再執行 `cargo fmt --manifest-path rust/Cargo.toml`。

[AGENTS.md](AGENTS.md) 說明如何修改，[架構](.agents/product/ARCHITECTURE.md)說明 app 的組成，
[產品規則](.agents/product/RULES.md)列出它必須遵守的事。

## 參與貢獻與授權

回報問題和 pull request 的做法在 [CONTRIBUTING.md](CONTRIBUTING.md)，安全漏洞請依 [SECURITY.md](SECURITY.md) 私下回報（皆為英文）。
Raphael 以 [MIT 授權](LICENSE)釋出，圖示來自 [Lucide](assets/licenses/lucide.txt)。電腦版的
[聲明](https://github.com/Jheng-Kai/Raphael/blob/main/README.zh-TW.md#聲明)同樣適用於手機版。
