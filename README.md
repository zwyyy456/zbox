<p align="center">
  <img src="zento/AppIcon.icon/Assets/zento-icon-clean-white.svg" width="112" height="112" alt="zento app icon" />
</p>

<h1 align="center">zento</h1>

<p align="center">
  <strong>A local-first, native macOS 15+ command center built with Swift 6.</strong><br />
  14 opt-in built-in productivity modules + language-agnostic JSON-RPC 2.0 extensions. Zero accounts, zero cloud sync, zero telemetry.
</p>

<p align="center">
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#extensions">Extensions</a> ·
  <a href="docs/product-design-v0.1.md">Product Docs</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-15.0%2B-18181B?style=flat-square&logo=apple&logoColor=white" alt="macOS 15.0+" />
  <img src="https://img.shields.io/badge/Swift-6-FF6B35?style=flat-square&logo=swift&logoColor=white" alt="Swift 6" />
  <img src="https://img.shields.io/badge/License-MIT-F59E0B?style=flat-square" alt="MIT License" />
  <img src="https://img.shields.io/badge/Privacy-100%25%20Local--First-27272A?style=flat-square" alt="Local-First" />
</p>

---

## Why zento?

Power users on macOS often end up running 7–8 separate menu bar apps—a launcher, window manager, clipboard manager, screenshot & pinning tool, image uploader, GIF recorder, OCR dictionary popup, and display preset utility—dealing with conflicting hotkeys, Electron overhead, and cloud accounts.

**zento** brings these workflows into a single native Swift 6 + SwiftUI + AppKit host with strict engineering discipline:

- **Local-First by Default** — No user accounts, no CloudKit sync, no analytics. Your searches, clipboard history, file index, snippets, and window layouts stay on your Mac.
- **Opt-In Modules & Honest Permissions** — Optional modules start **disabled**. zento never fires surprise Accessibility, Screen Recording, or Full Disk Access prompts; revoking an OS permission cleanly disables the dependent module while preserving your settings.
- **Unified Command Registry** — App launches, built-in actions, custom scripts, and external extensions flow through one registry. Search to discover commands, then bind direct global hotkeys or custom aliases to the ones you use every day.
- **Native Ergonomics** — Background-resident with no Dock clutter (Dock icon appears only while Settings is open), non-activating floating `NSPanel` that works cleanly across Spaces and fullscreen apps, and full English + Simplified Chinese localization.

---

## Features

| Module | What It Does |
| --- | --- |
| **Root Search** | Fast deterministic fuzzy matching + Chinese Pinyin (full & initials) app search, custom command aliases, direct hotkeys, and `⌘K` app actions. |
| **Window Management** | 18 window actions (halves, quarters, thirds, two-thirds, maximize, center, restore previous frame, next/previous display) respecting Dock & menu bar bounds. |
| **Screenshot & Recording** | Area (with `Option` pixel loupe), Window (merges same-app popovers), Full Screen, and overlap-verified **Scrolling Capture** (no Accessibility required); annotation editor (crop, arrows, shapes, text, mosaic, redaction), **Apple Vision local OCR**, floating pinned images, **7 image hosts** (Cloudflare R2, S3, Aliyun OSS, Tencent COS, Qiniu, Upyun, S.EE), **60fps HEVC/H.264 video** (optional system audio), and **frame-diff GIF recording**. |
| **Text Lookup** | Double-click, drag selection, or 500ms cursor-hover lookup with **in-memory ScreenCaptureKit + Apple Vision OCR** fallback for images & unselectable text (zero disk writes, zero history). Renders macOS built-in Dictionaries (rich HTML/audio) or integrates with **FlashDict**, plus Apple on-device / DeepL / OpenAI-compatible translation. |
| **Clipboard History** | Local SQLite store for text, links, PNG/TIFF images, and multi-file Finder references; skips concealed/transient password manager entries; `⌘1–9` instant paste with configurable retention & capacity limits. |
| **File Search** | Independent local **`mmap` binary index + FSEvents** incremental watcher (no Spotlight dependency), `ext:` / `type:` / `path:` filters, Spacebar Quick Look, and direct actions on Finder selection. |
| **Snippets & Quicklinks** | Plain-text templates with `{{date}}`, `{{time}}`, `{{clipboard}}` variables; `{query}` parameterized URLs, app schemes, and file shortcuts—both supporting selection capture. |
| **Workspace & Display** | Save & restore multi-app window layouts with interactive display remapping; display resolution/refresh presets with 15-second confirmation rollback + external native HiDPI (`scale-resolutions`) without disabling SIP. |
| **Developer Tools** | Lexical **lossless JSON** formatter/minifier/validator (preserves key order, duplicate keys & exact number literals), millisecond timestamp converter, UUID v4 generator, RFC URL & Base64 (standard / URL-safe) codecs. |
| **Calculator** | Native 64-bit signed integer calculator with synchronized **DEC** and **HEX** (two's complement) readouts. |
| **App Menu & Audio** | Live search & trigger the frontmost app's menu items; Core Audio input/output device switching and volume/mute controls. |
| **Automation** | Run local Script Commands with runtime parameter forms and isolated process-group cleanup, plus integrated Apple Shortcuts. |
| **External Extensions** | Install local folders or `.zento-extension` ZIP packages running in isolated child processes over **UTF-8 JSON-RPC 2.0** with native host UI rendering and explicit capability grants. |

---

## Installation

### Requirements
- **macOS 15.0 (Sequoia)** or later
- Xcode 16+ (if building from source)

### Download Prebuilt Release
Download the latest Developer ID–signed build from [GitHub Releases](https://github.com/zwyyy456/zbox/releases), move `zento.app` into `/Applications`, and launch it.

### Build & Install from Source

```bash
git clone https://github.com/zwyyy456/zbox.git
cd zbox

# Build Release archive and install to /Applications/zento.app
./script/build_release.sh --install
```

To run the test suite and verify locally:

```bash
./script/build_and_run.sh --verify
```

---

## Extensions

zento supports language-agnostic external extensions packaged as a directory or `.zento-extension` ZIP archive—no bundled Node.js runtime or embedded WebView required:

- **Task commands**: Invoked with declared arguments and runtime parameter forms; stdout/stderr captured cleanly with process-group teardown.
- **Interactive commands**: Child processes speak line-delimited **UTF-8 JSON-RPC 2.0** over `stdin`/`stdout`, emitting declarative UI snapshots (`items`, `detail`, `fields`, `actions`) rendered natively in SwiftUI.
- **Capability grants**: Sensitive host APIs (`selection.read`, `clipboard.*`, `storage`, Keychain `credentials`) require explicit user approval at install and upgrade time.

Explore the included SDK and examples:
- Python SDK: [`SDK/python/zento_sdk.py`](SDK/python/zento_sdk.py)
- Example extensions: [`examples/extensions/`](examples/extensions/) (`hello-task`, `python-text`, `swift-text`)
- Protocol contract: [`docs/contracts/extensions.md`](docs/contracts/extensions.md)

---

## Website & Documentation

- **Project Website (Angular)**: Located in [`website/`](website/) with live bilingual (EN / 简体中文) UI and interactive Root Search playground.
- **Product Contracts**: [`docs/product-design-v0.1.md`](docs/product-design-v0.1.md) and [`docs/product/`](docs/product/)
- **Engineering Guidelines**: [`engineering-guidelines.md`](engineering-guidelines.md)

---

## License

Released under the **MIT License**.
