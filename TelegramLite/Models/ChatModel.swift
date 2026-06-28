import Foundation

struct ChatModel: Identifiable, Hashable, Codable, Sendable {
    let id: Int64
    var title: String
    var lastMessage: TelegramMessage?
    var lastMessagePreview: String? { lastMessage?.content.displayText }
    var unreadCount: Int
    var order: Int64

    init(
        id: Int64,
        title: String,
        lastMessage: TelegramMessage? = nil,
        unreadCount: Int = 0,
        order: Int64 = 0
    ) {
        self.id = id
        self.title = title
        self.lastMessage = lastMessage
        self.unreadCount = unreadCount
        self.order = order
    }
}

typealias TelegramChat = ChatModel
