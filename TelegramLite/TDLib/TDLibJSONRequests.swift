import Foundation

enum TDLibJSONRequests {
    static func getAuthorizationState() -> [String: Any] {
        [
            "@type": "getAuthorizationState"
        ]
    }

    static func setTdlibParameters(_ configuration: TDLibConfiguration) -> [String: Any] {
        [
            "@type": "setTdlibParameters",
            "use_test_dc": configuration.useTestDataCenter,
            "database_directory": configuration.databaseDirectory,
            "files_directory": configuration.filesDirectory,
            "database_encryption_key": configuration.databaseEncryptionKey,
            "use_file_database": configuration.useFileDatabase,
            "use_chat_info_database": configuration.useChatInfoDatabase,
            "use_message_database": configuration.useMessageDatabase,
            "use_secret_chats": configuration.useSecretChats,
            "api_id": configuration.apiID,
            "api_hash": configuration.apiHash,
            "system_language_code": configuration.systemLanguageCode,
            "device_model": configuration.deviceModel,
            "system_version": configuration.systemVersion,
            "application_version": configuration.applicationVersion
        ]
    }

    static func setAuthenticationPhoneNumber(_ phoneNumber: String) -> [String: Any] {
        [
            "@type": "setAuthenticationPhoneNumber",
            "phone_number": phoneNumber
        ]
    }

    static func checkAuthenticationCode(_ code: String) -> [String: Any] {
        [
            "@type": "checkAuthenticationCode",
            "code": code
        ]
    }

    static func checkAuthenticationPassword(_ password: String) -> [String: Any] {
        [
            "@type": "checkAuthenticationPassword",
            "password": password
        ]
    }

    static func getChats(limit: Int) -> [String: Any] {
        [
            "@type": "getChats",
            "chat_list": ["@type": "chatListMain"],
            "limit": limit
        ]
    }

    static func getChat(chatID: Int64) -> [String: Any] {
        [
            "@type": "getChat",
            "chat_id": chatID
        ]
    }

    static func getChatHistory(chatID: Int64, fromMessageID: Int64 = 0, limit: Int = 50) -> [String: Any] {
        [
            "@type": "getChatHistory",
            "chat_id": chatID,
            "from_message_id": fromMessageID,
            "offset": 0,
            "limit": min(max(limit, 1), 100),
            "only_local": false
        ]
    }

    static func searchChatMessages(chatID: Int64, query: String, limit: Int = 50) -> [String: Any] {
        [
            "@type": "searchChatMessages",
            "chat_id": chatID,
            "topic_id": NSNull(),
            "query": query,
            "sender_id": NSNull(),
            "from_message_id": 0,
            "offset": 0,
            "limit": min(max(limit, 1), 100),
            "filter": NSNull()
        ]
    }

    static func getBlockedMessageSenders(offset: Int, limit: Int = 100) -> [String: Any] {
        [
            "@type": "getBlockedMessageSenders",
            "block_list": ["@type": "blockListMain"],
            "offset": max(offset, 0),
            "limit": min(max(limit, 1), 100)
        ]
    }
}
