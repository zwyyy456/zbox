import { LocalizedText } from '../i18n.service';

export interface PlaygroundCommand {
  id: string;
  title: LocalizedText;
  subtitle: LocalizedText;
  category: LocalizedText;
  alias?: string;
  shortcut?: string;
  keywords: string[];
  icon: string;
  accent: 'vermilion' | 'amber' | 'slate' | 'emerald' | 'sky';
  resultTitle: LocalizedText;
  resultDetail: LocalizedText;
  resultTag: LocalizedText;
}

export interface FeatureModule {
  id: string;
  group: 'core' | 'capture' | 'data' | 'dev';
  span?: 'wide' | 'tall' | 'normal';
  tone?: 'ceramic' | 'carbon' | 'amber' | 'vermilion';
  icon: string;
  name: LocalizedText;
  tag: LocalizedText;
  summary: LocalizedText;
  highlights: LocalizedText[];
}

export interface ScreenshotItem {
  id: string;
  tabLabel: LocalizedText;
  title: LocalizedText;
  description: LocalizedText;
  image: string;
  badge: LocalizedText;
  bullets: LocalizedText[];
}

export interface PrincipleItem {
  number: string;
  title: LocalizedText;
  body: LocalizedText;
}

export const REPO_URL = 'https://github.com/zwyyy456/zbox';
export const RELEASES_URL = 'https://github.com/zwyyy456/zbox/releases';

