import Foundation

public nonisolated enum BrowserExtensionFamily: String, Codable, Sendable {
    case chromium
    case firefox
    case safari
}

public nonisolated enum BrowserExtensionConfigurationKey {
    public static let chromiumExtensionID = "FlashDictChromiumExtensionID"
    public static let chromiumStoreURL = "FlashDictChromiumExtensionStoreURL"
    public static let firefoxStoreURL = "FlashDictFirefoxExtensionStoreURL"
}

public nonisolated enum BrowserExtensionIdentifier {
    public static let firefox = "flashdict-browser@hyperseek.tech"
}

public nonisolated struct BrowserConnectionRecord: Codable, Equatable, Sendable {
    public let extensionFamily: BrowserExtensionFamily
    public let extensionID: String
    public let extensionVersion: String
    public let connectedAt: Date

    public init(
        extensionFamily: BrowserExtensionFamily,
        extensionID: String,
        extensionVersion: String,
        connectedAt: Date
    ) {
        self.extensionFamily = extensionFamily
        self.extensionID = extensionID
        self.extensionVersion = extensionVersion
        self.connectedAt = connectedAt
    }
}

public nonisolated extension FlashDictBridgeFileLocations {
    var browserConnectionRecordsDirectoryURL: URL {
        appGroupRootURL.appending(
            path: Self.browserConnectionRecordsDirectoryName,
            directoryHint: .isDirectory
        )
    }

    func browserConnectionRecordURL(
        for extensionFamily: BrowserExtensionFamily
    ) -> URL {
        browserConnectionRecordsDirectoryURL.appending(
            path: "\(extensionFamily.rawValue).json",
            directoryHint: .notDirectory
        )
    }

    private static var browserConnectionRecordsDirectoryName: String {
        #if DEBUG
        "browser-connections-debug"
        #else
        "browser-connections"
        #endif
    }
}
