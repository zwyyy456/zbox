# FlashDictIntegrationKit

`FlashDictIntegrationKit` 是 macOS 调用方接入 FlashDict 本机查词与建卡服务的唯一客户端边界。调用方不读取 MDX/MDD、不创建索引，也不包含 MdictKit 或 extractor。

## 接入条件

1. 调用方与 FlashDict 使用同一个 App Group：`group.tech.hyperseek.flashdict.integration`。
2. 调用方的 Info.plist 配置：

   ```text
   FlashDictIntegrationAppGroupIdentifier = group.tech.hyperseek.flashdict.integration
   ```

3. macOS 调用方依赖本目录的 Swift Package 产品 `FlashDictIntegrationKit`；服务端或只消费
   wire DTO 的 target 依赖相邻的 `Packages/FlashDictIntegrationContracts` package。
4. FlashDict 必须正在运行；连接失败时由调用方提示用户启动 FlashDict。

不需要配置词典路径、索引、extractor、request/receipt 目录或 lookup discovery 文件。

正式构建使用 `<App Group>/bridge.sock`，Debug 构建使用
`<App Group>/bridge-debug.sock`。两端只要使用相同构建配置即可并行安装、运行，避免开发版
抢占正式版 socket；不需要额外注册开发 App Group。

## 最小查词流程

```swift
import FlashDictIntegrationContracts
import FlashDictIntegrationKit

let client = try FlashDictBridgeClient.production()
let requestID = UUID()
let document = try await client.lookup(term: term, requestID: requestID)
```

调用方只保留最新 `requestID` 对应的结果，然后展示共享 surface：

```swift
FlashDictLookupSurface(
    document: document,
    resourceProvider: client,
    selectionStates: selectionStates,
    onEvent: handleLookupSurfaceEvent
)
```

浏览器 Native Host 使用 `presentContextualLookup` 打开 FlashDict 的原句查词窗口，不向网页传递词典正文或义项 seed。其它本机客户端继续使用 `lookup(term:requestID:)` 和共享 LookupSurface。

`FlashDictIntegrationError.flashDictNotRunning` 只表示当前请求未能建立 socket 连接，对应“请先启动闪卡词典”；客户端配置失败或连接建立后的传输、响应错误返回 `requestFailed`。调用方可以提供用户主动点击的启动按钮，但不要自动启动、轮询或自动重连。

如果用户查看结果期间退出 FlashDict，LookupSurface 会通过 `.flashDictNotRunning` 事件报告新的资源或音频请求失败；普通缺失资源仍报告 `.resourceUnavailable`。

## 资源传输与缓存

Bridge v5 的请求保持 newline-delimited JSON。每个连接只处理一个请求和一个响应；响应由一行
JSON header 和可选的原始二进制 body 组成。资源 header 携带 MIME type 与 `bodyLength`，
IntegrationKit 校验连接完成时收到的 body 长度后构造公共 `LookupResource`。

`FlashDictBridgeClient` 按 `dictionaryStableID + key` 缓存当前进程内成功返回的资源，调用方仍只需
创建并复用一个 client。缓存不持久化，不缓存失败结果，也不观察 FlashDict 运行期间对同 stable ID
资源文件的修改；调用方重启后缓存自然清空。

## 建卡

页面点击会产生冻结的 `SenseSelection.cardSeed`。调用方附加当前阅读上下文后直接请求建卡：

```swift
selectionStates[selection.selectionID] = .adding

let result = try await client.createFlashcard(
    seed: selection.cardSeed,
    context: FlashcardCreationContext(
        sentence: sentence,
        sourceURL: sourceURL,
        userNote: userNote
    )
)
```

将同步结果映射为 `.added`、`.rejectedQuota` 或 `.failed(message:)`。网络层失败不自动重试；用户再次点击时发起新的建卡请求。

## 跨应用验证

本包随 zento 构建。调用方 entitlement、真实双签名 App Group、跨进程 WKWebView 资源加载和启动提示需要同时运行签名匹配的 zento 与 FlashDict 实机验证。包级测试覆盖客户端和协议行为。

## 模块边界

- `FlashDictIntegrationContracts`：独立的 iOS/macOS Swift Package，包含 Foundation-only 的
  protocol version、wire DTO、错误码和 App Group socket 路径约定。
- `FlashDictIntegrationKit`：macOS-only 的 socket 客户端、LookupSurface、WebKit 资源代理
  和声音/交互适配；依赖 `FlashDictIntegrationContracts`。

## 原句窗口委托

zento 的 FlashDict 来源与浏览器 Native Host 使用 `presentContextualLookup`，词典正文、音频、翻译和建卡都留在 FlashDict 的原句小窗内。可选 `anchor` 是 AppKit 全局桌面点坐标；`requestID` 建立本次展示身份。

异步补句使用 `updateContextualLookup(term:context:presentationID:)`；结束使用 `dismissContextualLookup(presentationID:)`。只影响仍匹配的当前展示，关闭后的更新不会重新开窗。调用方应串行发送控制请求，避免取消过程中延迟打开越过关闭。更新和关闭的成功响应表示请求已处理，过期展示按无操作处理。

共享 UI 和整体滚动属于相邻 `LookupPresentation` package；IntegrationKit 的 LookupSurface 仍服务需要本地承载释义的其它调用方。

`prepareContextualLookup` 为 OCR 预先打开同一查词窗口；识别完成使用 `updateContextualLookup` 更新匹配身份的窗口，关闭后不重新打开。