export const PLAYGROUND_COMMANDS: PlaygroundCommand[] = [
  {
    id: 'app-wechat',
    title: { zh: '微信 (WeChat)', en: 'WeChat (微信)' },
    subtitle: { zh: '应用启动 · 支持全拼 weixin / 首字母 wx 检索', en: 'App Launch · Full Pinyin & initials (wx) matching' },
    category: { zh: '应用', en: 'App' },
    alias: 'wx',
    shortcut: '⌥W',
    keywords: ['wx', 'weixin', 'wechat', '微信', 'app'],
    icon: '⌘',
    accent: 'emerald',
    resultTitle: { zh: '已通过 Command Registry 激活「微信」', en: 'Activated WeChat via Command Registry' },
    resultDetail: {
      zh: '中文应用自动预生成全拼与首字母别名；按 ⌘K 可直接打开操作面板（Finder 显示 / 拷贝路径 / 退出）。',
      en: 'Deterministic ranking: literal title > full Pinyin > initials > fuzzy. Press ⌘K for Reveal in Finder, Copy Path, or Quit.',
    },
    resultTag: { zh: '应用启动 · 0ms 本地匹配', en: 'App Launch · Local Match' },
  },
  {
    id: 'win-left-half',
    title: { zh: '移动到左半屏', en: 'Move Window to Left Half' },
    subtitle: { zh: 'Window Management · 18 种分屏、三分屏、跨屏与还原动作', en: 'Window Management · 18 split, thirds, display & restore actions' },
    category: { zh: '窗口管理', en: 'Window' },
    alias: 'lh',
    shortcut: '⌃⌥←',
    keywords: ['left', 'half', 'window', 'split', '左半屏', '窗口', '分屏', 'lh'],
    icon: '◧',
    accent: 'vermilion',
    resultTitle: { zh: '前台窗口已吸附至当前显示器左半屏可用区域', en: 'Snapped frontmost window to Left Half visible frame' },
    resultDetail: {
      zh: '自动避开菜单栏与 Dock，保留一次操作前位置用于随时「恢复窗口」，只作用于唤起 zento 前的目标窗口。',
      en: 'Respects menu bar & Dock bounds, caches previous geometry for one-step Restore, and strictly targets the prior active window.',
    },
    resultTag: { zh: '窗口管理 · 18 动作', en: 'Window · 18 Actions' },
  },
  {
    id: 'shot-scroll',
    title: { zh: '滚动长截图', en: 'Scrolling Screenshot' },
    subtitle: { zh: 'Screenshot · 实时重叠像素校验拼接，无需辅助功能权限', en: 'Screenshot · Live overlap-verified stitch, zero Accessibility needed' },
    category: { zh: '截图与录制', en: 'Capture' },
    shortcut: '⇧⌘6',
    keywords: ['scroll', 'screenshot', 'capture', '长截图', '滚动', '截图', 'ocr', 'pin'],
    icon: '⊞',
    accent: 'amber',
    resultTitle: { zh: '已进入滚动长截图选区 · 实时拼接预览中', en: 'Scrolling Capture active · Live stitched preview ready' },
    resultDetail: {
      zh: '支持区域/窗口/全屏/长截图、Apple Vision 本地 OCR、桌面贴图、7 大图床直传（R2/S3/OSS/COS/七牛/又拍/S.EE）与 60fps 录屏/GIF。',
      en: 'Area, Window (with popovers), Full Screen, Scrolling, local Vision OCR, floating pins, 7 image hosts, and 60fps HEVC/GIF recording.',
    },
    resultTag: { zh: 'ScreenCaptureKit · 内存合成', en: 'ScreenCaptureKit · In-Memory' },
  },
  {
    id: 'lookup-ocr',
    title: { zh: '文本取词与本地 OCR 翻译', en: 'Text Lookup & On-Device OCR' },
    subtitle: { zh: 'Text Lookup · 双击 / 划选 / 光标悬停 500ms，图片文字也能取', en: 'Text Lookup · Double-click, selection & 500ms hover with Vision OCR' },
    category: { zh: '文本取词', en: 'Lookup' },
    keywords: ['ocr', 'lookup', 'dict', 'translate', '取词', '查词', '翻译', '词典'],
    icon: 'Aa',
    accent: 'sky',
    resultTitle: { zh: '已识别光标处词语并按句切分上下文原句', en: 'Recognized word under cursor & extracted full sentence context' },
    resultDetail: {
      zh: '内存级局部截条识别，绝不写盘也不留历史；原生富文本系统词典 + FlashDict 联动 + Apple 本机 / DeepL / OpenAI 兼容翻译。',
      en: 'Captures a bounded strip purely in RAM (never written to disk). Native macOS Dictionary HTML, FlashDict handoff, and on-device/API translation.',
    },
    resultTag: { zh: 'Apple Vision · 零落盘', en: 'Apple Vision · Zero Disk' },
  },
  {
    id: 'clip-history',
    title: { zh: '剪贴板历史', en: 'Clipboard History' },
    subtitle: { zh: 'Clipboard · 文本/图片/多文件引用，自动跳过密码管理器', en: 'Clipboard · Text, images & Finder files; skips password managers' },
    category: { zh: '剪贴板', en: 'Clipboard' },
    alias: 'cb',
    shortcut: '⇧⌘V',
    keywords: ['clip', 'clipboard', 'paste', 'history', '剪贴板', '历史', '粘贴', 'cb'],
    icon: '⎘',
    accent: 'slate',
    resultTitle: { zh: '已展开剪贴板临时浮窗 · 按 ⌘1–9 极速粘贴', en: 'Opened Clipboard panel · Press ⌘1–9 for instant paste' },
    resultDetail: {
      zh: '独立本地 SQLite，无 CloudKit 同步；过滤 Concealed / Transient 敏感标记，支持按类型/置顶筛选与容量/天数上限。',
      en: 'Local SQLite only, no CloudKit. Ignores concealed/transient password items, supports type/pinned filters and size/age retention.',
    },
    resultTag: { zh: '本地 SQLite · 隐私隔离', en: 'Local SQLite · Private' },
  },
  {
    id: 'file-search',
    title: { zh: '本地文件搜索', en: 'File Search (mmap Index)' },
    subtitle: { zh: 'File Search · 自研 mmap 二进制索引 + FSEvents 增量更新', en: 'File Search · Custom mmap binary index + FSEvents incremental sync' },
    category: { zh: '文件搜索', en: 'Files' },
    alias: 'fs',
    shortcut: '⌥Space',
    keywords: ['file', 'files', 'search', 'mmap', 'quicklook', 'finder', '文件', '搜索', 'fs'],
    icon: '⌕',
    accent: 'amber',
    resultTitle: { zh: '命中 14 个本地文件 · 空格键直接 Quick Look 预览', en: 'Matched 14 local files · Press Space for Quick Look' },
    resultDetail: {
      zh: '不依赖 Spotlight；支持 ext:pdf、type:folder、path:project 组合筛选，以及直接接管当前 Finder 选中文件。',
      en: 'Independent of Spotlight. Combine ext:pdf, type:folder, path:project filters, or trigger actions directly on Finder selection.',
    },
    resultTag: { zh: 'mmap + FSEvents', en: 'mmap + FSEvents' },
  },
  {
    id: 'dev-json',
    title: { zh: 'JSON 无损格式化与校验', en: 'Lossless JSON Formatter & Validator' },
    subtitle: { zh: 'Developer Tools · 保留键顺序、重复键和大数字原文精度', en: 'Developer Tools · Preserves key order, duplicates & exact numbers' },
    category: { zh: '开发者工具', en: 'DevTools' },
    alias: 'json',
    keywords: ['json', 'dev', 'format', 'timestamp', 'uuid', 'base64', 'url', '开发', '格式化'],
    icon: '{}',
    accent: 'vermilion',
    resultTitle: { zh: '词法级 JSON 格式化完成 · 0 精度损失', en: 'Lexical JSON formatting complete · Zero float precision loss' },
    resultDetail: {
      zh: '同一窗口集成 JSON、毫秒级时间戳、UUID v4、URL 与 Base64（标准/URL-safe），并支持直接导入当前选区文本。',
      en: 'Shared window with JSON, millisecond Timestamps, UUID v4, URL & Base64 codecs—plus direct selected-text import.',
    },
    resultTag: { zh: '纯本地 · 词法级解析', en: 'Local · Lexical Parser' },
  },
  {
    id: 'calc-hex',
    title: { zh: '64 位 DEC / HEX 计算器', en: '64-Bit DEC / HEX Calculator' },
    subtitle: { zh: 'Calculator · 十进制与 64 位补码十六进制实时双显', en: 'Calculator · Live synchronized Decimal & 64-bit Hex readouts' },
    category: { zh: '计算器', en: 'Calculator' },
    alias: 'calc',
    keywords: ['calc', 'calculator', 'hex', 'dec', '计算器', '进制', '十六进制'],
    icon: '0x',
    accent: 'sky',
    resultTitle: { zh: 'DEC 255  ⇄  HEX FF（-1 显示 FFFFFFFFFFFFFFFF）', en: 'DEC 255  ⇄  HEX FF (-1 shown as FFFFFFFFFFFFFFFF)' },
    resultDetail: {
      zh: '始终可用，无需任何后台权限；支持键鼠同构输入，清晰报告除零与 64 位溢出错误。',
      en: 'Always available with zero permissions. Keyboard & mouse share one state machine with explicit overflow & divide-by-zero errors.',
    },
    resultTag: { zh: '64 位整数 · 零权限', en: '64-Bit Int · Zero Perms' },
  },
  {
    id: 'ext-python',
    title: { zh: 'Text Case · Python 外部扩展', en: 'Text Case · Python Extension' },
    subtitle: { zh: 'Extensions · 独立子进程 JSON-RPC 2.0，宿主原生渲染 UI', en: 'Extensions · Isolated child process over JSON-RPC 2.0, native SwiftUI' },
    category: { zh: '外部扩展', en: 'Extension' },
    keywords: ['python', 'ext', 'extension', 'plugin', 'sdk', 'jsonrpc', '扩展', '插件'],
    icon: '⚡',
    accent: 'emerald',
    resultTitle: { zh: '已启动隔离 Python 子进程并渲染原生交互界面', en: 'Spawned isolated Python subprocess with native SwiftUI view' },
    resultDetail: {
      zh: '无需内嵌 Node.js 或 WebView；用 Python / Swift 或任意语言即可编写交互式列表与表单，宿主严格管控能力授权。',
      en: 'No bundled Node.js or WebView. Build list/form/detail views in Python, Swift, or any language with host-enforced capability grants.',
    },
    resultTag: { zh: 'JSON-RPC 2.0 · 子进程隔离', en: 'JSON-RPC 2.0 · Subprocess' },
  },
];

