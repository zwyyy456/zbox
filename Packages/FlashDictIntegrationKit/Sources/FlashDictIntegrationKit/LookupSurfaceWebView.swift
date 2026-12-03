import FlashDictIntegrationContracts
import SwiftUI
import WebKit

struct LookupSurfaceWebView: NSViewRepresentable {
    let document: LookupDocument
    let resourceProvider: any FlashDictResourceProviding
    let selectionStates: [String: SenseSelectionState]
    let onEvent: @MainActor (LookupSurfaceEvent) -> Void

    func makeCoordinator() -> LookupSurfaceCoordinator {
        LookupSurfaceCoordinator(
            resourceProvider: resourceProvider,
            onEvent: onEvent
        )
    }

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView(
            frame: .zero,
            configuration: context.coordinator.makeConfiguration()
        )
        context.coordinator.attach(webView)
        context.coordinator.load(document)
        context.coordinator.apply(selectionStates: selectionStates)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.onEvent = onEvent
        context.coordinator.load(document)
        context.coordinator.apply(selectionStates: selectionStates)
    }

    static func dismantleNSView(
        _ webView: WKWebView,
        coordinator: LookupSurfaceCoordinator
    ) {
        coordinator.tearDown()
    }
}
