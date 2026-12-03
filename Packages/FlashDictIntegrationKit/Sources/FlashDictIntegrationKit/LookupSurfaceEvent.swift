import Foundation
import FlashDictIntegrationContracts

public nonisolated enum LookupSurfaceEvent: Sendable {
    case senseSelected(SenseSelection)
    case entryRequested(term: String, anchor: String?)
    case flashDictNotRunning
    case resourceUnavailable
}
