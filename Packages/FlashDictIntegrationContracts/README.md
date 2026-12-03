# FlashDictIntegrationContracts

`FlashDictIntegrationContracts` 是 FlashDict 本机 Bridge 的跨平台 wire contract package，支持
iOS 17+ 与 macOS 14+。它只依赖 Foundation，包含 protocol version、请求/响应 DTO、错误码和
App Group socket 路径约定。

当前 wire protocol 为 v5：请求使用 newline-delimited JSON；每个连接只处理一个请求和一个响应，响应由
一行 JSON header 与可选的原始二进制 body 组成。资源 header 使用
`FlashDictResourceDescriptor` 声明 MIME type 和 `bodyLength`，不把资源 `Data` 编码进 JSON。

FlashDict 服务端和 macOS `FlashDictIntegrationKit` 都依赖这个 package；调用方不应在这里添加
WebKit、AppKit、socket client 或业务 owner 实现。
