import Foundation
import UIKit

enum TDLibConfigurationError: LocalizedError {
    case missingAPIID
    case missingAPIHash
    case cannotCreateStorageDirectory(URL)

    var errorDescription: String? {
        switch self {
        case .missingAPIID:
            return "Set TELEGRAM_API_ID in the app build settings before running the TDLib PoC."
        case .missingAPIHash:
            return "Set TELEGRAM_API_HASH in the app build settings before running the TDLib PoC."
        case .cannotCreateStorageDirectory(let url):
            return "Could not create TDLib storage directory at \(url.path)."
        }
    }
}

extension TDLibConfiguration {
    static func appDefault(bundle: Bundle = .main) throws -> TDLibConfiguration {
        let apiIDValue = bundle.object(forInfoDictionaryKey: "TelegramAPIID")
        let apiHashValue = bundle.object(forInfoDictionaryKey: "TelegramAPIHash")

        guard let apiID = parseAPIID(apiIDValue), apiID > 0 else {
            throw TDLibConfigurationError.missingAPIID
        }

        guard let apiHash = apiHashValue as? String,
              !apiHash.isEmpty,
              !apiHash.contains("TELEGRAM_API_HASH")
        else {
            throw TDLibConfigurationError.missingAPIHash
        }

        let fileManager = FileManager.default
        let appSupport = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let tdlibRoot = appSupport.appendingPathComponent("TDLib", isDirectory: true)
        let databaseDirectory = tdlibRoot.appendingPathComponent("database", isDirectory: true)
        let filesDirectory = tdlibRoot.appendingPathComponent("files", isDirectory: true)

        do {
            try fileManager.createDirectory(at: databaseDirectory, withIntermediateDirectories: true)
            try fileManager.createDirectory(at: filesDirectory, withIntermediateDirectories: true)
        } catch {
            throw TDLibConfigurationError.cannotCreateStorageDirectory(tdlibRoot)
        }

        return TDLibConfiguration(
            apiID: apiID,
            apiHash: apiHash,
            databaseDirectory: databaseDirectory.path,
            filesDirectory: filesDirectory.path,
            databaseEncryptionKey: TDLibDatabaseKeyStore.currentKey(),
            systemLanguageCode: Locale.current.identifier,
            deviceModel: UIDevice.current.model,
            systemVersion: UIDevice.current.systemVersion,
            applicationVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1"
        )
    }

    private static func parseAPIID(_ value: Any?) -> Int32? {
        if let number = value as? NSNumber {
            return number.int32Value
        }

        guard let string = value as? String,
              !string.contains("TELEGRAM_API_ID"),
              let int = Int32(string.trimmingCharacters(in: .whitespacesAndNewlines))
        else {
            return nil
        }

        return int
    }
}
