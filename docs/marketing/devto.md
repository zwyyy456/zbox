---
title: "Building zento: A Local-First Native macOS Command Center in Swift 6"
published: false
description: "How I replaced 8 menu bar apps with one open-source Swift 6 macOS command center — covering non-activating NSPanels, mmap + FSEvents file search, in-memory Vision OCR, and JSON-RPC 2.0 subprocess extensions."
tags: macos, swift, opensource, productivity
canonical_url: ""
---

If you work on macOS all day, your menu bar probably looks like mine used to: a launcher, a window manager, a clipboard history app, a screenshot/annotation/pinning tool, an image host uploader, a GIF recorder, a dictionary/OCR lookup popup, and a handful of tiny developer utilities.

Individually, many of those apps are great. Together, they create shortcut collisions, inconsistent focus behavior across fullscreen Spaces, multiple paid subscriptions, and an uncomfortable privacy footprint—especially when clipboard managers and launchers increasingly push accounts and cloud sync.

So I built **zento**: a **free, MIT-licensed, local-first native macOS 15+ command center** written in **Swift 6, SwiftUI, and AppKit**.

- **GitHub:** [https://github.com/zwyyy456/zbox](https://github.com/zwyyy456/zbox)
- **License:** MIT
- **Requirements:** macOS 15+ (Apple Silicon / Developer ID distribution)

In this post, I'll walk through the architecture and five engineering problems that were the most fun to solve.

---

## Architecture at a Glance

zento keeps a strict split between **14 statically compiled built-in modules** and **isolated subprocess external extensions**:

```mermaid
flowchart TD
    HK["Global Hotkeys & Menu Bar"] --> REG["Unified Command Registry"]
    RS["Root Search (Non-Activating NSPanel)"] --> REG
    REG --> CORE["App Launch (Fuzzy + Pinyin + Aliases)"]
    REG --> BUILTINS["14 Built-in Native Modules\n(Window, Screenshot/GIF, OCR Lookup, Clipboard,\nmmap File Search, Workspace, Display/HiDPI, DevTools...)"]
    REG --> EXT["External Extension Host\n(Child Process + UTF-8 JSON-RPC 2.0)"]
    EXT --> SDK["Python SDK / Swift / Any Language"]
```

Every optional module starts **disabled by default**. There are no surprise system permission prompts at launch; permissions (Accessibility, Screen Recording, Full Disk Access) are requested only when you explicitly turn on a module that needs them, and revoking a permission cleanly shuts down that module without breaking the rest of the app.

---

## 1. Unified Command Registry & Non-Activating `NSPanel`

One design rule shaped the entire app: **Root Search and Direct Global Hotkeys must execute through the exact same Command Registry.**

That means:
- You discover commands by searching first (`Left Half`, `Scrolling Screenshot`, `Format JSON`, `Switch Output Device`), without memorizing dozens of shortcuts upfront.
- When a command becomes muscle memory, you record a direct global hotkey or short alias for it in Settings—with automatic internal conflict detection and rollback if macOS rejects hotkey registration.
- Root Search itself runs as a **non-activating floating `NSPanel`**. It captures keyboard focus on your current Space (even over fullscreen apps) without activating the entire application or pulling Settings windows to the front. Meanwhile, zento stays hidden from the Dock unless the Settings window is actively open.

---

## 2. Zero-Spotlight File Search with `mmap` + FSEvents

Wrapping Spotlight is convenient, but Spotlight indexing can be opaque, sluggish on custom directories, or excluded from certain developer folders.

For zento's File Search module, I built an independent local filename index:
- Each user-selected root directory stores a **read-only `mmap` binary snapshot** with deduplicated names, character bitmaps, a directory table, and file metadata.
- Live filesystem edits land in a chunked **in-memory delta** that merges with the base snapshot during queries and periodically compacts via atomic file replacement.
- On launch or wake, zento verifies the volume UUID, directory file ID, and **FSEvents journal UUID**. If valid, it replays only changed directories since the persisted event ID instead of rescanning the tree.
- Supports `ext:pdf`, `type:folder`, `path:project` filters, Spacebar Quick Look preview, and direct actions on the active Finder selection.

---

## 3. Screenshots, Scrolling Stitch, 7 Image Hosts & Differential GIFs

Screenshot workflows usually break down into 3 separate apps (capture/annotate, pin-to-screen, upload to S3/R2, plus a 4th app for GIFs). zento combines them on top of **ScreenCaptureKit**:

- **Frozen-frame selection**: Area and window captures snapshot all displays before presenting the overlay, so transient menus and hover states stay frozen. Window mode automatically merges same-app popovers stacked above a window.
- **Scrolling capture without Accessibility**: Instead of faking scroll wheel events, you scroll manually while zento captures at a 100 ms target interval, verifies pixel overlap strips, renders a live stitched preview, and pauses safely if alignment breaks.
- **Native image hosts**: Built-in signed uploaders for **Cloudflare R2, Amazon S3, Aliyun OSS, Tencent COS, Qiniu, Upyun, and SM.MS / S.EE** with credentials stored exclusively in macOS Keychain and clipboard `changeCount` protection before copying the resulting URL/Markdown link.
- **Direct frame-diff GIF encoding**: Rather than recording an MP4 and transcoding, GIF recording streams captured frames directly—merging identical stationary frames into extended delays and encoding subsequent frames with transparent pixel deltas to keep file sizes small.

---

## 4. On-Device Vision OCR Text Lookup (Zero Disk Persistence)

Reading PDFs, diagrams, or non-selectable UI labels often breaks traditional Accessibility-based dictionary popups.

zento's **Text Lookup** supports double-click, drag selection, and 500ms cursor-hover triggers:
1. First tries bounded Accessibility queries (never scraping whole documents, skipping secure text fields).
2. If Accessibility can't read the text (or lacks sentence context) and local OCR is enabled, zento captures a small horizontal strip around the cursor in memory via ScreenCaptureKit *before* showing the lookup window.
3. **Apple Vision** recognizes text fragments, merges style-split segments on the same line, identifies the main text column, and uses `NaturalLanguage`'s `NLTokenizer` to extract the full surrounding sentence.
4. Captured pixels live strictly in memory for the single lookup and are immediately discarded—no lookup history, no logs, no uploads.

Definitions render directly from **macOS built-in Dictionaries** (full original HTML, fonts, and audio) or hand off cleanly to **FlashDict**, paired with optional Apple on-device Translation, DeepL, or OpenAI-compatible endpoints.

---

## 5. Language-Agnostic Extensions over JSON-RPC 2.0

Rather than bundling Node.js or WebViews to support third-party extensions, zento uses a dead-simple **line-delimited UTF-8 JSON-RPC 2.0 protocol over `stdin`/`stdout`**:

- Extensions ship as a folder or `.zento-extension` ZIP with a `manifest.json` declaring `task` commands (argv + stdout) or `interactive` commands.
- Interactive extensions emit declarative UI snapshots (`title`, `searchable`, `items`, `detail`, `fields`, `actions`), and zento renders them in native SwiftUI.
- Host APIs (`selection.read`, `clipboard.read/write/paste`, `storage.get/set`, Keychain `credentials.*`) are gated by explicit per-package capability grants confirmed by the user at install and upgrade time.

Here's how concise a Python interactive extension is using the bundled standard-library-only `zento_sdk.py`:

```python
import asyncio
import zento_sdk

async def handle(message, ctx):
    method = message["method"]
    if method == "start":
        ctx.show({
            "title": "Text Case · Python",
            "searchable": True,
            "items": [
                {"id": "upper", "title": "Uppercase"},
                {"id": "lower", "title": "Lowercase"},
            ],
            "actions": [
                {"id": "convert", "title": "Read and Convert Selection"}
            ],
        })
    elif method == "action" and message["params"]["actionID"] == "convert":
        text = await ctx.call("selection.read")
        converted = text.upper() if message["params"]["selectedID"] == "upper" else text.lower()
        ctx.show({"title": "Text Case · Python", "detail": converted})

asyncio.run(zento_sdk.run(handle))
```

---

## Try It Out & Contribute

zento is **MIT-licensed** and completely free. If you're on macOS 15+ and care about native speed, keyboard-first ergonomics, and keeping your data on your own machine:

- Explore the code or build locally with `./script/build_release.sh --install`: **[github.com/zwyyy456/zbox](https://github.com/zwyyy456/zbox)**
- Open an issue if you hit multi-monitor, Accessibility, or extension edge cases—or share what workflow you'd build as an extension!

What's the one macOS utility you still haven't been able to replace? Let me know in the comments.
