import Foundation

enum SenderId: Hashable, Codable, Sendable {
    case user(Int64)
    case chat(Int64)

    var tdlibType: String {
        switch self {
        case .user:
            return "messageSenderUser"
        case .chat:
            return "messageSenderChat"
        }
    }

    var numericID: Int64 {
        switch self {
        case .user(let id), .chat(let id):
            return id
        }
    }
}

typealias MessageSenderID = SenderId
