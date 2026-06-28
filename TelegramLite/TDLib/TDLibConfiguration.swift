import Foundation

struct TDLibConfiguration: Sendable {
    let apiID: Int32
    let apiHash: String
    let databaseDirectory: String
    let filesDirectory: String
    let databaseEncryptionKey: String
    let systemLanguageCode: String
    let deviceModel: String
    let systemVersion: String
    let applicationVersion: String

    var useTestDataCenter: Bool = false
    var useFileDatabase: Bool = true
    var useChatInfoDatabase: Bool = true
    var useMessageDatabase: Bool = true
    var useSecretChats: Bool = false
}
