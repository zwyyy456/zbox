import Foundation
import FlashDictIntegrationContracts
@preconcurrency import Network

public protocol FlashDictResourceProviding: Sendable {
    func loadResource(
        dictionaryStableID: String,
        key: String
    ) async throws -> LookupResource
}

public nonisolated enum FlashDictIntegrationError: Error, Sendable, Equatable {
    case flashDictNotRunning
    case primaryDictionaryUnavailable
    case noResult
    case resourceUnavailable
    case incompatibleProtocol
    case invalidRequest
    case requestFailed(message: String?)
}

public actor FlashDictBridgeClient: FlashDictResourceProviding {
    private let socketURL: URL
    private let transport: any FlashDictBridgeTransporting
    private let encoder = JSONEncoder()
    private let resourceCache: NSCache<NSString, LookupResourceBox> = {
        let cache = NSCache<NSString, LookupResourceBox>()
        cache.totalCostLimit = 64 * 1024 * 1024
        return cache
    }()

    public init(socketURL: URL) {
        self.socketURL = socketURL
        self.transport = NetworkFlashDictBridgeTransport()
    }

    init(
        socketURL: URL,
        transport: any FlashDictBridgeTransporting
    ) {
        self.socketURL = socketURL
        self.transport = transport
    }

    public static func production(bundle: Bundle = .main) throws -> FlashDictBridgeClient {
        guard let locations = FlashDictBridgeFileLocations.production(bundle: bundle) else {
            throw FlashDictIntegrationError.requestFailed(message: nil)
        }
        return FlashDictBridgeClient(socketURL: locations.socketURL)
    }

    public func lookup(term: String, requestID: UUID) async throws -> LookupDocument {
        let frame = try await send(.lookup(term: term, requestID: requestID))
        guard let document = frame.response.lookupDocument else {
            throw FlashDictIntegrationError.requestFailed(message: nil)
        }
        return document
    }

    public func loadResource(
        dictionaryStableID: String,
        key: String
    ) async throws -> LookupResource {
        let cacheKey = resourceCacheKey(
            dictionaryStableID: dictionaryStableID,
            key: key
        )
        if let cached = resourceCache.object(forKey: cacheKey) {
            return cached.resource
        }

        let frame = try await send(
            .resource(
                dictionaryStableID: dictionaryStableID,
                key: key,
                requestID: UUID()
            )
        )
        guard let descriptor = frame.response.resource else {
            throw FlashDictIntegrationError.requestFailed(message: nil)
        }
        let resource = LookupResource(
            data: frame.body,
            mimeType: descriptor.mimeType
        )
        resourceCache.setObject(
            LookupResourceBox(resource),
            forKey: cacheKey,
            cost: resource.data.count
        )
        return resource
    }

    public func createFlashcard(
        seed: FlashcardSeed,
        context: FlashcardCreationContext
    ) async throws -> FlashcardCreationResult {
        let frame = try await send(
            .createFlashcard(
                seed: seed,
                context: context,
                requestID: UUID()
            )
        )
        guard let result = frame.response.flashcardCreation else {
            throw FlashDictIntegrationError.requestFailed(message: nil)
        }
        return result
    }

    public func createDictionaryLookupFlashcard(
        dictionaryStableID: String,
        dictionaryName: String,
        term: String,
        context: FlashcardCreationContext,
        requestID: UUID = UUID()
    ) async throws -> FlashcardCreationResult {
        let frame = try await send(.createDictionaryLookupFlashcard(
            dictionaryStableID: dictionaryStableID,
            dictionaryName: dictionaryName, term: term,
            context: context, requestID: requestID
        ))
        guard let result = frame.response.flashcardCreation else {
            throw FlashDictIntegrationError.requestFailed(message: nil)
        }
        return result
    }

    public func prepareContextualLookup(presentationID: UUID, anchor: CGRect?) async throws {
        _ = try await send(.prepareContextualLookup(presentationID: presentationID,
            anchor: anchor.map { FlashDictLookupAnchor(x: $0.minX, y: $0.minY, width: $0.width, height: $0.height) }, requestID: UUID()))
    }

    public func presentContextualLookup(
        term: String, context: FlashcardCreationContext?, requestID: UUID, anchor: CGRect? = nil, contextIsFragment: Bool = false
    ) async throws {
        _ = try await send(.presentContextualLookup(
            term: term, context: context, requestID: requestID, anchor: anchor.map { FlashDictLookupAnchor(x: $0.minX, y: $0.minY, width: $0.width, height: $0.height) }, contextIsFragment: contextIsFragment
        ))
    }

    public func updateContextualLookup(term: String, context: FlashcardCreationContext, presentationID: UUID, contextIsFragment: Bool = false) async throws {
        _ = try await send(.updateContextualLookup(term: term, context: context, presentationID: presentationID, requestID: UUID(), contextIsFragment: contextIsFragment))
    }
    public func dismissContextualLookup(presentationID: UUID) async throws {
        _ = try await send(.dismissContextualLookup(presentationID: presentationID, requestID: UUID()))
    }

    private func send(
        _ request: FlashDictBridgeRequest
    ) async throws -> FlashDictBridgeResponseFrame {
        var requestData = try encoder.encode(request)
        requestData.append(Data("\n".utf8))

        let frame: FlashDictBridgeResponseFrame
        do {
            frame = try await transport.exchange(
                requestData: requestData,
                socketURL: socketURL
            )
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as FlashDictIntegrationError {
            throw error
        } catch {
            throw FlashDictIntegrationError.requestFailed(message: nil)
        }

        let response = frame.response
        guard response.protocolVersion == FlashDictIntegrationContract.protocolVersion else {
            throw FlashDictIntegrationError.incompatibleProtocol
        }
        guard response.requestID == request.requestID else {
            throw FlashDictIntegrationError.requestFailed(message: "request ID mismatch")
        }
        if let failure = response.failure {
            throw integrationError(for: failure)
        }
        return frame
    }

    private func integrationError(
        for failure: FlashDictBridgeFailure
    ) -> FlashDictIntegrationError {
        switch failure.code {
        case .flashDictNotRunning:
            return .flashDictNotRunning
        case .primaryDictionaryUnavailable:
            return .primaryDictionaryUnavailable
        case .noResult:
            return .noResult
        case .resourceUnavailable:
            return .resourceUnavailable
        case .incompatibleProtocol:
            return .incompatibleProtocol
        case .invalidRequest:
            return .invalidRequest
        case .requestFailed:
            return .requestFailed(message: failure.message)
        }
    }

    private func resourceCacheKey(
        dictionaryStableID: String,
        key: String
    ) -> NSString {
        "\(dictionaryStableID.utf8.count):\(dictionaryStableID)\(key)" as NSString
    }
}

protocol FlashDictBridgeTransporting: Sendable {
    func exchange(
        requestData: Data,
        socketURL: URL
    ) async throws -> FlashDictBridgeResponseFrame
}

struct FlashDictBridgeResponseFrame: Sendable {
    let response: FlashDictBridgeResponse
    let body: Data
}

private final class LookupResourceBox: NSObject {
    let resource: LookupResource

    init(_ resource: LookupResource) {
        self.resource = resource
    }
}

private struct NetworkFlashDictBridgeTransport: FlashDictBridgeTransporting {
    func exchange(
        requestData: Data,
        socketURL: URL
    ) async throws -> FlashDictBridgeResponseFrame {
        let exchange = NetworkFlashDictBridgeExchange(
            requestData: requestData,
            socketURL: socketURL
        )
        return try await exchange.start()
    }
}

private actor NetworkFlashDictBridgeExchange {
    private let requestData: Data
    private let connection: NWConnection
    private let decoder = JSONDecoder()
    private var continuation: CheckedContinuation<FlashDictBridgeResponseFrame, Error>?
    private var headerBuffer = Data()
    private var bodyBuffer = Data()
    private var response: FlashDictBridgeResponse?
    private var expectedBodyLength: Int?
    private var timeoutTask: Task<Void, Never>?
    private var isConnected = false

    init(requestData: Data, socketURL: URL) {
        self.requestData = requestData
        self.connection = NWConnection(
            to: .unix(path: socketURL.path),
            using: .tcp
        )
    }

    func start() async throws -> FlashDictBridgeResponseFrame {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                guard Task.isCancelled == false else {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                self.continuation = continuation
                startConnectionTimeout()
                connection.stateUpdateHandler = { [weak self] state in
                    Task {
                        await self?.handle(state)
                    }
                }
                connection.start(queue: .global(qos: .userInitiated))
                receiveResponse()
            }
        } onCancel: { [weak self] in
            Task {
                await self?.finish(throwing: CancellationError())
            }
        }
    }

    private func handle(_ state: NWConnection.State) {
        switch state {
        case .ready:
            isConnected = true
            startRequestTimeout()
            sendRequest()
        case .failed:
            // 已连接时由 send/receive 回调收敛结果，避免抢先丢弃缓冲响应。
            if isConnected == false {
                finish(throwing: FlashDictIntegrationError.flashDictNotRunning)
            }
        case .cancelled:
            if continuation != nil {
                finish(throwing: transportError())
            }
        default:
            break
        }
    }

    private func sendRequest() {
        connection.send(
            content: requestData,
            contentContext: .finalMessage,
            isComplete: true,
            completion: .contentProcessed { [weak self] error in
                Task {
                    await self?.handleSendCompleted(error: error)
                }
            }
        )
    }

    private func startConnectionTimeout() {
        timeoutTask?.cancel()
        timeoutTask = Task { [weak self] in
            do {
                try await Task.sleep(for: Self.connectionTimeout)
            } catch {
                return
            }
            await self?.finish(
                throwing: FlashDictIntegrationError.flashDictNotRunning
            )
        }
    }

    private func startRequestTimeout() {
        timeoutTask?.cancel()
        timeoutTask = Task { [weak self] in
            do {
                try await Task.sleep(for: Self.requestTimeout)
            } catch {
                return
            }
            await self?.finish(
                throwing: FlashDictIntegrationError.requestFailed(
                    message: "request timed out"
                )
            )
        }
    }

    private func handleSendCompleted(error: NWError?) {
        if error != nil {
            finish(throwing: transportError())
        }
    }

    private func receiveResponse() {
        connection.receive(
            minimumIncompleteLength: 1,
            maximumLength: 1024 * 1024
        ) { [weak self] data, _, isComplete, error in
            Task {
                await self?.handleReceived(
                    data: data,
                    isComplete: isComplete,
                    error: error
                )
            }
        }
    }

    private func handleReceived(
        data: Data?,
        isComplete: Bool,
        error: NWError?
    ) {
        if error != nil {
            finish(throwing: transportError())
            return
        }
        if let data, data.isEmpty == false {
            guard consume(data) else { return }
        }
        if isComplete {
            guard let response,
                  let expectedBodyLength,
                  bodyBuffer.count == expectedBodyLength else {
                finish(throwing: FlashDictIntegrationError.requestFailed(message: nil))
                return
            }
            finish(
                returning: FlashDictBridgeResponseFrame(
                    response: response,
                    body: bodyBuffer
                )
            )
            return
        }
        receiveResponse()
    }

    private func consume(_ data: Data) -> Bool {
        if expectedBodyLength == nil {
            headerBuffer.append(data)
            guard let newline = headerBuffer.firstIndex(of: 0x0A) else {
                return true
            }

            let headerData = Data(headerBuffer[..<newline])
            let bodyStart = headerBuffer.index(after: newline)
            let initialBody = Data(headerBuffer[bodyStart...])
            let decodedResponse: FlashDictBridgeResponse
            do {
                decodedResponse = try decoder.decode(
                    FlashDictBridgeResponse.self,
                    from: headerData
                )
            } catch {
                finish(throwing: FlashDictIntegrationError.requestFailed(message: nil))
                return false
            }
            let bodyLength = decodedResponse.resource?.bodyLength ?? 0
            guard bodyLength >= 0 else {
                finish(throwing: FlashDictIntegrationError.requestFailed(message: nil))
                return false
            }
            response = decodedResponse
            expectedBodyLength = bodyLength
            headerBuffer.removeAll(keepingCapacity: false)
            bodyBuffer.append(initialBody)
        } else {
            bodyBuffer.append(data)
        }

        guard let expectedBodyLength,
              bodyBuffer.count <= expectedBodyLength else {
            finish(throwing: FlashDictIntegrationError.requestFailed(message: nil))
            return false
        }
        return true
    }

    private func transportError() -> FlashDictIntegrationError {
        if isConnected {
            return .requestFailed(message: nil)
        }
        return .flashDictNotRunning
    }

    private func finish(returning frame: FlashDictBridgeResponseFrame) {
        guard let continuation else { return }
        self.continuation = nil
        timeoutTask?.cancel()
        timeoutTask = nil
        connection.stateUpdateHandler = nil
        connection.cancel()
        continuation.resume(returning: frame)
    }

    private func finish(throwing error: Error) {
        guard let continuation else { return }
        self.continuation = nil
        timeoutTask?.cancel()
        timeoutTask = nil
        connection.stateUpdateHandler = nil
        connection.cancel()
        continuation.resume(throwing: error)
    }

    private static let connectionTimeout: Duration = .seconds(2)
    private static let requestTimeout: Duration = .seconds(15)
}
