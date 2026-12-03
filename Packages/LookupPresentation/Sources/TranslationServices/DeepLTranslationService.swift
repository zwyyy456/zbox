import Foundation

public protocol TranslationHTTPTransport: Sendable {
    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

public actor URLSessionTranslationHTTPTransport: TranslationHTTPTransport {
    private let session: URLSession

    public init(session: URLSession = URLSession(configuration: .ephemeral)) {
        self.session = session
    }

    public func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw DeepLTranslationError.invalidResponse
        }
        return (data, response)
    }
}

public enum DeepLTranslationError: Error, Equatable {
    case invalidEndpoint
    case invalidResponse
    case unauthorized
    case httpStatus(Int)
    case emptyTranslation
}

public struct DeepLTranslationService: Sendable {
    private let transport: any TranslationHTTPTransport

    public init(transport: any TranslationHTTPTransport) {
        self.transport = transport
    }

    public func translate(
        text: String,
        targetLanguageIdentifier: String,
        endpoint: URL,
        apiKey: String,
        sourceLanguageIdentifier: String? = nil
    ) async throws -> TranslationResult {
        guard endpoint.scheme == "https",
              DeepLEndpoint.allCases.contains(where: { $0.url == endpoint })
        else {
            throw DeepLTranslationError.invalidEndpoint
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("DeepL-Auth-Key \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(
            DeepLRequest(
                text: [text],
                targetLanguage: Self.deepLLanguageCode(targetLanguageIdentifier),
                sourceLanguage: sourceLanguageIdentifier?.split(separator: "-").first.map { $0.uppercased() }
            )
        )

        let (data, response) = try await transport.data(for: request)
        guard response.statusCode == 200 else {
            if response.statusCode == 401 || response.statusCode == 403 {
                throw DeepLTranslationError.unauthorized
            }
            throw DeepLTranslationError.httpStatus(response.statusCode)
        }

        let payload: DeepLResponse
        do {
            payload = try JSONDecoder().decode(DeepLResponse.self, from: data)
        } catch {
            throw DeepLTranslationError.invalidResponse
        }
        guard let translation = payload.translations.first,
              translation.text.isEmpty == false
        else {
            throw DeepLTranslationError.emptyTranslation
        }
        return TranslationResult(
            sourceLanguageIdentifier: translation.detectedSourceLanguage.lowercased(),
            targetLanguageIdentifier: targetLanguageIdentifier,
            translatedText: translation.text
        )
    }

    private static func deepLLanguageCode(_ identifier: String) -> String {
        switch identifier {
        case "zh-Hans": "ZH-HANS"
        case "zh-Hant": "ZH-HANT"
        case "en": "EN-US"
        default: identifier.uppercased()
        }
    }
}

private struct DeepLRequest: Encodable {
    let text: [String]
    let targetLanguage: String
    let sourceLanguage: String?

    enum CodingKeys: String, CodingKey {
        case text
        case targetLanguage = "target_lang"
        case sourceLanguage = "source_lang"
    }
}

private struct DeepLResponse: Decodable {
    let translations: [Translation]

    struct Translation: Decodable {
        let detectedSourceLanguage: String
        let text: String

        enum CodingKeys: String, CodingKey {
            case detectedSourceLanguage = "detected_source_language"
            case text
        }
    }
}
