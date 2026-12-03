import AppKit
import WebKit
import Testing
@testable import LookupPresentation

@MainActor struct LookupWebEmbeddingTests {
    @Test(.timeLimit(.minutes(1))) func measuresContentGrowthAndShrinkWithoutViewportFeedback() async throws {
        _ = NSApplication.shared
        let view = LookupContentWebView(frame: NSRect(x: 0, y: 0, width: 400, height: 1))
        var heights: [CGFloat] = []
        let embedding = LookupWebEmbedding(webView: view, onHeight: { heights.append($0) })
        defer { embedding.invalidate(); view.stopLoading() }
        view.loadHTMLString("<!doctype html><html><body style='margin:0'><div id='body' style='height:420px'>Definition</div></body></html>", baseURL: nil)
        let deadline = ContinuousClock.now + .seconds(10)
        while !heights.contains(420), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        #expect(heights.contains(420))
        view.frame.size.height = 420
        _ = try await view.evaluateJavaScript("document.getElementById('body').style.height='120px'")
        while !heights.contains(120), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        #expect(heights.contains(120))
    }
    @Test(.timeLimit(.minutes(1))) func pageAnchorMovesTheOuterDocument() async throws {
        final class Document: NSView { override var isFlipped: Bool { true } }
        _ = NSApplication.shared
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 400, height: 200))
        let document = Document(frame: NSRect(x: 0, y: 0, width: 400, height: 1000))
        let view = LookupContentWebView(frame: document.bounds)
        document.addSubview(view); scroll.documentView = document
        var ready = false
        let embedding = LookupWebEmbedding(webView: view, onHeight: { _ in ready = true })
        defer { embedding.invalidate(); view.stopLoading() }
        view.loadHTMLString("<!doctype html><html><body style='margin:0'><div style='height:1000px'>Definition</div></body></html>", baseURL: nil)
        let deadline = ContinuousClock.now + .seconds(10)
        while !ready, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        #expect(ready)
        _ = try await view.evaluateJavaScript("window.scrollTo({top:500});true")
        while scroll.contentView.bounds.origin.y < 400, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        #expect(scroll.contentView.bounds.origin.y >= 400)
    }

    @Test(arguments: [false, true])
    func anchorWaitsForOuterLayoutAndIsDiscardedOnDocumentReset(resetDocument: Bool) async throws {
        final class Document: NSView { override var isFlipped: Bool { true } }
        _ = NSApplication.shared
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
        let document = Document(frame: NSRect(x: 0, y: 0, width: 400, height: 360))
        let view = LookupContentWebView(frame: NSRect(x: 0, y: 200, width: 400, height: 160))
        document.addSubview(view)
        scroll.documentView = document
        let embedding = LookupWebEmbedding(webView: view, onHeight: { _ in })
        defer { embedding.invalidate() }

        embedding.scrollToAnchor(top: 500)
        #expect(scroll.contentView.bounds.minY == 0)
        if resetDocument { embedding.resetDocument() }

        view.setFrameSize(NSSize(width: 400, height: 1000))
        await Task.yield()
        #expect(scroll.contentView.bounds.minY == 0)

        document.setFrameSize(NSSize(width: 400, height: 1200))
        if resetDocument {
            await Task.yield()
            #expect(scroll.contentView.bounds.minY == 0)
        } else {
            let deadline = ContinuousClock.now + .seconds(2)
            while scroll.contentView.bounds.minY == 0, ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(scroll.contentView.bounds.minY == 700)
        }
    }

    @Test func wheelEventsGoToTheEnclosingDocument() throws {
        final class Scroll: NSScrollView {
            var count = 0
            override func scrollWheel(with event: NSEvent) { count += 1 }
        }
        let scroll = Scroll(), document = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 800))
        let view = LookupContentWebView(frame: document.bounds)
        document.addSubview(view); scroll.documentView = document
        view.routesScrollToParent = true
        let cg = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: 120, wheel2: 0, wheel3: 0))
        view.scrollWheel(with: try #require(NSEvent(cgEvent: cg)))
        #expect(scroll.count == 1)
    }
}
