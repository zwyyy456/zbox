import Foundation
public struct TranslationResult: Equatable, Sendable {
    public let sourceLanguageIdentifier: String
    public let targetLanguageIdentifier: String
    public let translatedText: String
    public init(sourceLanguageIdentifier: String, targetLanguageIdentifier: String, translatedText: String) {
        self.sourceLanguageIdentifier = sourceLanguageIdentifier
        self.targetLanguageIdentifier = targetLanguageIdentifier
        self.translatedText = translatedText
    }
}
public enum DeepLEndpoint: String, CaseIterable, Identifiable, Sendable {
    case free = "https://api-free.deepl.com/v2/translate"
    case paid = "https://api.deepl.com/v2/translate"
    public var id: String { rawValue }
    public var url: URL { URL(string: rawValue)! }
}
