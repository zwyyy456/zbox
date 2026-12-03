import SwiftUI
import Observation
#if os(macOS)
import AppKit
#else
import UIKit
#endif

@MainActor @Observable
public final class LookupWindowState {
    public var isPinned = false
    public init() {}
}

/// The title stays visible; all lookup content belongs to one scrolling document.
@MainActor
public struct LookupPanelContent<Content: View, TitleAccessory: View>: View {
    let title: String
    let state: LookupWindowState
    let onClose: () -> Void
    let content: Content
    let titleAccessory: TitleAccessory
    public init(title: String, state: LookupWindowState, onClose: @escaping () -> Void,
                @ViewBuilder titleAccessory: () -> TitleAccessory, @ViewBuilder content: () -> Content) {
        self.title = title; self.state = state; self.onClose = onClose; self.content = content()
        self.titleAccessory = titleAccessory()
    }
    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                Text(title).font(.title3.weight(.semibold)).textSelection(.enabled)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                    .layoutPriority(1)
                titleAccessory
                Spacer(minLength: 8)
                Button { state.isPinned.toggle() } label: {
                    Image(systemName: state.isPinned ? "pin.fill" : "pin")
                }
                .help(state.isPinned ? String(localized: "Unpin Window", bundle: .module) : String(localized: "Pin Window", bundle: .module))
                .accessibilityLabel(state.isPinned ? String(localized: "Unpin Window", bundle: .module) : String(localized: "Pin Window", bundle: .module))
                Button(action: onClose) { Image(systemName: "xmark") }
                    .help(String(localized: "Close", bundle: .module))
                    .accessibilityLabel(String(localized: "Close", bundle: .module))
            }
            .buttonStyle(.borderless)
            .controlSize(.small)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 16) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
#if os(macOS)
        .background {
            if #available(macOS 15.0, *) {
                Color(nsColor: .windowBackgroundColor).gesture(WindowDragGesture())
            } else { LookupWindowDragRegion() }
        }
#else
        .background(Color(uiColor: .systemBackground))
#endif
    }
}

public extension LookupPanelContent where TitleAccessory == EmptyView {
    init(title: String, state: LookupWindowState, onClose: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.init(title: title, state: state, onClose: onClose, titleAccessory: { EmptyView() }, content: content)
    }
}

#if os(macOS)
/// macOS 14 has no WindowDragGesture; retain AppKit dragging on the empty window background.
@MainActor private struct LookupWindowDragRegion: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { DragView() }
    func updateNSView(_ nsView: NSView, context: Context) {}
    private final class DragView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
        override func draw(_ dirtyRect: NSRect) {
            NSColor.windowBackgroundColor.setFill()
            bounds.fill()
        }
        override func viewDidChangeEffectiveAppearance() { needsDisplay = true }
    }
}
#endif
