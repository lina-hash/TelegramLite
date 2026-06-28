import Foundation

struct TDLibMessageService {
    private let client: any TDLibClient

    init(client: any TDLibClient) {
        self.client = client
    }

    func loadRecentMessages(chatID: Int64, limit: Int = 50) async throws -> [TelegramMessage] {
        try await client.loadRecentMessages(chatID: chatID, limit: limit)
    }

    func searchMessages(chatID: Int64, query: String, limit: Int = 50) async throws -> [TelegramMessage] {
        try await client.searchMessages(chatID: chatID, query: query, limit: limit)
    }
}