export const FEATURE_MODULES: FeatureModule[] = [
  {
    id: 'root-search',
    group: 'core',
    span: 'wide',
    tone: 'carbon',
    icon: '⌘',
    name: { zh: 'Root Search 与统一命令中心', en: 'Root Search & Unified Registry' },
    tag: { zh: '核心入口', en: 'Core' },
    summary: {
      zh: '非激活浮动 NSPanel 兼容全屏应用与多 Space。中文应用自动支持全拼与首字母拼音检索，所有命令均可自定义短别名与全局快捷键。',
      en: 'Non-activating floating NSPanel across Spaces and fullscreen apps. Deterministic fuzzy & Chinese Pinyin matching, custom aliases, direct hotkeys, and ⌘K app actions.',
    },
    highlights: [
      { zh: '全拼 / 首字母中文应用搜索', en: 'Full Pinyin & initials search' },
      { zh: '命令与快捷键统一冲突检测', en: 'Unified hotkey conflict guard' },
      { zh: '后台常驻不占 Dock 位', en: 'Dock-free background resident' },
    ],
  },
  {
    id: 'window-management',
    group: 'core',
    span: 'normal',
    tone: 'ceramic',
    icon: '◧',
    name: { zh: 'Window Management', en: 'Window Management' },
    tag: { zh: '18 个动作', en: '18 Actions' },
    summary: {
      zh: '覆盖四向半屏、四角四分屏、三分屏、三分之二屏、最大化、居中、位置还原与多屏循环切换。',
      en: 'Halves, quarters, thirds, two-thirds, maximize, center, previous-frame restore, and multi-display cycling.',
    },
    highlights: [
      { zh: '自动避开菜单栏与 Dock', en: 'Respects menu bar & Dock' },
      { zh: '只操作唤起前目标窗口', en: 'Targets prior active window' },
    ],
  },
  {
    id: 'screenshot-recording',
    group: 'capture',
    span: 'wide',
    tone: 'vermilion',
    icon: '⊞',
    name: { zh: '截图、滚动长截图、贴图、图床与 60fps 录屏/GIF', en: 'Screenshot, Scrolling Stitch, Pins, 7 Hosts & 60fps Video/GIF' },
    tag: { zh: '一站式捕获', en: 'All-in-One Capture' },
    summary: {
      zh: '区域（Option 放大镜）、窗口（合并关联弹窗）、全屏与滚动长截图；内置标注编辑器、Apple Vision OCR、桌面贴图、7 大图床直传，以及 60fps HEVC 视频和帧差分压缩 GIF 录制。',
      en: 'Area (Option loupe), Window (merges popovers), Full Screen, and overlap-verified Scrolling Capture. Includes annotation editor, Vision OCR, floating pins, 7 image hosts, 60fps HEVC/H.264 video, and direct frame-diff GIF encoding.',
    },
    highlights: [
      { zh: 'R2 / S3 / OSS / COS / 七牛 / 又拍 / S.EE', en: 'R2, S3, OSS, COS, Qiniu, Upyun, S.EE' },
      { zh: '滚动长截图无需辅助功能权限', en: 'Scrolling capture needs no Accessibility' },
      { zh: '直出透明差分 GIF，不生成中间大视频', en: 'Direct frame-diff GIF, no temp MP4' },
    ],
  },
  {
    id: 'text-lookup',
    group: 'capture',
    span: 'normal',
    tone: 'amber',
    icon: 'Aa',
    name: { zh: 'Text Lookup 划词与 OCR 查词', en: 'Text Lookup & In-Memory OCR' },
    tag: { zh: 'Apple Vision', en: 'Apple Vision' },
    summary: {
      zh: '双击、划选、光标悬停 500ms 取词；不可选中文字自动用内存内局部 OCR 识别并按句补全上下文，支持原生系统词典、FlashDict 与多引擎翻译。',
      en: 'Double-click, selection, or 500ms hover lookup. Falls back to RAM-only Vision OCR + sentence segmentation, native macOS Dictionary HTML, FlashDict handoff, and on-device/DeepL/OpenAI translation.',
    },
    highlights: [
      { zh: '图像仅驻留内存，零历史不落盘', en: 'RAM-only frames, zero lookup history' },
      { zh: 'API 密钥隔离存入 Keychain', en: 'API keys stored in macOS Keychain' },
    ],
  },
  {
    id: 'file-search',
    group: 'data',
    span: 'normal',
    tone: 'ceramic',
    icon: '⌕',
    name: { zh: '自研 mmap + FSEvents 文件搜索', en: 'Custom mmap + FSEvents File Search' },
    tag: { zh: '不依赖 Spotlight', en: 'Zero Spotlight' },
    summary: {
      zh: '独立本地只读 mmap 快照叠加内存增量区，FSEvents 断点核对变化目录；支持 ext:/type:/path: 筛选、空格 Quick Look 与 Finder 选区操作。',
      en: 'Deduplicated read-only mmap snapshot + in-memory delta with FSEvents journal replay. Supports ext:/type:/path: filters, Quick Look, and Finder selection actions.',
    },
    highlights: [
      { zh: '按目录独立管理与排除规则', en: 'Per-folder scopes & exclusions' },
      { zh: '一键接管 Finder 选中文件', en: 'Act directly on Finder selection' },
    ],
  },
  {
    id: 'clipboard-history',
    group: 'data',
    span: 'normal',
    tone: 'ceramic',
    icon: '⎘',
    name: { zh: 'Clipboard History 剪贴板历史', en: 'Clipboard History' },
    tag: { zh: '⌘1–9 秒贴', en: '⌘1–9 Paste' },
    summary: {
      zh: '记录文本、链接、PNG/TIFF 图片与 Finder 多文件引用，自动跳过密码管理器敏感标记，支持类型/置顶筛选与自定义保留策略。',
      en: 'Stores text, links, PNG/TIFF images, and multi-file Finder references in local SQLite. Automatically skips password manager concealed items.',
    },
    highlights: [
      { zh: '无 CloudKit，绝不上传剪贴板', en: 'No CloudKit, stays 100% local' },
      { zh: '可设 1/7/30 天或永久与容量上限', en: 'Configurable age & capacity caps' },
    ],
  },
  {
    id: 'snippets-quicklinks',
    group: 'data',
    span: 'normal',
    tone: 'ceramic',
    icon: '✂',
    name: { zh: 'Snippets 片段 & Quicklinks', en: 'Snippets & Quicklinks' },
    tag: { zh: '变量模板', en: 'Templates' },
    summary: {
      zh: '纯文本片段支持 {{date}}、{{time}}、{{clipboard}} 动态展开；快捷链接支持 {query} 参数面板、文件与 URL Scheme，均可直接抓取选区内容。',
      en: 'Plain-text templates with {{date}}, {{time}}, and {{clipboard}} expansion, plus {query} parameterized Quicklinks—both supporting selection capture.',
    },
    highlights: [
      { zh: '每条片段/链接独立绑定快捷键', en: 'Per-item global shortcuts' },
      { zh: '本地 JSON 原子写入保护', en: 'Atomic local JSON storage' },
    ],
  },
  {
    id: 'workspace-display',
    group: 'core',
    span: 'normal',
    tone: 'ceramic',
    icon: '▭',
    name: { zh: 'Workspace 工作区 & Display / HiDPI', en: 'Workspace Layouts & Native HiDPI' },
    tag: { zh: '多屏利器', en: 'Multi-Display' },
    summary: {
      zh: '捕获并恢复多应用窗口布局（外接屏变化支持现场映射）；按显示器 UUID 管理分辨率与刷新率预设（15 秒防黑屏确认）及原生外接屏 HiDPI。',
      en: 'Capture & restore multi-app window layouts with interactive display remapping; resolution/refresh presets with 15s rollback + native external HiDPI (no SIP disable).',
    },
    highlights: [
      { zh: '15 秒防黑屏安全确认机制', en: '15-second blackout rollback guard' },
      { zh: '不关 SIP、不修改 EDID', en: 'No SIP disable or EDID hacks' },
    ],
  },
  {
    id: 'dev-tools-calc',
    group: 'dev',
    span: 'normal',
    tone: 'carbon',
    icon: '{}',
    name: { zh: 'Developer Tools & 64 位计算器', en: 'Developer Tools & 64-Bit Calculator' },
    tag: { zh: '开箱即用', en: 'Always Ready' },
    summary: {
      zh: '词法级无损 JSON（保留键顺序、重复键与大数字原文）、毫秒时间戳、UUID v4、URL/Base64，以及 DEC/HEX（补码）同步显示的 64 位整数计算器。',
      en: 'Lexical lossless JSON (preserves key order, duplicates & exact numbers), timestamps, UUID v4, URL/Base64, and a synced 64-bit DEC/HEX calculator.',
    },
    highlights: [
      { zh: 'JSON 不经浮点转换，零精度丢失', en: 'Zero float loss in JSON formatter' },
      { zh: '零权限依赖，随时一键唤起', en: 'Zero OS permissions required' },
    ],
  },
  {
    id: 'app-menu-audio-auto',
    group: 'dev',
    span: 'normal',
    tone: 'ceramic',
    icon: '>_',
    name: { zh: '应用菜单搜索、音频控制与自动化', en: 'App Menu, Audio & Automation' },
    tag: { zh: '系统级掌控', en: 'System Control' },
    summary: {
      zh: '实时检索并执行前台应用深层菜单项；Core Audio 输入/输出设备与音量秒切；运行带参数表单和进程组清理的本地脚本与 Apple 快捷指令。',
      en: 'Search frontmost app menus live, switch Core Audio input/output devices & volume, and run local Script Commands or Apple Shortcuts with clean process-group teardown.',
    },
    highlights: [
      { zh: '支持运行时表单与超时 SIGTERM/SIGKILL', en: 'Parameter forms & timeout cleanup' },
      { zh: '原生接入系统 Apple 快捷指令', en: 'Native Apple Shortcuts runner' },
    ],
  },
];

