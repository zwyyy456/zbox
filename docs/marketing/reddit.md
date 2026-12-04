# zento Reddit Launch Posts (r/macapps, r/macOS, r/swift, r/opensource)

> Posting tips:
> - Post to **r/macapps** first with a clean gallery of 4–6 screenshots (Root Search, Screenshot Editor, Clipboard History, Developer Tools, Python Extension) + the structured breakdown below.
> - Wait 1–2 days before cross-posting tailored versions to **r/swift** (engineering deep-dive) and **r/opensource** (license & extension protocol).
> - Never use link shorteners; link directly to `https://github.com/zwyyy456/zbox`.

---

## 1. r/macapps (Primary Product Launch — Image Gallery + Text)

### Title
**I built zento: a free, open-source, local-first native macOS command center in Swift 6 (launcher, window manager, screenshot/GIF/OCR, clipboard, mmap file search, dev tools & extensions)**

### Body
Hey r/macapps!

I got tired of running 7–8 separate menu bar utilities (launcher, window manager, clipboard manager, screenshot/pin/uploader, GIF recorder, text lookup, display switcher) with conflicting shortcuts, Electron overhead, and mandatory cloud accounts.

Over the past few months I built **zento** from scratch in **Swift 6 + SwiftUI + AppKit** for **macOS 15+**, and I'm releasing it free and open-source under the **MIT license**.

**GitHub:** https://github.com/zwyyy456/zbox
*(Repo is named `zbox`, app is `zento`)*

### Core philosophy
- **100% local-first & private**: No account, no telemetry, no CloudKit sync. Searches, clipboard history, file index, and workspace layouts never leave your Mac.
- **Opt-in everything**: All optional modules start **disabled by default**. zento never silently prompts for Accessibility, Screen Recording, or Full Disk Access until you explicitly turn a module on.
- **One unified Command Registry**: Discover any app or built-in action via Root Search, then bind direct global hotkeys or custom short aliases to the ones you use daily.

### What's inside (14 built-in native modules)
1. **Root Search**: Non-activating `NSPanel` that works cleanly over fullscreen apps & multiple Spaces, deterministic fuzzy matching, custom aliases, `⌘K` app actions, plus Chinese Pinyin support.
2. **Window Management**: 18 actions (halves, quarters, thirds, two-thirds, maximize, center, restore previous frame, next/prev display).
3. **Screenshots & Recording**: Area (with `Option` pixel loupe), Window (merges same-app popovers), Full Screen, and **Scrolling Capture** (overlap-verified, no synthetic scroll events / no Accessibility needed). Includes annotation editor, **Apple Vision local OCR**, floating pinned images, **7 image hosts** (Cloudflare R2, S3, Aliyun OSS, Tencent COS, Qiniu, Upyun, S.EE), **60fps HEVC/H.264 video** (with optional system audio), and **frame-diff GIF recording**.
4. **Text Lookup**: Double-click, text selection, or 500ms cursor hover lookup with **in-memory local Vision OCR fallback** for images/unselectable text (never writes to disk or history). Supports macOS native Dictionary (full HTML rich text) + Apple on-device / DeepL / OpenAI-compatible translation.
5. **Clipboard History**: Text, links, PNG/TIFF images, multi-file Finder references, password manager concealment filtering, `⌘1–9` instant paste, configurable retention & size caps.
6. **File Search**: Custom local **`mmap` binary index + FSEvents** incremental watcher (independent of Spotlight), `ext:` / `type:` / `path:` filters, Spacebar Quick Look, and Finder selection actions.
7. **Snippets & Quicklinks**: Plain-text templates with `{{date}}`, `{{time}}`, `{{clipboard}}` variables; parameterized `{query}` Quicklinks + selection capture.
8. **Workspace & Display**: Save/restore multi-app window layouts with interactive display remapping; display resolution/refresh presets with 15s anti-blackout confirmation + native external HiDPI (`scale-resolutions`) without disabling SIP.
9. **Developer Tools & Calculator**: Lossless JSON formatter/validator (preserves key order, duplicate keys & exact number literals), timestamp converter, UUID v4, URL/Base64, and a 64-bit synced DEC/HEX integer calculator.
10. **App Menu Search & Audio**: Live search the frontmost app's menu bar items; Core Audio input/output device switcher & volume controls.
11. **Automation**: Local Script Commands (runtime parameter forms + process-group cleanup) & Apple Shortcuts integration.
12. **Installable Extensions**: Language-agnostic external extensions (`.zento-extension` ZIP or folder) running in isolated child processes over **JSON-RPC 2.0**, rendered in native host UI (list, detail, forms, actions) with explicit per-capability permissions. Includes a Python SDK and Swift example.

