import Foundation
import FlashDictIntegrationContracts

nonisolated struct LookupResourceRoute: Equatable, Sendable {
    let dictionaryStableID: String
    let key: String

    init?(url: URL) {
        let scheme = url.scheme?.lowercased()
        let expectedHost: String
        if scheme == "mdict" {
            expectedHost = "resource-by-stable"
        } else if scheme == "sound" {
            expectedHost = "by-stable"
        } else {
            return nil
        }
        guard url.host?.lowercased() == expectedHost else { return nil }

        let encodedPath = URLComponents(
            url: url,
            resolvingAgainstBaseURL: false
        )?.percentEncodedPath ?? url.path
        let path = encodedPath.drop(while: { $0 == "/" })
        let parts = path.split(separator: "/", maxSplits: 1)
        guard parts.count == 2 else { return nil }

        let stableID = String(parts[0]).removingPercentEncoding?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let key = String(parts[1]).removingPercentEncoding?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let stableID, stableID.isEmpty == false,
              let key, key.isEmpty == false else {
            return nil
        }
        self.dictionaryStableID = stableID
        self.key = key
    }
}
