import Foundation

struct TDLibChatService {
    private let client: any TDLibClient

    init(client: any TDLibClient) {
        self.client = client
    }

    func loadChats(limit: Int = 30) async throws -> [TelegramChat] {
        try await client.loadChats(limit: limit)
    }
}
