import Foundation
import UserNotifications

@MainActor
final class LocalNotificationCoordinator {
    private let center: UNUserNotificationCenter
    private let blockedSenderStore: BlockedSenderStore

    init(
        center: UNUserNotificationCenter = .current(),
        blockedSenderStore: BlockedSenderStore
    ) {
        self.center = center
        self.blockedSenderStore = blockedSenderStore
    }

    func notificationContent(for message: TelegramMessage, chatTitle: String) -> UNMutableNotificationContent? {
        guard !blockedSenderStore.shouldSuppressNotification(for: message) else {
            return nil
        }

        let content = UNMutableNotificationContent()
        content.title = chatTitle
        content.body = message.content.displayText
        content.sound = .default
        return content
    }

    func scheduleLocalNotification(for message: TelegramMessage, chatTitle: String) async throws {
        guard let content = notificationContent(for: message, chatTitle: chatTitle) else {
            return
        }

        let request = UNNotificationRequest(
            identifier: "message-\(message.chatID)-\(message.messageID)",
            content: content,
            trigger: nil
        )
        try await center.add(request)
    }
}
