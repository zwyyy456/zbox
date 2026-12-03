# LookupPresentation

FlashDict 原句窗口与 zento 内置系统词典窗口的静态共享界面，不需要 FlashDict 进程运行。

- `LookupPanelContent`：固定标题和按钮，正文只有一个纵向滚动区。
- `LookupWindowController` / `LookupWindowState`：macOS 非激活悬浮窗口、固定、位置尺寸、外部点击、临时 Esc 与附属交互协调；宿主通过 `onDismiss` 结束查询业务。
- `LookupContextCard` / `LookupContextHeader` / `LookupLanguagePair`：共享原文与翻译的分组卡片、显式复制入口和语言菜单组合。标题附件由宿主提供，建卡仍由 FlashDict 拥有。
- `LookupSentenceView`：保留标点和空白的原句选词。
- `LookupContentWebView` / `LookupWebEmbedding`：保持原生 WebKit 选择和链接，回报内容高度，将滚轮及程序化定位交给外层文档。
- 产品 `TranslationServices`：DeepL / OpenAI 兼容 HTTP 服务、结果值和传输接口。默认 HTTP 会话使用 ephemeral 配置，不持久保存响应缓存与 Cookie。设置、Keychain、会员、数据库和查询业务由宿主拥有；Apple TranslationSession 留在宿主 View 生命周期内。

平台下限与 FlashDict 保持一致；macOS 窗口 API 仅在 macOS 编译。
