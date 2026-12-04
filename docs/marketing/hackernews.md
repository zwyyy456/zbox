# zento Hacker News Launch Kit (Show HN)

> HN Best Practices:
> - Submit URL: `https://github.com/zwyyy456/zbox` (or your live project website once deployed).
> - Keep the title strictly factual, under 80 characters, with zero marketing buzzwords.
> - Immediately post the **Founder Comment** below right after submitting so readers get architecture context and trade-offs up front.

---

## Submission Title

**Show HN: zento – Local-first native macOS command center in Swift 6**

*(Alternative if linking website: `Show HN: zento – Open-source local-first macOS command center (Swift 6)`)*

---

## Author First Comment (Post immediately after submission)

Hi HN,

I built **zento** (MIT, macOS 15+) because I wanted a single native, local-first command center to replace the 7–8 separate menu bar utilities I used to run (launcher, window manager, clipboard history, screenshot/OCR/uploader, GIF recorder, text lookup, display presets, dev tools)—without accounts, cloud sync, telemetry, or Electron.

Repo: https://github.com/zwyyy456/zbox

A few deliberate architectural choices:

1. **Single-process static builtins vs. isolated subprocess extensions**: The 14 built-in modules (Root Search, Window Management, Screenshot & Video/GIF Recording, Text Lookup, Clipboard History, File Search, Snippets, Quicklinks, Workspace, Display/HiDPI, Developer Tools, 64-bit DEC/HEX Calculator, App Menu Search, Audio, Automation) are statically compiled into one Swift 6 + AppKit/SwiftUI host process. For user-installed external extensions (`.zento-extension`), instead of embedding a JS runtime or WebView, zento spawns an isolated child process speaking line-delimited UTF-8 JSON-RPC 2.0 over stdio and renders declarative UI snapshots natively in the host. A Python SDK and Swift example are included.

2. **Opt-in modules and strict permission boundaries**: Every module that needs Accessibility, Screen Recording, or Full Disk Access is disabled by default. Executing a disabled command guides you to its settings pane rather than firing a surprise OS permission prompt. If a permission is revoked in System Settings, the dependent module cleanly shuts down while preserving configuration.

3. **Custom `mmap` + FSEvents file index**: File Search doesn't wrap Spotlight. Each indexed root keeps a deduplicated read-only `mmap` snapshot (with character bitmaps and directory table) merged at query time with an in-memory delta, atomically swapped alongside the FSEvents journal UUID and event ID.

4. **In-memory Vision OCR & frame-diff GIF encoding**: Text Lookup falls back to capturing a bounded horizontal strip around the cursor via ScreenCaptureKit and running Apple Vision + `NLTokenizer` sentence segmentation purely in memory (no temp files, no lookup history). GIF recording encodes captured frames directly using transparent pixel deltas instead of producing an intermediate MP4.

5. **Lossless JSON formatting**: The built-in Developer Tools JSON formatter operates at the lexical level—preserving key order, duplicate keys, string escapes, and exact numeric literals rather than round-tripping through `JSONSerialization`/dictionaries.

**Current scope & trade-offs:**
- Requires **macOS 15+** and distributes outside the Mac App Store (Developer ID + Hardened Runtime, App Sandbox off so Accessibility, Core Audio, FSEvents, and subprocess execution work cleanly).
- No cloud sync, no online extension marketplace, no built-in AI chat, and no full-text file content indexing.
- Built and tested primarily on my own Apple Silicon setups (55 unit test suites + a UI capture catalog), so I'm especially interested in feedback on multi-monitor edge cases, third-party Accessibility quirks, and the JSON-RPC extension contract.

Happy to answer any technical questions!

---

## FAQ Prep for Likely HN Questions

- **Q: How is this different from Raycast / Alfred?**
  - A: Raycast has a huge SaaS/cloud extension ecosystem and AI features, which are great if you want them. zento is intentionally smaller and strictly local-first: MIT open-source, zero accounts/cloud, opt-in system permissions, built-in native screenshot/scrolling/GIF/7-host-upload/OCR-lookup/HiDPI tools so you don't need 5 extra apps, and language-agnostic stdio JSON-RPC extensions rather than a Node/React runtime.

- **Q: What's the security model for external extensions?**
  - A: We're explicit in the docs (`docs/product/extensions.md` and `docs/contracts/extensions.md`): external extensions are user-trusted local programs. Child processes isolate crashes and let the host enforce capability grants (`selection.read`, `clipboard.*`, `storage`, Keychain `credentials`) and process-group teardown, but they do *not* claim OS-level filesystem/network sandboxing. Upgrades preserve previously granted/revoked capabilities and require explicit confirmation for any newly declared capability.

- **Q: Why require macOS 15?**
  - A: Building fresh with Swift 6, modern SwiftUI/AppKit APIs, Apple on-device Translation framework, and current ScreenCaptureKit APIs avoided years of `#available` fallback code for a solo-maintained project.

- **Q: Why is the repo called `zbox` while the app is `zento`?**
  - A: `zbox` was the original working codename when the repository was initialized; the user-facing product name was finalized as `zento`.
