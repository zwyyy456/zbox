import Foundation
import FlashDictIntegrationContracts
import SwiftUI
import WebKit

@MainActor
final class LookupSurfaceCoordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
    private let resourceProvider: any FlashDictResourceProviding
    private weak var webView: WKWebView?
    private var loadedRequestID: UUID?
    private var selectionStates: [String: SenseSelectionState] = [:]
    private var soundTask: Task<Void, Never>?
    private var playingSound: NSSound?

    var onEvent: @MainActor (LookupSurfaceEvent) -> Void

    init(
        resourceProvider: any FlashDictResourceProviding,
        onEvent: @MainActor @escaping (LookupSurfaceEvent) -> Void
    ) {
        self.resourceProvider = resourceProvider
        self.onEvent = onEvent
    }

    func makeConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        let controller = configuration.userContentController
        controller.add(self, name: "mdictCardAddSimple")
        controller.add(self, name: "mdictEntry")
        controller.add(self, name: "mdictFrame")
        controller.addUserScript(
            WKUserScript(
                source: Self.scrollingOverrideScript,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            )
        )
        let resourceSchemeHandler = LookupSurfaceResourceSchemeHandler(
            provider: resourceProvider,
            onFailure: { [weak self] error in
                self?.handleResourceFailure(error)
            }
        )
        configuration.setURLSchemeHandler(resourceSchemeHandler, forURLScheme: "mdict")
        configuration.setURLSchemeHandler(resourceSchemeHandler, forURLScheme: "sound")
        return configuration
    }

    func attach(_ webView: WKWebView) {
        self.webView = webView
        webView.navigationDelegate = self
    }

    func load(_ document: LookupDocument) {
        guard loadedRequestID != document.requestID else { return }
        loadedRequestID = document.requestID
        webView?.loadHTMLString(document.htmlDocument, baseURL: nil)
    }

    func apply(selectionStates: [String: SenseSelectionState]) {
        guard self.selectionStates != selectionStates else { return }
        self.selectionStates = selectionStates
        applySelectionStatesToPage()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        applySelectionStatesToPage()
    }

    private func applySelectionStatesToPage() {
        guard let data = try? JSONEncoder().encode(
            selectionStates.mapValues(\.javascriptValue)
        ),
        let json = String(data: data, encoding: .utf8) else {
            return
        }
        webView?.evaluateJavaScript(Self.selectionStateScript(json: json))
    }

    func tearDown() {
        webView?.navigationDelegate = nil
        webView?.configuration.userContentController.removeScriptMessageHandler(
            forName: "mdictCardAddSimple"
        )
        webView?.configuration.userContentController.removeScriptMessageHandler(
            forName: "mdictEntry"
        )
        webView?.configuration.userContentController.removeScriptMessageHandler(
            forName: "mdictFrame"
        )
        webView?.stopLoading()
        webView = nil
        soundTask?.cancel()
        soundTask = nil
        playingSound?.stop()
        playingSound = nil
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @MainActor @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        if let entry = LookupEntryRoute(url: url) {
            onEvent(.entryRequested(term: entry.term, anchor: entry.anchor))
            decisionHandler(.cancel)
            return
        }
        if let sound = LookupResourceRoute(url: url), url.scheme == "sound" {
            playSound(route: sound)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        switch message.name {
        case "mdictCardAddSimple":
            handleCardSelection(message.body)
        case "mdictEntry":
            handleEntryMessage(message.body)
        case "mdictFrame":
            handleFrameMessage(message.body)
        default:
            break
        }
    }

    private func handleCardSelection(_ body: Any) {
        guard let text = body as? String,
              let data = text.data(using: .utf8),
              let payload = try? JSONDecoder().decode(
                RuntimeFlashcardSeedPayload.self,
                from: data
              ) else {
            return
        }
        onEvent(.senseSelected(payload.selection))
    }

    private func handleEntryMessage(_ body: Any) {
        guard let payload = body as? [String: Any],
              let href = payload["href"] as? String,
              let url = URL(string: href),
              let entry = LookupEntryRoute(url: url) else {
            return
        }
        onEvent(.entryRequested(term: entry.term, anchor: entry.anchor))
    }

    private func handleFrameMessage(_ body: Any) {
        guard let payload = body as? [String: Any],
              (payload["anchorFound"] as? NSNumber)?.boolValue == true,
              let offset = payload["anchorOffset"] as? Double else {
            return
        }
        webView?.evaluateJavaScript(
            "window.scrollTo({ top: \(max(offset, 0)), behavior: 'smooth' });"
        )
    }

    private func playSound(route: LookupResourceRoute) {
        soundTask?.cancel()
        playingSound?.stop()
        playingSound = nil

        soundTask = Task { [weak self, resourceProvider] in
            do {
                let resource = try await resourceProvider.loadResource(
                    dictionaryStableID: route.dictionaryStableID,
                    key: route.key
                )
                guard Task.isCancelled == false else { return }
                let sound = NSSound(data: resource.data)
                self?.playingSound = sound
                sound?.play()
            } catch is CancellationError {
                return
            } catch {
                guard Task.isCancelled == false else { return }
                self?.handleResourceFailure(error)
            }
        }
    }

    private func handleResourceFailure(_ error: Error) {
        if let integrationError = error as? FlashDictIntegrationError,
           integrationError == .flashDictNotRunning {
            onEvent(.flashDictNotRunning)
        } else {
            onEvent(.resourceUnavailable)
        }
    }

    private static let scrollingOverrideScript = """
    (function() {
      var style = document.createElement('style');
      style.setAttribute('data-flashdict', 'integration-surface');
      style.textContent = 'html, body { overflow-y: auto !important; min-height: 100%; }' +
        '.flashdict-add-sense[data-flashdict-state="adding"] { opacity: .55; pointer-events: none !important; }' +
        '.flashdict-add-sense[data-flashdict-state="added"] { pointer-events: none !important; }' +
        '.flashdict-add-sense[data-flashdict-state="added"]::before { border-color: rgba(52,199,89,.96); background: rgba(52,199,89,.96); }' +
        '.flashdict-add-sense[data-flashdict-state="added"]::after { content: "✓"; color: #fff; }';
      document.head.appendChild(style);
    })();
    """

    private static func selectionStateScript(json: String) -> String {
        """
        (function(states) {
          document.querySelectorAll('.flashdict-add-sense').forEach(function(button) {
            var index = button.getAttribute('data-sense-index') || '0';
            var dictionaryStableID = String((window.__flashdictCardConfig || {}).dictionaryStableID || '');
            var state = states[dictionaryStableID + ':' + index] || '';
            if (state) { button.setAttribute('data-flashdict-state', state); }
            else { button.removeAttribute('data-flashdict-state'); }
          });
        })(\(json));
        """
    }
}
