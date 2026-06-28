import Foundation

struct SharedMessageItem: Identifiable, Hashable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case media
        case link
        case file
    }

    var id: String { "\(kind.rawValue):\(message.id)" }

    let kind: Kind
    let message: TelegramMessage
    let title: String
}
