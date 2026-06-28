import Foundation

protocol BlockedSenderProviding: Sendable {
    func fetchBlockedSenders() async throws -> Set<MessageSenderID>
}

@MainActor
final class BlockedSenderStore: ObservableObject {
    static let settingKey = "hideMessagesFromBlockedUsers"
    static let hiddenMessagePlaceholder = MessageVisibilityFilter.hiddenMessagePlaceholder

    @Published private(set) var blockedSenderIDs: Set<MessageSenderID> = []
    @Published var hidesMessagesFromBlockedUsers: Bool {
        didSet {
            userDefaults.set(hidesMessagesFromBlockedUsers, forKey: Self.settingKey)
        }
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        if userDefaults.object(forKey: Self.settingKey) == nil {
            self.hidesMessagesFromBlockedUsers = true
        } else {
            self.hidesMessagesFromBlockedUsers = userDefaults.bool(forKey: Self.settingKey)
        }
    }

    func replaceAll(_ senderIDs: Set<MessageSenderID>) {
        blockedSenderIDs = senderIDs
    }

    func refresh(using provider: any BlockedSenderProviding) async throws {
        let senderIDs = try await provider.fetchBlockedSenders()
        replaceAll(senderIDs)
    }

    func isBlocked(_ senderID: MessageSenderID?) -> Bool {
        filter.isBlocked(senderID)
    }

    func shouldHideMessage(_ message: TelegramMessage) -> Bool {
        filter.shouldHideMessage(message)
    }

    func visibleMessages(_ messages: [TelegramMessage]) -> [TelegramMessage] {
        filter.visibleMessages(messages)
    }

    func chatListPreview(for chat: TelegramChat) -> String? {
        filter.chatListPreview(for: chat)
    }

    func shouldSuppressNotification(for message: TelegramMessage) -> Bool {
        filter.shouldSuppressNotification(for: message)
    }

    func visibleSearchResults(_ messages: [TelegramMessage]) -> [TelegramMessage] {
        filter.visibleSearchResults(messages)
    }

    func visibleSharedItems(_ items: [SharedMessageItem]) -> [SharedMessageItem] {
        filter.visibleSharedItems(items)
    }

    func quotePreviewText(for message: TelegramMessage) -> String? {
        filter.quotePreviewText(for: message)
    }

    var filter: MessageVisibilityFilter {
        MessageVisibilityFilter(
            blockedSenderIDs: blockedSenderIDs,
            hidesMessagesFromBlockedUsers: hidesMessagesFromBlockedUsers
        )
    }
}
