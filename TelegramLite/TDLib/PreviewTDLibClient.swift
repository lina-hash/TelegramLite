import Foundation

final class PreviewTDLibClient: TDLibClient, @unchecked Sendable {
    private let blockedSender = MessageSenderID.user(42)

    func start() {}

    func authorizationStates() -> AsyncStream<TDLibAuthorizationState> {
        AsyncStream { continuation in
            continuation.yield(.ready)
            continuation.finish()
        }
    }

    func sendPhoneNumber(_ phoneNumber: String) async throws {}

    func sendAuthenticationCode(_ code: String) async throws {}

    func sendAuthenticationPassword(_ password: String) async throws {}

    func fetchBlockedSenders() async throws -> Set<MessageSenderID> {
        [blockedSender]
    }

    func loadChats(limit: Int) async throws -> [TelegramChat] {
        [
            TelegramChat(
                id: 1,
                title: "Design Notes",
                lastMessage: TelegramMessage(
                    messageID: 2001,
                    chatID: 1,
                    senderID: .user(7),
                    date: .now,
                    isOutgoing: false,
                    content: .text("Prototype message filtering")
                ),
                unreadCount: 2,
                order: 20
            ),
            TelegramChat(
                id: 2,
                title: "Saved Messages",
                lastMessage: TelegramMessage(
                    messageID: 2002,
                    chatID: 2,
                    senderID: blockedSender,
                    date: .now,
                    isOutgoing: false,
                    content: .text("This preview is hidden when filtering is on")
                ),
                unreadCount: 0,
                order: 10
            )
        ]
        .prefix(limit)
        .map { $0 }
    }

    func loadRecentMessages(chatID: Int64, limit: Int) async throws -> [TelegramMessage] {
        [
            TelegramMessage(
                messageID: 1003,
                chatID: chatID,
                senderID: .user(7),
                date: .now,
                isOutgoing: false,
                content: .text("Visible preview message")
            ),
            TelegramMessage(
                messageID: 1002,
                chatID: chatID,
                senderID: blockedSender,
                date: .now.addingTimeInterval(-60),
                isOutgoing: false,
                content: .text("This preview message is hidden when filtering is on")
            ),
            TelegramMessage(
                messageID: 1001,
                chatID: chatID,
                senderID: .user(1),
                date: .now.addingTimeInterval(-120),
                isOutgoing: true,
                content: .text("Outgoing text message")
            )
        ]
        .prefix(limit)
        .map { $0 }
    }

    func searchMessages(chatID: Int64, query: String, limit: Int) async throws -> [TelegramMessage] {
        try await loadRecentMessages(chatID: chatID, limit: limit)
            .filter { $0.content.displayText.localizedCaseInsensitiveContains(query) }
    }
}
