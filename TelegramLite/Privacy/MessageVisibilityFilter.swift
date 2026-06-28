import Foundation

struct MessageVisibilityFilter: Sendable {
    static let hiddenMessagePlaceholder = "Hidden message"

    let blockedSenderIDs: Set<MessageSenderID>
    let hidesMessagesFromBlockedUsers: Bool

    func isBlocked(_ senderID: MessageSenderID?) -> Bool {
        guard let senderID else { return false }
        return blockedSenderIDs.contains(senderID)
    }

    func shouldHideMessage(_ message: TelegramMessage) -> Bool {
        hidesMessagesFromBlockedUsers && isBlocked(message.senderID)
    }

    func visibleMessages(_ messages: [TelegramMessage]) -> [TelegramMessage] {
        messages.filter { !shouldHideMessage($0) }
    }

    func chatListPreview(for chat: TelegramChat) -> String? {
        guard let lastMessage = chat.lastMessage else { return nil }
        guard !shouldHideMessage(lastMessage) else { return nil }
        return lastMessage.content.displayText
    }

    func shouldSuppressNotification(for message: TelegramMessage) -> Bool {
        shouldHideMessage(message)
    }

    func visibleSearchResults(_ messages: [TelegramMessage]) -> [TelegramMessage] {
        visibleMessages(messages)
    }

    func visibleSharedItems(_ items: [SharedMessageItem]) -> [SharedMessageItem] {
        items.filter { !shouldHideMessage($0.message) }
    }

    func quotePreviewText(for message: TelegramMessage) -> String? {
        guard let replyPreview = message.replyPreview else { return nil }
        if hidesMessagesFromBlockedUsers && isBlocked(replyPreview.senderID) {
            return Self.hiddenMessagePlaceholder
        }
        return replyPreview.text
    }
}
