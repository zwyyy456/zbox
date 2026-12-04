<p align="center">
  <img src="zento/AppIcon.icon/Assets/zento-icon-clean-white.svg" width="112" height="112" alt="zento 应用图标" />
</p>

<h1 align="center">zento</h1>

<p align="center">
  <strong>面向 macOS 15+ 重度用户的本地优先原生命令中心（Swift 6）。</strong><br />
  内置 14 个按需开启的原生效率模块 + 语言无关的 JSON-RPC 2.0 外部扩展架构。无账号、无云同步、无数据上报。
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="#核心功能">核心功能</a> ·
  <a href="#安装与构建">安装与构建</a> ·
  <a href="#外部扩展">外部扩展</a> ·
  <a href="docs/product-design-v0.1.md">产品文档</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-15.0%2B-18181B?style=flat-square&logo=apple&logoColor=white" alt="macOS 15.0+" />
  <img src="https://img.shields.io/badge/Swift-6-FF6B35?style=flat-square&logo=swift&logoColor=white" alt="Swift 6" />
  <img src="https://img.shields.io/badge/License-MIT-F59E0B?style=flat-square" alt="MIT License" />
  <img src="https://img.shields.io/badge/隐私-100%25%20本地优先-27272A?style=flat-square" alt="本地优先" />
</p>

---

## 为什么做 zento？

许多 macOS 重度用户的顶部菜单栏常年挤满七八个常驻工具——启动器、窗口分屏、剪贴板历史、截图贴图、图床上传、GIF 录制、划词查词、外接屏分辨率管理——不仅快捷键冲突、内存和焦点行为参差不齐，越来越多工具也开始绑定云账号与订阅制。

**zento** 使用纯原生 **Swift 6 + SwiftUI + AppKit** 构建，将这些高频能力统一收敛到同一个命令入口，并坚持四项克制原则：

- **100% 本地优先**：无账号、无云同步、无遥测。搜索词、剪贴板历史、文件索引、文本片段与工作区布局全部只保留在你的 Mac 本机。
- **默认关闭，显式授权**：可选内置模块默认处于关闭状态，绝不在普通命令执行时静默弹窗索要系统权限；权限被撤销时优雅停用对应模块并保留既有配置。
- **统一 Command Registry**：应用启动、内置动作、脚本自动化与外部扩展共享同一命令注册表——先通过搜索发现功能，高频操作再随时绑定自定义短别名或直接全局快捷键。
- **纯原生体验**：后台常驻不占 Dock 位（仅设置窗口打开时显示 Dock 图标）；主搜索采用非激活浮动 `NSPanel`，在全屏应用与多 Space 间表现一致；完整支持简体中文与英文界面。

---

## 核心功能