### Honest limitations
- Requires **macOS 15+** (Sequoia or newer).
- No cloud sync, no built-in AI chat, no online extension store.
- File search indexes filenames/paths only (no full-text content indexing).

Would love your feedback, bug reports, or ideas for what native macOS workflows you'd want next!

---

## 2. r/swift (Engineering & Architecture Focus)

### Title
**Open-sourced zento: a native macOS 15+ command center written in Swift 6 (228 Swift files, AppKit + SwiftUI hybrid, mmap/FSEvents index, ScreenCaptureKit, JSON-RPC 2.0 extensions)**

### Body
Hi r/swift,

I just open-sourced **zento** (MIT), a local-first macOS 15+ command center built with **Swift 6**, **SwiftUI**, and **AppKit** (228 Swift source files + 55 test suites).

**Repo:** https://github.com/zwyyy456/zbox

Sharing a few engineering details that might be interesting to fellow macOS/Swift devs:

- **Strict actor & value-type boundaries**: AppKit, UI, and mutable runtime state stay `@MainActor`-isolated, while search ranking, window geometry, JSON lexing, and text positioning remain pure value types tested in isolation without touching OS APIs.
- **Non-activating `NSPanel` across Spaces**: Root Search and Clipboard History appear over fullscreen apps without activating the whole app or bringing Settings forward; Dock icon visibility dynamically toggles only while the Settings window is open.
- **Custom `mmap` + FSEvents File Search**: Instead of wrapping `NSMetadataQuery`, each indexed root stores a deduplicated read-only binary snapshot (character bitmaps + directory table) overlaid with a chunked in-memory delta, atomically swapped alongside the FSEvents journal UUID & event ID.
- **In-memory ScreenCaptureKit + Vision OCR**: Both Screenshot OCR and Text Lookup's cursor-hover OCR capture a bounded region into memory, run Apple Vision + `NLTokenizer` sentence segmentation, and discard frames immediately—zero temp files.
- **Direct frame-diff GIF encoder**: Encodes captured frames straight into a differential transparent GIF stream without an intermediate MP4 pass.
- **Subprocess Extension Host (JSON-RPC 2.0)**: Instead of embedding a JS runtime or WebView, external extensions run as child processes over line-delimited JSON-RPC 2.0 (`stdin`/`stdout`), emitting declarative UI snapshots (`items`, `detail`, `fields`, `actions`) that the host renders natively in SwiftUI with per-capability permission checks (`selection.read`, `clipboard.*`, `storage`, Keychain `credentials`).

Happy to answer any questions about Swift 6 concurrency pain points, Accessibility edge cases, or ScreenCaptureKit quirks!

---

## 3. r/opensource (Community & Privacy Focus)

### Title
**zento (MIT) – A local-first, privacy-respecting macOS command center with 14 native modules and language-agnostic JSON-RPC extensions**

### Body
I've been building an open-source, local-first alternative to stacking proprietary/subscription macOS productivity utilities, and just published it under the **MIT license**.

**GitHub:** https://github.com/zwyyy456/zbox

Key highlights for the open-source & privacy crowd:
- **Zero telemetry, zero accounts, zero cloud dependencies** — everything runs locally on macOS 15+.
- **Explicit permission boundaries** — every optional module (Window Management, Clipboard, Screenshots, File Search, Text Lookup, Automation) starts disabled; revoking an OS permission cleanly disables the dependent module without nagging.
- **Language-agnostic extension protocol** — write extensions in Python, Swift, Rust, Go, or anything that speaks line-delimited JSON-RPC 2.0 over stdio, with host-enforced capability grants and Keychain-backed secrets.

Contributions, issue reports, and extension experiments are very welcome!
