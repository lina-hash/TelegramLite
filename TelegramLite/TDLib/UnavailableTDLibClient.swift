import Foundation

final class UnavailableTDLibClient: TDLibClient, @unchecked Sendable {
    private let error: any Error

    init(error: any Error) {
        self.error = error
    }

    func start() {}

    func authorizationStates() -> AsyncStream<TDLibAuthorizationState> {
        AsyncStream { continuation in
            continuation.yield(.failed(error.localizedDescription))
            continuation.finish()
        }
    }

    func sendPhoneNumber(_ phoneNumber: String) async throws {
        throw error
    }

    func sendAuthenticationCode(_ code: String) async throws {
        throw error
    }

    func sendAuthenticationPassword(_ password: String) async throws {
        throw error
    }

    func fetchBlockedSenders() async throws -> Set<MessageSenderID> {
        throw error
    }

    func loadChats(limit: Int) async throws -> [TelegramChat] {
        throw error
    }

    func loadRecentMessages(chatID: Int64, limit: Int) async throws -> [TelegramMessage] {
        throw error
    }

    func searchMessages(chatID: Int64, query: String, limit: Int) async throws -> [TelegramMessage] {
        throw error
    }
}
