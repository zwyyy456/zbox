import Foundation
import FlashDictIntegrationContracts
import WebKit

@MainActor
final class LookupSurfaceResourceSchemeHandler: NSObject, WKURLSchemeHandler {
    private let provider: any FlashDictResourceProviding
    private let onFailure: @MainActor (Error) -> Void
    private var tasks: [ObjectIdentifier: Task<Void, Never>] = [:]

    init(
        provider: any FlashDictResourceProviding,
        onFailure: @MainActor @escaping (Error) -> Void
    ) {
        self.provider = provider
        self.onFailure = onFailure
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        let taskID = ObjectIdentifier(urlSchemeTask)
        let task = Task { [weak self, provider] in
            guard let self else { return }
            defer { tasks[taskID] = nil }
            guard let url = urlSchemeTask.request.url,
                  let route = LookupResourceRoute(url: url) else {
                urlSchemeTask.didFailWithError(Self.invalidRouteError)
                return
            }
            do {
                let resource = try await provider.loadResource(
                    dictionaryStableID: route.dictionaryStableID,
                    key: route.key
                )
                guard Task.isCancelled == false else { return }
                let response = URLResponse(
                    url: url,
                    mimeType: resource.mimeType,
                    expectedContentLength: resource.data.count,
                    textEncodingName: nil
                )
                urlSchemeTask.didReceive(response)
                urlSchemeTask.didReceive(resource.data)
                urlSchemeTask.didFinish()
            } catch {
                guard Task.isCancelled == false else { return }
                onFailure(error)
                urlSchemeTask.didFailWithError(error)
            }
        }
        tasks[taskID] = task
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        let taskID = ObjectIdentifier(urlSchemeTask)
        tasks[taskID]?.cancel()
        tasks[taskID] = nil
    }

    private static let invalidRouteError = NSError(
        domain: "FlashDictIntegrationKit.LookupResource",
        code: 1
    )
}
