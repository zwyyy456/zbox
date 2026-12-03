#if os(macOS)
import AppKit
import SwiftUI
@preconcurrency import Carbon.HIToolbox

public enum LookupWindowDismissal: Equatable, Sendable { case explicit, outsideClick }

public enum LookupWindowError: LocalizedError {
    case noScreen
    case escapeRegistration(OSStatus)
    public var errorDescription: String? {
        switch self {
        case .noScreen: String(localized: "No display is available for the lookup window.", bundle: .module)
        case .escapeRegistration(let status): String(localized: "Unable to register Escape for the lookup window (\(status)).", bundle: .module)
        }
    }
}

/// Owns only native presentation. The host owns and clears the actual lookup session.
@MainActor
public final class LookupWindowController: NSObject, NSWindowDelegate {
    public let state: LookupWindowState
    public let panel: NSPanel
    public var onDismiss: (LookupWindowDismissal) -> Void = { _ in }
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var escape: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var observers: [NSObjectProtocol] = []
    private var menuDepth = 0
    private var hasUserFrame = false
    private var settingFrame = false

    public init<Content: View>(state: LookupWindowState, @ViewBuilder content: () -> Content) {
        self.state = state
        self.panel = LookupNativePanel(contentRect: NSRect(x: 0, y: 0, width: 560, height: 560),
            styleMask: [.borderless, .resizable, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        panel.delegate = self
        panel.isReleasedWhenClosed = false
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.minSize = NSSize(width: 340, height: 240)
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.contentView = NSHostingView(rootView: content().clipShape(.rect(cornerRadius: 12)))
        (panel as? LookupNativePanel)?.onEscape = { [weak self] in self?.dismiss() }
        for name in [NSWindow.willBeginSheetNotification, NSWindow.didEndSheetNotification, NSMenu.didBeginTrackingNotification, NSMenu.didEndTrackingNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] notification in
                let eventName = notification.name
                let eventWindow = notification.object as? NSWindow
                MainActor.assumeIsolated {
                    guard let self, self.panel.isVisible else { return }
                    if eventName == NSMenu.didBeginTrackingNotification { self.menuDepth += 1 }
                    if eventName == NSMenu.didEndTrackingNotification { self.menuDepth = max(0, self.menuDepth - 1) }
                    if eventName == NSWindow.willBeginSheetNotification {
                        guard eventWindow === self.panel else { return }
                    } else if eventName == NSWindow.didEndSheetNotification {
                        guard eventWindow === self.panel else { return }
                    }
                    if eventName == NSWindow.willBeginSheetNotification || self.menuDepth > 0 { self.unregisterEscape() }
                    else if self.panel.attachedSheet == nil {
                        do { try self.registerEscape() } catch { NSAlert(error: error).runModal() }
                    }
                }
            })
        }

    }

    public func contains(_ window: NSWindow?) -> Bool {
        var current = window
        while let window = current {
            if window === panel { return true }
            current = window.parent
        }
        return false
    }

    public func present(anchor: CGRect? = nil) throws {
        let point = anchor.map { CGPoint(x: $0.midX, y: $0.midY) } ?? NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) ?? NSScreen.main ?? NSScreen.screens.first else {
            throw LookupWindowError.noScreen
        }
        let visible = screen.visibleFrame.insetBy(dx: 12, dy: 12)
        let keepsFrame = hasUserFrame || (state.isPinned && panel.isVisible)
        var size = panel.frame.size
        if !keepsFrame {
            size.width = min(size.width, visible.width); size.height = min(size.height, visible.height)
        }
        var origin = panel.frame.origin
        if !keepsFrame {
            let rect = anchor ?? CGRect(origin: point, size: .init(width: 1, height: 1))
            origin = LookupPanelPlacement.origin(anchor: rect, panelSize: size, visibleFrame: screen.visibleFrame)
        }
        // Retain a user-placed window on its current screen when the next lookup is elsewhere.
        let frameScreen = keepsFrame ? (NSScreen.screens.first { $0.frame.intersects(panel.frame) } ?? screen) : screen
        let limit = frameScreen.visibleFrame.insetBy(dx: 12, dy: 12)
        size.width = min(size.width, limit.width); size.height = min(size.height, limit.height)
        origin.x = min(max(origin.x, limit.minX), limit.maxX - size.width)
        origin.y = min(max(origin.y, limit.minY), limit.maxY - size.height)
        settingFrame = true
        panel.setFrame(CGRect(origin: origin, size: size), display: true)
        settingFrame = false
        try registerEscape()
        panel.orderFrontRegardless()
        if globalMonitor == nil {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
                MainActor.assumeIsolated { self?.dismissForOutsideClick() }
            }
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] event in
                MainActor.assumeIsolated {
                    if let self, !self.contains(event.window), event.window?.canBecomeMain == true {
                        self.dismissForOutsideClick()
                    }
                }
                return event
            }
        }
    }

    public func dismissForOutsideClick() {
        guard !state.isPinned, panel.attachedSheet == nil else { return }
        dismiss(reason: .outsideClick)
    }

    public func dismiss(notify: Bool = true, reason: LookupWindowDismissal = .explicit) {
        let wasVisible = panel.isVisible
        state.isPinned = false
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        globalMonitor = nil; localMonitor = nil
        unregisterEscape()
        panel.orderOut(nil)
        if notify && wasVisible { onDismiss(reason) }
    }

    public func windowShouldClose(_ sender: NSWindow) -> Bool { dismiss(); return false }
    public func windowDidMove(_ notification: Notification) { if !settingFrame && panel.isVisible { hasUserFrame = true } }
    public func windowDidResize(_ notification: Notification) { if !settingFrame && panel.isVisible { hasUserFrame = true } }

    private func unregisterEscape() {
        if let escape { UnregisterEventHotKey(escape) }; escape = nil
        if let handler { RemoveEventHandler(handler) }; handler = nil
    }
    isolated deinit {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        if let escape { UnregisterEventHotKey(escape) }
        if let handler { RemoveEventHandler(handler) }
    }

    private func registerEscape() throws {
        guard escape == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, data in
            guard let event, let data else { return OSStatus(eventNotHandledErr) }
            var key = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr, key.signature == 0x4c6b7570 else { return OSStatus(eventNotHandledErr) }
            return MainActor.assumeIsolated {
                let owner = Unmanaged<LookupWindowController>.fromOpaque(data).takeUnretainedValue()
                if owner.panel.attachedSheet == nil { owner.dismiss() }
                return noErr
            }
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { throw LookupWindowError.escapeRegistration(status) }
        // Non-exclusive registration lets zento and FlashDict panels coexist.
        let registration = RegisterEventHotKey(53, 0, EventHotKeyID(signature: 0x4c6b7570, id: 1), GetApplicationEventTarget(), 0, &escape)
        if registration != noErr {
            if let handler { RemoveEventHandler(handler) }; handler = nil
            throw LookupWindowError.escapeRegistration(registration)
        }
    }
}

@MainActor private final class LookupNativePanel: NSPanel {
    var onEscape: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { onEscape?() }
}
#endif