export const SCREENSHOTS: ScreenshotItem[] = [
  {
    id: 'root-search',
    tabLabel: { zh: '主搜索', en: 'Root Search' },
    title: { zh: '非激活浮动命令入口，全屏与多 Space 始终一致', en: 'Non-Activating Command Palette Across Every Space' },
    description: {
      zh: '按下全局快捷键立即在当前工作空间浮现，无需切换焦点或带出设置窗口。应用、系统命令、脚本与外部扩展全部汇聚在同一结果列表中。',
      en: 'Summon instantly over regular or fullscreen apps without activating the whole app. Apps, built-in commands, scripts, and extensions share one deterministic search engine.',
    },
    image: 'assets/screenshots/root-search.png',
    badge: { zh: 'Root Search · NSPanel', en: 'Root Search · NSPanel' },
    bullets: [
      { zh: '中文应用自动生成全拼与首字母拼音别名', en: 'Automatic full Pinyin & initials matching for Chinese apps' },
      { zh: '自定义命令别名完整匹配优先于模糊搜索', en: 'Custom aliases rank above title and fuzzy matches' },
      { zh: '支持 ↑↓ / Control-N·P / Tab 全键盘导航与 ⌘K 应用菜单', en: 'Full keyboard navigation (↑↓, Ctrl-N/P, Tab) + ⌘K actions' },
    ],
  },
  {
    id: 'screenshot',
    tabLabel: { zh: '截图与编辑', en: 'Screenshot' },
    title: { zh: '从区域捕获、标注打码、本地 OCR 到 7 大图床直传', en: 'Capture, Annotate, Local OCR, Pin & Upload in One Flow' },
    description: {
      zh: '冻结画面选择层配合 Option 像素放大镜，捕获后可在原生编辑器中完成裁剪、箭头、矩形、文字、像素马赛克、Apple Vision 文字识别、桌面贴图或一键直传图床。',
      en: 'Frozen-frame overlays with an Option pixel loupe lead straight into a native editor with crop, arrows, text, mosaic redaction, Apple Vision OCR, floating pins, and 7 image hosts.',
    },
    image: 'assets/screenshots/screenshot-editor.png',
    badge: { zh: 'Screenshot · Vision OCR', en: 'Screenshot · Vision OCR' },
    bullets: [
      { zh: '支持区域、窗口（合并弹出层）、全屏与滚动长截图', en: 'Area, Window (with popovers), Full Screen & Scrolling capture' },
      { zh: '内置 R2 / S3 / OSS / COS / 七牛 / 又拍 / S.EE 协议签名', en: 'Signed uploads to R2, S3, Aliyun OSS, Tencent COS, Qiniu, Upyun, S.EE' },
      { zh: '同插件集成 60fps HEVC/H.264 视频与差分压缩 GIF 录制', en: 'Paired with 60fps HEVC/H.264 video & frame-diff GIF recording' },
    ],
  },
  {
    id: 'clipboard',
    tabLabel: { zh: '剪贴板历史', en: 'Clipboard' },
    title: { zh: '双栏预览剪贴板，支持文本、图片与 Finder 多文件引用', en: 'Split-View Local Clipboard for Text, Images & Finder Files' },
    description: {
      zh: '宽屏左右分栏预览完整内容、来源应用、像素尺寸与字节大小。按 ⌘1–9 即可将结果直接粘贴回唤起前的应用，全程零云端同步。',
      en: 'Inspect full text, source app metadata, image dimensions, and file paths side-by-side. Press ⌘1–9 to paste directly back to the previous app—stored strictly in local SQLite.',
    },
    image: 'assets/screenshots/clipboard-history.png',
    badge: { zh: 'Clipboard · Local SQLite', en: 'Clipboard · Local SQLite' },
    bullets: [
      { zh: '自动排除密码工具的 Concealed / Transient 标记内容', en: 'Filters concealed, transient, and auto-generated password entries' },
      { zh: '多选 Finder 文件按原顺序保存引用，恢复时校验可用性', en: 'Preserves ordered multi-file Finder references with availability checks' },
      { zh: '支持保留天数（1/7/30天/永久）与总容量上限控制', en: 'Configurable retention window and storage cap' },
    ],
  },
  {
    id: 'file-search',
    tabLabel: { zh: '文件搜索', en: 'File Search' },
    title: { zh: '独立本地 mmap 二进制索引 + FSEvents 增量监听', en: 'Independent mmap Binary Index with FSEvents Sync' },
    description: {
      zh: '无需依赖 Spotlight，为自选本机或外接磁盘目录建立高性能只读快照与内存增量索引，支持多维度组合筛选与空格键 Quick Look 原生预览。',
      en: 'Index chosen local or external directories into a deduplicated read-only mmap snapshot merged with live FSEvents deltas—complete with structured filters and Quick Look.',
    },
    image: 'assets/screenshots/file-search.png',
    badge: { zh: 'File Search · mmap', en: 'File Search · mmap' },
    bullets: [
      { zh: '支持 ext:pdf、type:folder、path:project 交集筛选', en: 'Combine ext:, type:, and path: query filters' },
      { zh: '按目录独立开关隐藏文件与排除子目录，自动跳过应用包', en: 'Per-root hidden file toggle and directory exclusions' },
      { zh: '⌘Return 在 Finder 中显示，⌘C 复制文件引用，⌘⇧C 复制路径', en: 'Reveal in Finder, copy file reference, copy path, or Spacebar Quick Look' },
    ],
  },
  {
    id: 'dev-tools',
    tabLabel: { zh: '开发者工具', en: 'DevTools' },
    title: { zh: '词法级无损 JSON 与高频编码工具箱', en: 'Lexical Lossless JSON & Daily Developer Codecs' },
    description: {
      zh: 'JSON 格式化直接操作词法空白，完整保留原始键顺序、重复键和大整数原文不转浮点；侧栏一键切换时间戳、UUID、URL 与 Base64。',
      en: 'Format, minify, and validate JSON lexically—keeping key order, duplicates, and exact numeric literals intact—alongside timestamps, UUID v4, URL, and Base64 tools.',
    },
    image: 'assets/screenshots/developer-tools.png',
    badge: { zh: 'DevTools · Zero Network', en: 'DevTools · Zero Network' },
    bullets: [
      { zh: 'JSON 语法错误附精确行列号与一键定位按钮', en: 'Exact line/column diagnostics with jump-to-error button' },
      { zh: '时间戳支持毫秒级精度与 UTC / 本地时区同步换算', en: 'Millisecond-accurate Unix timestamp & ISO-8601 conversions' },
      { zh: '支持通过快捷键直接读取前台应用的选中文本导入转换', en: 'Import current selection from any app via global shortcut' },
    ],
  },
  {
    id: 'calculator',
    tabLabel: { zh: 'HEX 计算器', en: 'Calculator' },
    title: { zh: '为程序员设计的 64 位 DEC / HEX 同步整数计算器', en: '64-Bit Signed Integer Calculator with Live DEC & HEX' },
    description: {
      zh: '十进制与 64 位补码十六进制结果始终同时可见，一键切换输入进制不丢当前值，调试位掩码与错误码顺手极了。',
      en: 'Decimal and 64-bit two’s complement Hex stay visible simultaneously. Switch input radix mid-calculation without losing state.',
    },
    image: 'assets/screenshots/calculator-hex.png',
    badge: { zh: 'Calculator · 64-Bit', en: 'Calculator · 64-Bit' },
    bullets: [
      { zh: '十进制 -1 直观展示为 FFFFFFFFFFFFFFFF', en: 'Negative integers rendered cleanly in 64-bit two’s complement' },
      { zh: '键盘与鼠标共享同一状态机，显式提示除零与溢出', en: 'Unified keyboard/mouse state machine with explicit overflow errors' },
    ],
  },
  {
    id: 'text-lookup',
    tabLabel: { zh: '文本取词与设置', en: 'Lookup & Settings' },
    title: { zh: '每个模块独立启停，权限状态一目了然', en: 'Modular Settings with Transparent Permission Controls' },
    description: {
      zh: '所有内置插件在侧边栏分区管理，默认关闭不打扰。文本取词支持双击/划选/光标悬停及本地 OCR 补全，并提供系统词典与 FlashDict 双来源选择。',
      en: 'Every built-in plugin lives in its own sidebar pane, disabled by default. Text Lookup supports double-click, selection, hover OCR, native Dictionary, and FlashDict.',
    },
    image: 'assets/screenshots/text-lookup-settings.png',
    badge: { zh: 'Opt-In Permissions', en: 'Opt-In Permissions' },
    bullets: [
      { zh: '仅打开设置窗口时显示 Dock 图标，关闭即回归无感常驻', en: 'Dock icon appears only while Settings is open' },
      { zh: '权限被系统撤销后优雅关闭对应模块并保留既有配置', en: 'Gracefully pauses module if OS permission is revoked' },
    ],
  },
  {
    id: 'extension',
    tabLabel: { zh: '外部扩展', en: 'Extensions' },
    title: { zh: '用 Python / Swift 写出原生 SwiftUI 交互扩展', en: 'Native Host-Rendered Extensions in Python or Swift' },
    description: {
      zh: '外部扩展作为独立子进程运行，通过按行分隔的 JSON-RPC 2.0 推送界面快照，由 zento 以纯原生界面渲染列表、表单与操作栏。',
      en: 'External extensions run as isolated child processes emitting declarative UI snapshots over JSON-RPC 2.0, rendered natively by the host without WebViews.',
    },
    image: 'assets/screenshots/extension-python.png',
    badge: { zh: 'JSON-RPC 2.0 · SDK', en: 'JSON-RPC 2.0 · SDK' },
    bullets: [
      { zh: '支持导入本地目录或 .zento-extension ZIP 安装包', en: 'Install from local folders or .zento-extension ZIP archives' },
      { zh: '安装与升级时逐项确认选区、剪贴板、存储与 Keychain 能力', en: 'Explicit capability grants preserved across upgrades' },
    ],
  },
];