| 模块 | 能力说明 |
| --- | --- |
| **Root Search（主搜索）** | 确定性模糊匹配 + 中文应用**全拼与首字母拼音检索**、自定义命令别名、全局快捷键与 `⌘K` 应用操作面板。 |
| **Window Management（窗口管理）** | 18 种窗口动作（四向半屏、四角四分屏、三分屏、三分之二屏、最大化、居中、恢复原位置、跨显示器移动），自动避开菜单栏与 Dock。 |
| **Screenshot & Recording（截图与录制）** | 区域（含 `Option` 像素放大镜）、窗口（自动合并同应用弹出层）、全屏及**滚动长截图**（重叠像素校验，无需辅助功能权限）；内置标注编辑器、**Apple Vision 本地 OCR**、桌面贴图、**7 大图床直传**（Cloudflare R2、S3、阿里云 OSS、腾讯云 COS、七牛云、又拍云、SM.MS / S.EE）、**60fps HEVC/H.264 视频录制**（可选系统声音）及**帧差分压缩 GIF 录制**。 |
| **Text Lookup（文本取词）** | 支持双击、划选与光标悬停 500ms 取词；AX 无法读取时支持 **ScreenCaptureKit + Apple Vision 内存级本地 OCR** 补全原句（不落盘、不建历史）。释义支持 macOS 原生系统词典富文本或联动 **FlashDict**，翻译支持 Apple 本机模型、DeepL 与 OpenAI 兼容接口。 |
| **Clipboard History（剪贴板历史）** | 本地 SQLite 记录文本、链接、PNG/TIFF 图片与 Finder 多文件引用；自动排除密码工具敏感标记；支持 `⌘1–9` 快捷粘贴及保留天数/容量上限。 |
| **File Search（文件搜索）** | 不依赖 Spotlight，自研本地 **`mmap` 二进制索引 + FSEvents** 增量监听，支持 `ext:` / `type:` / `path:` 过滤、空格 Quick Look 预览及直接操作 Finder 选中文件。 |
| **Snippets & Quicklinks** | 纯文本模板支持 `{{date}}`、`{{time}}`、`{{clipboard}}` 动态变量；快捷链接支持 `{query}` 参数面板、文件与 URL Scheme，均支持读取当前选区。 |
| **Workspace & Display** | 一键捕获并恢复多应用主窗口布局（显示器变化时可现场重新映射）；按显示器 UUID 管理分辨率/刷新率预设（带 15 秒防黑屏确认）+ 外接屏原生 `scale-resolutions` HiDPI 配置（不关闭 SIP、不改 EDID）。 |
| **Developer Tools（开发者工具）** | 词法级**无损 JSON** 格式化/压缩/校验（保留键顺序、重复键和大数原文不转浮点）、毫秒级时间戳双向转换、UUID v4、RFC URL 与 Base64（标准 / URL-safe）编解码。 |
| **Calculator（计算器）** | 原生 64 位有符号整数计算器，**DEC 与 HEX（补码）实时同步显示**。 |
| **App Menu & Audio** | 实时搜索并执行当前前台应用菜单项；基于 Core Audio 的输入/输出设备切换与主音量/静音控制。 |
| **Automation（自动化）** | 运行带参数表单与独立进程组超时清理的本地脚本，同时集成系统 Apple 快捷指令。 |
| **External Extensions（外部扩展）** | 导入本地目录或 `.zento-extension` ZIP 包，在独立子进程中通过 **UTF-8 JSON-RPC 2.0** 驱动原生宿主界面，并实施细粒度能力授权。 |

---

## 安装与构建

### 系统要求
- **macOS 15.0 (Sequoia)** 及以上
- Xcode 16+（从源码自行编译时）

### 下载预编译安装包
前往 [GitHub Releases](https://github.com/zwyyy456/zbox/releases) 下载 Developer ID 签名版本，将 `zento.app` 拖入 `/Applications` 即可使用。

### 从源码编译并安装

```bash
git clone https://github.com/zwyyy456/zbox.git
cd zbox

# 编译 Release 归档并直接安装到 /Applications/zento.app
./script/build_release.sh --install
```

运行项目验证与单元测试：

```bash
./script/build_and_run.sh --verify
```

---

## 外部扩展

zento 无需内嵌 Node.js 或 WebView 即可运行外部扩展，任意语言只要能通过 `stdin`/`stdout` 读写按行分隔的 **UTF-8 JSON-RPC 2.0** 即可开发扩展：

- **Task 命令**：通过 argv 接收固定参数与运行时表单参数，独立进程组管理与超时回收。
- **Interactive 命令**：扩展向宿主推送声明式界面快照（`items`、`detail`、`fields`、`actions`），由宿主以原生 SwiftUI 渲染。
- **显式能力授权**：访问 `selection.read`、`clipboard.*`、`storage` 与 Keychain `credentials` 时须在安装或升级时经用户明确确认。

参考仓库内自带的 SDK 与示例：
- Python SDK：[`SDK/python/zento_sdk.py`](SDK/python/zento_sdk.py)
- 示例扩展：[`examples/extensions/`](examples/extensions/)（`hello-task`、`python-text`、`swift-text`）
- 扩展技术合同：[`docs/contracts/extensions.md`](docs/contracts/extensions.md)

---

## 项目官网与文档

- **项目官网（Angular）**：位于 [`website/`](website/)，内置中英双语切换与可交互 Root Search 体验区。
- **产品设计真源**：[`docs/product-design-v0.1.md`](docs/product-design-v0.1.md) 与 [`docs/product/`](docs/product/)
- **工程架构规范**：[`engineering-guidelines.md`](engineering-guidelines.md)
- **多平台宣传文案**：[`docs/marketing/`](docs/marketing/)

---

## 开源协议

本项目基于 **MIT License** 开源。
