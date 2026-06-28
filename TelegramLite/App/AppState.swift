import Foundation

@MainActor
final class AppState: ObservableObject {
    @Published var authorizationState: TDLibAuthorizationState = .unknown
    @Published var lastError: String?

    let blockedSenderStore: BlockedSenderStore

    private let tdlibClient: any TDLibClient
    private let authService: TDLibAuthService
    private let chatService: TDLibChatService
    private let messageService: TDLibMessageService
    private var authorizationTask: Task<Void, Never>?

    init(
        tdlibClient: (any TDLibClient)? = nil,
        blockedSenderStore: BlockedSenderStore? = nil
    ) {
        let client = tdlibClient ?? Self.makeDefaultTDLibClient()
        self.tdlibClient = client
        self.authService = TDLibAuthService(client: client)
        self.chatService = TDLibChatService(client: client)
        self.messageService = TDLibMessageService(client: client)
        self.blockedSenderStore = blockedSenderStore ?? BlockedSenderStore()
    }

    func start() {
        guard authorizationTask == nil else { return }
        authorizationTask = Task { [weak self] in
            guard let self else { return }
            for await state in authService.authorizationStates() {
                self.authorizationState = state
                if case .failed(let message) = state {
                    self.lastError = message
                } else if state == .ready {
                    self.refreshBlockedSenders()
                }
            }
        }
        authService.start()
    }

    func submitPhoneNumber(_ phoneNumber: String) {
        Task { await runAuthStep { try await authService.submitPhoneNumber(phoneNumber) } }
    }

    func submitCode(_ code: String) {
        Task { await runAuthStep { try await authService.submitCode(code) } }
    }

    func submitPassword(_ password: String) {
        Task { await runAuthStep { try await authService.submitPassword(password) } }
    }

    func refreshBlockedSenders() {
        Task {
            await refreshBlockedSendersNow()
        }
    }

    func refreshBlockedSendersNow() async {
        guard authorizationState == .ready else { return }
        do {
            try await blockedSenderStore.refresh(using: tdlibClient)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    func loadChats() async -> [TelegramChat] {
        do {
            let chats = try await chatService.loadChats(limit: 30)
            lastError = nil
            return chats
        } catch {
            lastError = error.localizedDescription
            return []
        }
    }

    func loadRecentMessages(chatID: Int64) async -> [TelegramMessage] {
        do {
            let messages = try await messageService.loadRecentMessages(chatID: chatID, limit: 50)
            lastError = nil
            return messages
        } catch {
            lastError = error.localizedDescription
            return []
        }
    }

    func searchMessages(chatID: Int64, query: String) async -> [TelegramMessage] {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }

        do {
            let messages = try await messageService.searchMessages(chatID: chatID, query: query, limit: 50)
            lastError = nil
            return messages
        } catch {
            lastError = error.localizedDescription
            return []
        }
    }

    private func runAuthStep(_ step: () async throws -> Void) async {
        do {
            try await step()
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    private static func makeDefaultTDLibClient() -> any TDLibClient {
        do {
            let configuration = try TDLibConfiguration.appDefault()
            return LiveTDLibClient(configuration: configuration)
        } catch {
            return UnavailableTDLibClient(error: error)
        }
    }
}
