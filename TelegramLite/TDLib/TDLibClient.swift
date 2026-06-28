import Foundation

protocol TDLibClient: BlockedSenderProviding {
    func start()
    func authorizationStates() -> AsyncStream<TDLibAuthorizationState>

    func sendPhoneNumber(_ phoneNumber: String) async throws
    func sendAuthenticationCode(_ code: String) async throws
    func sendAuthenticationPassword(_ password: String) async throws

    func loadChats(limit: Int) async throws -> [TelegramChat]
    func loadRecentMessages(chatID: Int64, limit: Int) async throws -> [TelegramMessage]
    func searchMessages(chatID: Int64, query: String, limit: Int) async throws -> [TelegramMessage]
}

struct TDLibError: LocalizedError, Sendable {
    let code: Int
    let message: String

    var errorDescription: String? {
        "TDLib error \(code): \(message)"
    }
}
