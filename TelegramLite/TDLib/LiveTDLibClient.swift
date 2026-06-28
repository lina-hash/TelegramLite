import Foundation

actor LiveTDLibClient: TDLibClient {
    private typealias JSON = [String: Any]
    private typealias ResponseContinuation = CheckedContinuation<JSON, Error>

    private let configuration: TDLibConfiguration
    private let authorizationStream: AsyncStream<TDLibAuthorizationState>
    private let authorizationContinuation: AsyncStream<TDLibAuthorizationState>.Continuation

    private var nativeClient: TDLibJSONNativeClient?
    private var receiveTask: Task<Void, Never>?
    private var pendingResponses: [String: ResponseContinuation] = [:]
    private var chatCache: [Int64: TelegramChat] = [:]
    private var hasProvidedTdlibParameters = false
    private var startupError: (any Error)?

    init(configuration: TDLibConfiguration) {
        self.configuration = configuration

        var continuation: AsyncStream<TDLibAuthorizationState>.Continuation!
        self.authorizationStream = AsyncStream { streamContinuation in
            continuation = streamContinuation
        }
        self.authorizationContinuation = continuation
    }

    nonisolated func start() {
        Task {
            await startIfNeeded()
        }
    }

    nonisolated func authorizationStates() -> AsyncStream<TDLibAuthorizationState> {
        authorizationStream
    }

    func sendPhoneNumber(_ phoneNumber: String) async throws {
        _ = try await request(TDLibJSONRequests.setAuthenticationPhoneNumber(phoneNumber))
    }

    func sendAuthenticationCode(_ code: String) async throws {
        _ = try await request(TDLibJSONRequests.checkAuthenticationCode(code))
    }

    func sendAuthenticationPassword(_ password: String) async throws {
        _ = try await request(TDLibJSONRequests.checkAuthenticationPassword(password))
    }

    func loadChats(limit: Int) async throws -> [TelegramChat] {
        let response = try await request(TDLibJSONRequests.getChats(limit: limit))
        guard TDLibJSONValue.type(in: response) == "chats" else { return [] }

        let ids = (response["chat_ids"] as? [Any] ?? [])
            .compactMap(TDLibJSONValue.int64)

        var chats: [TelegramChat] = []
        for id in ids {
            if let cached = chatCache[id] {
                chats.append(cached)
                continue
            }

            let chatResponse = try await request(TDLibJSONRequests.getChat(chatID: id))
            guard let chat = TDLibModelMapper.chat(from: chatResponse) else { continue }
            chatCache[id] = chat
            chats.append(chat)
        }

        return chats.sorted { lhs, rhs in
            if lhs.order == rhs.order {
                return lhs.id > rhs.id
            }
            return lhs.order > rhs.order
        }
    }

    func loadRecentMessages(chatID: Int64, limit: Int) async throws -> [TelegramMessage] {
        let response = try await request(TDLibJSONRequests.getChatHistory(chatID: chatID, limit: limit))
        let rawMessages = TDLibJSONValue.array(response["messages"]) ?? []
        return TDLibModelMapper.resolveReplyPreviews(in: rawMessages.compactMap(TDLibModelMapper.textMessage))
    }

    func searchMessages(chatID: Int64, query: String, limit: Int) async throws -> [TelegramMessage] {
        let response = try await request(TDLibJSONRequests.searchChatMessages(chatID: chatID, query: query, limit: limit))
        let rawMessages = TDLibJSONValue.array(response["messages"]) ?? []
        return TDLibModelMapper.resolveReplyPreviews(in: rawMessages.compactMap(TDLibModelMapper.textMessage))
    }

    func fetchBlockedSenders() async throws -> Set<MessageSenderID> {
        var offset = 0
        var blocked: Set<MessageSenderID> = []

        while true {
            let response = try await request(TDLibJSONRequests.getBlockedMessageSenders(offset: offset, limit: 100))
            let senders = TDLibJSONValue.array(response["senders"]) ?? []
            let senderIDs = senders.compactMap(TDLibModelMapper.senderID)
            blocked.formUnion(senderIDs)

            offset += senders.count
            let totalCount = TDLibJSONValue.int(response["total_count"]) ?? offset
            if senders.count < 100 || offset >= totalCount {
                break
            }
        }

        return blocked
    }

    private func startIfNeeded() {
        guard nativeClient == nil else { return }

        do {
            let runtime = try TDLibNativeRuntime.load()
            let client = try TDLibJSONNativeClient(runtime: runtime)
            nativeClient = client
            receiveTask = Task.detached(priority: .userInitiated) { [weak self, client] in
                while !Task.isCancelled {
                    guard let response = client.receive(timeout: 1.0) else { continue }
                    await self?.handleIncoming(response)
                }
            }

            client.send(Self.encode(TDLibJSONRequests.getAuthorizationState(), extra: "initial-auth-state"))
        } catch {
            startupError = error
            authorizationContinuation.yield(.failed(error.localizedDescription))
        }
    }

    private func request(_ payload: JSON) async throws -> JSON {
        startIfNeeded()

        guard nativeClient != nil else {
            throw startupError ?? TDLibNativeRuntimeError.createClientFailed
        }

        let extra = UUID().uuidString
        let request = Self.encode(payload, extra: extra)

        return try await withCheckedThrowingContinuation { continuation in
            Task {
                storePendingResponseAndSend(
                    extra: extra,
                    continuation: continuation,
                    request: request
                )
            }
        }
    }

    private func storePendingResponseAndSend(
        extra: String,
        continuation: ResponseContinuation,
        request: String
    ) {
        pendingResponses[extra] = continuation
        nativeClient?.send(request)
    }

    private func handleIncoming(_ json: String) {
        guard let object = Self.decode(json) else { return }

        if let extra = object["@extra"] as? String,
           let continuation = pendingResponses.removeValue(forKey: extra) {
            if TDLibJSONValue.type(in: object) == "error" {
                let error = TDLibError(
                    code: TDLibJSONValue.int(object["code"]) ?? -1,
                    message: TDLibJSONValue.string(object["message"]) ?? "Unknown error"
                )
                continuation.resume(throwing: error)
            } else {
                continuation.resume(returning: object)
            }

            if let state = TDLibModelMapper.authorizationState(from: object) {
                handleAuthorizationState(state)
            }
            return
        }

        if let state = TDLibModelMapper.authorizationState(from: object) {
            handleAuthorizationState(state)
            return
        }

        handleUpdate(object)
    }

    private func handleUpdate(_ object: JSON) {
        switch TDLibJSONValue.type(in: object) {
        case "updateAuthorizationState":
            guard let stateObject = TDLibJSONValue.dictionary(object["authorization_state"]),
                  let state = TDLibModelMapper.authorizationState(from: stateObject)
            else {
                return
            }
            handleAuthorizationState(state)

        case "updateNewChat":
            guard let chatObject = TDLibJSONValue.dictionary(object["chat"]),
                  let chat = TDLibModelMapper.chat(from: chatObject)
            else {
                return
            }
            chatCache[chat.id] = chat

        case "updateChatTitle":
            guard let chatID = TDLibJSONValue.int64(object["chat_id"]),
                  let title = TDLibJSONValue.string(object["title"]),
                  var chat = chatCache[chatID]
            else {
                return
            }
            chat.title = title
            chatCache[chatID] = chat

        case "updateChatLastMessage":
            guard let chatID = TDLibJSONValue.int64(object["chat_id"]),
                  var chat = chatCache[chatID]
            else {
                return
            }
            if let lastMessage = TDLibJSONValue.dictionary(object["last_message"]),
               let textMessage = TDLibModelMapper.textMessage(from: lastMessage) {
                chat.lastMessage = textMessage
            } else {
                chat.lastMessage = nil
            }
            chat.order = Self.order(from: object["positions"]) ?? chat.order
            chatCache[chatID] = chat

        case "updateChatPosition":
            guard let chatID = TDLibJSONValue.int64(object["chat_id"]),
                  let position = TDLibJSONValue.dictionary(object["position"]),
                  let list = TDLibJSONValue.dictionary(position["list"]),
                  TDLibJSONValue.type(in: list) == "chatListMain",
                  var chat = chatCache[chatID]
            else {
                return
            }
            chat.order = TDLibJSONValue.int64(position["order"]) ?? chat.order
            chatCache[chatID] = chat

        default:
            break
        }
    }

    private func handleAuthorizationState(_ state: TDLibAuthorizationState) {
        authorizationContinuation.yield(state)

        guard state == .waitTdlibParameters, !hasProvidedTdlibParameters else { return }
        hasProvidedTdlibParameters = true
        Task {
            do {
                _ = try await request(TDLibJSONRequests.setTdlibParameters(configuration))
            } catch {
                authorizationContinuation.yield(.failed(error.localizedDescription))
            }
        }
    }

    private static func encode(_ payload: JSON, extra: String) -> String {
        var request = payload
        request["@extra"] = extra

        guard JSONSerialization.isValidJSONObject(request),
              let data = try? JSONSerialization.data(withJSONObject: request, options: []),
              let json = String(data: data, encoding: .utf8)
        else {
            return #"{"@type":"getAuthorizationState"}"#
        }

        return json
    }

    private static func decode(_ json: String) -> JSON? {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? JSON
        else {
            return nil
        }
        return object
    }

    private static func order(from positionsValue: Any?) -> Int64? {
        guard let positions = positionsValue as? [[String: Any]] else { return nil }
        for position in positions {
            guard let list = TDLibJSONValue.dictionary(position["list"]),
                  TDLibJSONValue.type(in: list) == "chatListMain"
            else {
                continue
            }
            return TDLibJSONValue.int64(position["order"])
        }
        return nil
    }
}
