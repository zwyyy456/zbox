# zento V2EX 宣传稿（分享创造 / macOS 节点）

> 推荐发布节点：`/go/create`（分享创造）或 `/go/macos`
> 社区调性：极客、务实、零营销话术、交代技术实现与设计取舍、坦诚说明现状边界。

---

## 标题

**开源一个自己用 Swift 6 写的本地优先 macOS 命令中心：zento（单进程原生，内置 14 个工具模块 + 子进程扩展协议）**

---

## 正文

各位 V 友好，过去几个月业余时间用 Swift 6 + SwiftUI + AppKit 写了一个自用的 macOS 效率命令中心 **zento**，今天整理了一下按 MIT 协议开源出来，分享给大家拍砖。

仓库地址：https://github.com/zwyyy456/zbox
（仓库历史原因叫 `zbox`，App 名字叫 `zento`，支持 macOS 15+，Developer ID 签名直发）

### 为什么要再造一个轮子？

之前一直混用 Raycast / Alfred + Rectangle + CleanShot / Snipaste + Bob + Paste + BetterDisplay，时间长了有几个自己比较介意的点：
1. 菜单栏常驻一排应用，快捷键和焦点行为各自为战；
2. 现代效率工具越来越重云端、账号和订阅，但我个人非常不希望剪贴板历史、本地搜索和文本片段经过任何云服务；
3. 不少工具一启动就打包申请一堆权限，很难搞清楚权限边界。

所以 zento 的核心原则就三条：**纯原生 Swift、100% 本地优先、默认关闭按需开启**。

### 目前已经实现的功能（14 个内置模块）

所有内置模块都是静态编译在单进程宿主里的，不启用时不运行监听、不注册快捷键，也不会静默弹窗要权限：

- **Root Search & Command Registry**：非激活浮动 `NSPanel`（兼容全屏 Space 和多屏），应用搜索支持中文全拼 / 首字母拼音匹配，支持给任意应用或命令绑自定义短别名和直接全局快捷键，`⌘K` 呼出应用操作。
- **Window Management**：18 种分屏 / 三分屏 / 居中 / 跨屏移动 / 位置恢复动作，只操作唤起前的前台窗口，按屏幕可用区域计算。
- **Screenshot & Recording**：
  - 区域（Option 放大镜）/ 窗口（含同 App 关联弹出层合并）/ 全屏 / 滚动长截图（不模拟滚轮事件，无需 Accessibility 权限）；
  - 标注编辑（裁剪、箭头、矩形、文字、像素马赛克、实色遮挡）、Apple Vision 本地 OCR、悬浮贴图；
  - 原生内置 7 大图床直传（Cloudflare R2、S3、阿里云 OSS、腾讯云 COS、七牛云、又拍云、SM.MS / S.EE），凭据存 Keychain；
  - 60fps HEVC/H.264 录屏（可选系统音频）+ 逐帧差分编码 GIF 录制。
- **Text Lookup（划词 / 光标取词）**：双击、划选、光标悬停 500ms 触发；AX 读取失败时可选开启本地 ScreenCaptureKit + Apple Vision 内存内 OCR 识别词语并按句补全上下文（不写盘、不建历史）；释义支持 macOS 内置系统词典富文本或联动 FlashDict，翻译支持 Apple 本机 / DeepL / OpenAI 兼容接口。
- **Clipboard History**：本地 SQLite，支持文本、链接、PNG/TIFF、Finder 多文件引用，排除密码管理器 `Concealed / Transient` 标记，`⌘1–9` 快捷粘贴。
- **File Search**：没有挂 Spotlight，自己撸了一套基于 `mmap` 只读快照 + 内存增量区 + `FSEvents` 日志追踪的本地文件名索引，支持 `ext:` / `type:` / `path:` 过滤、Quick Look 预览和直接操作 Finder 选中文件。
- **Snippets & Quicklinks**：纯文本片段（`{{date}}` / `{{time}}` / `{{clipboard}}` 变量）+ 带 `{query}` 参数面板的快捷链接，均支持直接抓取当前选区内容。
- **Workspace & Display**：窗口布局保存/恢复；显示器模式/刷新率预设（带 15 秒确认防黑屏）+ 外接屏原生 `scale-resolutions` HiDPI 配置（不关 SIP、不改 EDID）。
- **Developer Tools & Calculator**：纯词法级无损 JSON 格式化/压缩/校验（保留键顺序、重复键和大数原文不转浮点）、毫秒时间戳、UUID v4、URL/Base64，以及 64 位 DEC/HEX 同步整数计算器。
- **App Menu & Audio**：实时检索前台应用菜单项；Core Audio 输入输出设备切换与音量控制。
- **Automation（Script Commands + Apple 快捷指令）**：本地脚本参数表单 + 独立进程组超时清理 + 接入 `/usr/bin/shortcuts`。

### 外部扩展架构

除了内置模块，也实现了一套轻量的外部扩展机制（导入目录或 `.zento-extension` ZIP 包）：
- 独立子进程运行，通过 **UTF-8 JSON-RPC 2.0** 与宿主通信；
- 支持普通 `task` 命令和宿主原生渲染的 `interactive` 界面（列表、详情、表单、操作），不用内嵌 WebView / JS Runtime；
- 宿主按包管理显式能力授权（选区、剪贴板、存储、Keychain 凭据），仓库里附了 Python SDK 和 Swift 示例。

### 坦诚说明当前的限制

- 最低要求 **macOS 15**（大量用了新系统 API 和 Apple 原生框架）；
- 没有云同步、没有内置 AI 聊天、没有在线插件市场；
- 文件搜索首版只做文件名和路径索引，不做全文检索；
- 代码目前主要在我自己的单屏/外接 4K 环境下跑通，配有 55 组单元测试和一整套自动化 UI 验收截图，但不同外接屏硬件、第三方 App 的 Accessibility 兼容肯定还有盲区。

### 代码与构建

仓库里带了 `script/build_release.sh`（支持 `--install` 直接打包安装到 `/Applications/zento.app`），有 Xcode 环境可以直接拉下来编译体验，后续也会在 GitHub Releases 挂编译好的包。

有任何架构槽点、Bug 或者顺手的功能建议，都非常欢迎在楼下交流或者直接提 Issue，感谢！