export const PRINCIPLES: PrincipleItem[] = [
  {
    number: '01',
    title: { zh: '纯原生 Swift 6 单进程', en: 'Pure Native Swift 6 Host' },
    body: {
      zh: '拒绝 Electron 套壳与常驻 WebView。核心与 14 个内置模块静态编译，结合 SwiftUI 与 AppKit 打造低延迟、低内存、跨 Space 稳定的原生手感。',
      en: 'No Electron, no hidden browser engine. All 14 built-in modules compile statically into one Swift 6 + SwiftUI + AppKit host for crisp latency and low memory overhead.',
    },
  },
  {
    number: '02',
    title: { zh: '100% 本地优先，零账号零云端', en: '100% Local-First, Zero Cloud' },
    body: {
      zh: '无登录、无遥测、无 CloudKit。搜索词、剪贴板、文件索引、文本片段与工作区布局始终留在你的 Mac；远程图床与翻译仅在你显式配置并触发时发起单次 HTTPS 请求。',
      en: 'No accounts, no telemetry, no CloudKit sync. Searches, clipboard history, file indexes, and layouts never leave your Mac. Image hosts and translation APIs only run when explicitly invoked.',
    },
  },
  {
    number: '03',
    title: { zh: '默认关闭，绝不静默索权', en: 'Opt-In Everything, Honest Permissions' },
    body: {
      zh: '需要辅助功能、录屏或完全磁盘访问的模块默认全部关闭。执行未开启模块只引导前往设置，绝不在后台弹窗惊扰；撤销权限即平滑停用并保留配置。',
      en: 'Every privileged module starts disabled. Running a disabled command guides you to Settings instead of firing surprise OS prompts, and revoking a permission cleanly pauses the module.',
    },
  },
  {
    number: '04',
    title: { zh: '先发现，再肌肉记忆', en: 'Discover First, Bind Hotkeys Later' },
    body: {
      zh: '应用启动、窗口分屏、截图录屏、脚本与外部扩展全部流经同一 Command Registry——先靠搜索自然发现功能，高频动作再随时录制直接全局快捷键或短别名。',
      en: 'Apps, window layouts, captures, scripts, and extensions share one Command Registry. Discover any action via search first, then bind direct hotkeys or aliases when it becomes habit.',
    },
  },
];

export const PYTHON_SDK_SNIPPET = `import asyncio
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
        mode = message["params"].get("selectedID")
        result = text.upper() if mode == "upper" else text.lower()
        ctx.show({"title": "Text Case · Python", "detail": result})

asyncio.run(zento_sdk.run(handle))`;

export const MANIFEST_SNIPPET = `{
  "schemaVersion": 1,
  "id": "com.example.text-case",
  "name": "Text Case",
  "version": "1.0.0",
  "capabilities": ["selection.read", "clipboard.write"],
  "commands": [
    {
      "id": "convert",
      "name": "Convert Selected Text (Python)",
      "keywords": ["case", "upper", "lower"],
      "mode": "interactive",
      "protocolVersion": 1,
      "interpreter": "python3",
      "entry": "main.py"
    }
  ]
}`;

export const BUILD_COMMANDS = `git clone https://github.com/zwyyy456/zbox.git
cd zbox
./script/build_release.sh --install`;
