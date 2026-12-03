#if os(macOS)
import AppKit
import WebKit

/// WebKit keeps native selection and links, while wheel events scroll the enclosing lookup document.
@MainActor
public final class LookupContentWebView: WKWebView {
    public var routesScrollToParent = false
    public override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        if routesScrollToParent, hit != nil, let event = NSApp.currentEvent, event.type == .scrollWheel,
           abs(event.scrollingDeltaY) >= abs(event.scrollingDeltaX) { return self }
        return hit
    }
    public override func scrollWheel(with event: NSEvent) {
        if routesScrollToParent, abs(event.scrollingDeltaY) >= abs(event.scrollingDeltaX) {
            enclosingScrollView?.scrollWheel(with: event)
        }
        else { super.scrollWheel(with: event) }
    }
}

/// Measures only document flow, never viewport height. Existing dictionary iframe bridges remain intact.
@MainActor
public final class LookupWebEmbedding: NSObject, WKScriptMessageHandler {
    private weak var webView: LookupContentWebView?
    private let onHeight: (CGFloat) -> Void
    private var measuredHeight: CGFloat = 0
    private var pendingAnchorTop: CGFloat?

    public init(webView: LookupContentWebView, onHeight: @escaping (CGFloat) -> Void) {
        self.webView = webView; self.onHeight = onHeight
        super.init()
        webView.routesScrollToParent = true
        let controller = webView.configuration.userContentController
        controller.add(self, name: "lookupLayout")
        controller.addUserScript(WKUserScript(source: Self.script, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
    }
    public func resetDocument() {
        measuredHeight = 0
        clearPendingAnchor()
    }

    public func scrollToAnchor(top: CGFloat) {
        clearPendingAnchor()
        guard top.isFinite, let webView, let document = webView.enclosingScrollView?.documentView else { return }
        pendingAnchorTop = max(0, top)
        scrollToPendingAnchorIfReady()
        guard pendingAnchorTop != nil else { return }

        for view in [webView, document] {
            view.postsFrameChangedNotifications = true
            NotificationCenter.default.addObserver(self, selector: #selector(frameDidChange),
                                                   name: NSView.frameDidChangeNotification, object: view)
        }
    }

    public func invalidate() {
        resetDocument()
        webView?.configuration.userContentController.removeScriptMessageHandler(forName: "lookupLayout")
        webView?.routesScrollToParent = false
    }
    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Double] else { return }
        if let height = body["height"], height.isFinite, height > 0 {
            measuredHeight = CGFloat(height)
            onHeight(measuredHeight)
            scrollToPendingAnchorIfReady()
        }
        if let top = body["top"], top.isFinite {
            scroll(to: CGFloat(top))
        }
    }

    @objc private func frameDidChange(_ notification: Notification) {
        // Let the clip view finish handling the document frame change first.
        Task { @MainActor [weak self] in
            self?.scrollToPendingAnchorIfReady()
        }
    }

    private func scrollToPendingAnchorIfReady() {
        guard let top = pendingAnchorTop, let webView, let document = webView.enclosingScrollView?.documentView else { return }
        let webFrame = document.convert(webView.bounds, from: webView)
        // WebKit reports the content height before SwiftUI expands both native views.
        guard webView.bounds.height + 1 >= max(measuredHeight, top),
              webFrame.minY >= document.bounds.minY - 1,
              webFrame.maxY <= document.bounds.maxY + 1 else { return }
        clearPendingAnchor()
        scroll(to: top)
    }

    private func clearPendingAnchor() {
        guard pendingAnchorTop != nil else { return }
        pendingAnchorTop = nil
        NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: nil)
    }

    private func scroll(to top: CGFloat) {
        guard let webView, let scroll = webView.enclosingScrollView, let document = scroll.documentView else { return }
        let y = webView.isFlipped ? max(0, top) : max(0, webView.bounds.height - top)
        let target = document.convert(NSRect(x: 0, y: y, width: 1, height: 1), from: webView)
        let clip = scroll.contentView
        var origin = clip.bounds.origin
        origin.y = document.isFlipped ? target.minY : target.maxY - clip.bounds.height
        origin.y = min(max(document.bounds.minY, origin.y), max(document.bounds.minY, document.bounds.maxY - clip.bounds.height))
        // WKWebView overrides scrollToVisible and can consume it inside WebKit.
        // Move the actual enclosing clip view instead.
        clip.scroll(to: origin)
        scroll.reflectScrolledClipView(clip)
    }

    private static let script = """
    (() => {
      const style = document.createElement('style');
      style.textContent = 'html,body{height:auto!important;min-height:0!important;overflow-y:hidden!important;}';
      document.head.appendChild(style);
      let last = 0, scheduled = false;
      function report() {
        scheduled = false;
        let bottom = 0;
        for (const child of document.body.children) {
          if (['SCRIPT','STYLE','LINK'].includes(child.tagName)) continue;
          const r = child.getBoundingClientRect();
          bottom = Math.max(bottom, r.bottom + window.scrollY);
        }
        const height = Math.max(1, Math.ceil(bottom + parseFloat(getComputedStyle(document.body).paddingBottom || 0)));
        if (height !== last) { last = height; window.webkit.messageHandlers.lookupLayout.postMessage({height}); }
      }
      function schedule() { if (!scheduled) { scheduled = true; queueMicrotask(report); } }
      new ResizeObserver(schedule).observe(document.body);
      new MutationObserver(schedule).observe(document.body,{subtree:true,childList:true,attributes:true,characterData:true});
      window.addEventListener('load',schedule); document.fonts?.ready.then(schedule);
      window.scrollTo = function(x,y) {
        const top = typeof x === 'object' ? x.top || 0 : y || 0;
        window.webkit.messageHandlers.lookupLayout.postMessage({top});
      };
      schedule();
    })();
    """
}
#endif
