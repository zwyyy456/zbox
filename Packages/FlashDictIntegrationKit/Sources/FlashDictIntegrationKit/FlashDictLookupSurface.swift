import FlashDictIntegrationContracts
import SwiftUI

public struct FlashDictLookupSurface: View {
    private let document: LookupDocument
    private let resourceProvider: any FlashDictResourceProviding
    private let selectionStates: [String: SenseSelectionState]
    private let onEvent: @MainActor (LookupSurfaceEvent) -> Void

    public init(
        document: LookupDocument,
        resourceProvider: any FlashDictResourceProviding,
        selectionStates: [String: SenseSelectionState] = [:],
        onEvent: @MainActor @escaping (LookupSurfaceEvent) -> Void
    ) {
        self.document = document
        self.resourceProvider = resourceProvider
        self.selectionStates = selectionStates
        self.onEvent = onEvent
    }

    public var body: some View {
        LookupSurfaceWebView(
            document: document,
            resourceProvider: resourceProvider,
            selectionStates: selectionStates,
            onEvent: onEvent
        )
    }
}
