import XCTest
@testable import TelegramLite

@MainActor
final class BlockedSenderStoreTests: XCTestCase {
    func testShouldHideMessageWhenSenderIsBlockedAndSettingIsEnabled() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.user(42)])

        let message = TelegramMessage(
            messageID: 1,
            chatID: 1,
            senderID: .user(42),
            date: .now,
            isOutgoing: false,
            content: .text("Hidden")
        )

        XCTAssertTrue(store.shouldHideMessage(message))
    }

    func testShouldRenderBlockedSenderWhenSettingIsDisabled() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.user(42)])
        store.hidesMessagesFromBlockedUsers = false

        let message = TelegramMessage(
            messageID: 1,
            chatID: 1,
            senderID: .user(42),
            date: .now,
            isOutgoing: false,
            content: .text("Visible")
        )

        XCTAssertFalse(store.shouldHideMessage(message))
    }

    func testShouldHideMessageWhenSenderChatIsBlocked() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.chat(9001)])

        let message = TelegramMessage(
            messageID: 1,
            chatID: 1,
            senderID: .chat(9001),
            date: .now,
            isOutgoing: false,
            content: .text("Hidden anonymous admin message")
        )

        XCTAssertTrue(store.shouldHideMessage(message))
    }

    func testReplacingBlockedSenderSetMakesPreviouslyHiddenMessageVisible() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.user(42)])

        let message = TelegramMessage(
            messageID: 1,
            chatID: 1,
            senderID: .user(42),
            date: .now,
            isOutgoing: false,
            content: .text("Visible after unblock refresh")
        )

        XCTAssertTrue(store.shouldHideMessage(message))

        store.replaceAll([])

        XCTAssertFalse(store.shouldHideMessage(message))
    }

    func testChatListPreviewIsRemovedWhenLastMessageSenderIsBlocked() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.user(42)])

        let chat = TelegramChat(
            id: 1,
            title: "Group",
            lastMessage: TelegramMessage(
                messageID: 2,
                chatID: 1,
                senderID: .user(42),
                date: .now,
                isOutgoing: false,
                content: .text("Do not preview this")
            )
        )

        XCTAssertNil(store.chatListPreview(for: chat))
    }

    func testNotificationIsSuppressedForBlockedSender() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.user(42)])

        let message = TelegramMessage(
            messageID: 1,
            chatID: 1,
            senderID: .user(42),
            date: .now,
            isOutgoing: false,
            content: .text("No notification")
        )

        XCTAssertTrue(store.shouldSuppressNotification(for: message))
    }

    func testSearchResultsHideBlockedSenders() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.user(42)])

        let visible = TelegramMessage(
            messageID: 1,
            chatID: 1,
            senderID: .user(7),
            date: .now,
            isOutgoing: false,
            content: .text("Visible result")
        )
        let hidden = TelegramMessage(
            messageID: 2,
            chatID: 1,
            senderID: .user(42),
            date: .now,
            isOutgoing: false,
            content: .text("Hidden result")
        )

        XCTAssertEqual(store.visibleSearchResults([visible, hidden]), [visible])
    }

    func testSharedItemsHideBlockedSenders() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.user(42)])

        let visibleMessage = TelegramMessage(
            messageID: 1,
            chatID: 1,
            senderID: .user(7),
            date: .now,
            isOutgoing: false,
            content: .text("Visible link")
        )
        let hiddenMessage = TelegramMessage(
            messageID: 2,
            chatID: 1,
            senderID: .user(42),
            date: .now,
            isOutgoing: false,
            content: .text("Hidden link")
        )

        let visible = SharedMessageItem(kind: .link, message: visibleMessage, title: "Visible")
        let hidden = SharedMessageItem(kind: .link, message: hiddenMessage, title: "Hidden")

        XCTAssertEqual(store.visibleSharedItems([visible, hidden]), [visible])
    }

    func testQuotePreviewUsesHiddenMessagePlaceholderWhenOriginalSenderIsBlocked() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = BlockedSenderStore(userDefaults: defaults)
        store.replaceAll([.user(42)])

        let message = TelegramMessage(
            messageID: 2,
            chatID: 1,
            senderID: .user(7),
            date: .now,
            isOutgoing: false,
            content: .text("Visible reply"),
            replyPreview: TelegramMessageReplyPreview(
                chatID: 1,
                messageID: 1,
                senderID: .user(42),
                text: "Blocked original"
            )
        )

        XCTAssertEqual(store.quotePreviewText(for: message), BlockedSenderStore.hiddenMessagePlaceholder)
    }
}
