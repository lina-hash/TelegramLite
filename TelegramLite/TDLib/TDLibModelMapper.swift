import Foundation

enum TDLibModelMapper {
    static func authorizationState(from object: [String: Any]) -> TDLibAuthorizationState? {
        switch TDLibJSONValue.type(in: object) {
        case "authorizationStateWaitTdlibParameters":
            return .waitTdlibParameters
        case "authorizationStateWaitPhoneNumber":
            return .waitPhoneNumber
        case "authorizationStateWaitCode":
            return .waitCode
        case "authorizationStateWaitPassword":
            return .waitPassword(hint: TDLibJSONValue.string(object["password_hint"]))
        case "authorizationStateReady":
            return .ready
        case "authorizationStateLoggingOut":
            return .loggingOut
        case "authorizationStateClosed":
            return .closed
        default:
            return nil
        }
    }

    static func chat(from object: [String: Any]) -> TelegramChat? {
        guard TDLibJSONValue.type(in: object) == "chat",
              let id = TDLibJSONValue.int64(object["id"]),
              let title = TDLibJSONValue.string(object["title"])
        else {
            return nil
        }

        let unreadCount = TDLibJSONValue.int(object["unread_count"]) ?? 0
        let lastMessage = TDLibJSONValue.dictionary(object["last_message"]).flatMap(textMessage)
        let order = chatOrder(from: object)

        return TelegramChat(
            id: id,
            title: title,
            lastMessage: lastMessage,
            unreadCount: unreadCount,
            order: order
        )
    }

    static func textMessage(from object: [String: Any]) -> TelegramMessage? {
        guard TDLibJSONValue.type(in: object) == "message",
              let messageID = TDLibJSONValue.int64(object["id"]),
              let chatID = TDLibJSONValue.int64(object["chat_id"]),
              let content = TDLibJSONValue.dictionary(object["content"]),
              TDLibJSONValue.type(in: content) == "messageText",
              let textObject = TDLibJSONValue.dictionary(content["text"]),
              let text = TDLibJSONValue.string(textObject["text"])
        else {
            return nil
        }

        return TelegramMessage(
            messageID: messageID,
            chatID: chatID,
            senderID: senderID(from: TDLibJSONValue.dictionary(object["sender_id"])),
            date: Date(timeIntervalSince1970: TimeInterval(TDLibJSONValue.int64(object["date"]) ?? 0)),
            isOutgoing: TDLibJSONValue.bool(object["is_outgoing"]),
            content: .text(text),
            replyPreview: replyPreview(from: TDLibJSONValue.dictionary(object["reply_to"]))
        )
    }

    static func senderID(from object: [String: Any]?) -> MessageSenderID? {
        guard let object else { return nil }

        switch TDLibJSONValue.type(in: object) {
        case "messageSenderUser":
            guard let userID = TDLibJSONValue.int64(object["user_id"]) else { return nil }
            return .user(userID)
        case "messageSenderChat":
            guard let chatID = TDLibJSONValue.int64(object["chat_id"]) else { return nil }
            return .chat(chatID)
        default:
            return nil
        }
    }

    static func resolveReplyPreviews(in messages: [TelegramMessage]) -> [TelegramMessage] {
        var byKey: [String: TelegramMessage] = [:]
        for message in messages {
            byKey["\(message.chatID):\(message.messageID)"] = message
        }

        return messages.map { message in
            guard let replyPreview = message.replyPreview,
                  let chatID = replyPreview.chatID ?? Optional(message.chatID),
                  let messageID = replyPreview.messageID,
                  let referenced = byKey["\(chatID):\(messageID)"]
            else {
                return message
            }

            var resolved = message
            resolved.replyPreview = TelegramMessageReplyPreview(
                chatID: referenced.chatID,
                messageID: referenced.messageID,
                senderID: referenced.senderID,
                text: referenced.content.displayText
            )
            return resolved
        }
    }

    private static func replyPreview(from object: [String: Any]?) -> TelegramMessageReplyPreview? {
        guard let object,
              TDLibJSONValue.type(in: object) == "messageReplyToMessage"
        else {
            return nil
        }

        let contentText = TDLibJSONValue.dictionary(object["content"]).flatMap(textFromContent)
        let quoteText = TDLibJSONValue.dictionary(object["quote"])
            .flatMap { TDLibJSONValue.dictionary($0["text"]) }
            .flatMap { TDLibJSONValue.string($0["text"]) }

        return TelegramMessageReplyPreview(
            chatID: TDLibJSONValue.int64(object["chat_id"]),
            messageID: TDLibJSONValue.int64(object["message_id"]),
            senderID: senderID(from: TDLibJSONValue.dictionary(object["sender_id"])),
            text: contentText ?? quoteText
        )
    }

    private static func textFromContent(_ content: [String: Any]) -> String? {
        guard TDLibJSONValue.type(in: content) == "messageText",
              let textObject = TDLibJSONValue.dictionary(content["text"])
        else {
            return nil
        }
        return TDLibJSONValue.string(textObject["text"])
    }

    private static func chatOrder(from object: [String: Any]) -> Int64 {
        guard let positions = object["positions"] as? [[String: Any]] else { return 0 }
        for position in positions {
            guard let list = TDLibJSONValue.dictionary(position["list"]),
                  TDLibJSONValue.type(in: list) == "chatListMain",
                  let order = TDLibJSONValue.int64(position["order"])
            else {
                continue
            }
            return order
        }
        return 0
    }
}
