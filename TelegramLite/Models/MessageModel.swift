import Foundation

struct MessageModel: Identifiable, Hashable, Codable, Sendable {
    var id: String { "\(chatID):\(messageID)" }

    let messageID: Int64
    let chatID: Int64
    let senderID: MessageSenderID?
    let date: Date
    let isOutgoing: Bool
    let content: TelegramMessageContent
    var replyPreview: TelegramMessageReplyPreview?

    init(
        messageID: Int64,
        chatID: Int64,
        senderID: MessageSenderID?,
        date: Date,
        isOutgoing: Bool,
        content: TelegramMessageContent,
        replyPreview: TelegramMessageReplyPreview? = nil
    ) {
        self.messageID = messageID
        self.chatID = chatID
        self.senderID = senderID
        self.date = date
        self.isOutgoing = isOutgoing
        self.content = content
        self.replyPreview = replyPreview
    }
}

typealias TelegramMessage = MessageModel

struct TelegramMessageReplyPreview: Hashable, Codable, Sendable {
    let chatID: Int64?
    let messageID: Int64?
    let senderID: MessageSenderID?
    let text: String?

    init(
        chatID: Int64? = nil,
        messageID: Int64? = nil,
        senderID: MessageSenderID? = nil,
        text: String? = nil
    ) {
        self.chatID = chatID
        self.messageID = messageID
        self.senderID = senderID
        self.text = text
    }
}

enum TelegramMessageContent: Hashable, Codable, Sendable {
    case text(String)
    case unsupported(String)

    var displayText: String {
        switch self {
        case .text(let text):
            return text
        case .unsupported(let type):
            return "[\(type)]"
        }
    }
}
