import Foundation

public nonisolated struct FlashDictBridgeFileLocations: Sendable {
    public static let appGroupConfigurationKey = "FlashDictIntegrationAppGroupIdentifier"

#if DEBUG
    public static let socketFilename = "bridge-debug.sock"
#else
    public static let socketFilename = "bridge.sock"
#endif

    public let appGroupRootURL: URL

    public init(appGroupRootURL: URL) {
        self.appGroupRootURL = appGroupRootURL
    }

    public var socketURL: URL {
        appGroupRootURL.appending(path: Self.socketFilename, directoryHint: .notDirectory)
    }

    public static func production(
        bundle: Bundle = .main,
        containerURL: (String) -> URL? = {
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0)
        }
    ) -> Self? {
        guard let identifier = bundle.object(
            forInfoDictionaryKey: appGroupConfigurationKey
        ) as? String,
        identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false,
        let rootURL = containerURL(identifier) else {
            return nil
        }
        return Self(appGroupRootURL: rootURL)
    }
}
