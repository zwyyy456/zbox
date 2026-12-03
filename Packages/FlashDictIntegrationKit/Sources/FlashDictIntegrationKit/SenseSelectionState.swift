import Foundation
import FlashDictIntegrationContracts

public nonisolated enum SenseSelectionState: Equatable, Sendable {
    case adding
    case added
    case rejectedQuota
    case failed(message: String)

    var javascriptValue: String {
        switch self {
        case .adding:
            "adding"
        case .added:
            "added"
        case .rejectedQuota:
            "rejectedQuota"
        case .failed:
            "failed"
        }
    }
}
