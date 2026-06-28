import Foundation

enum TDLibAuthorizationState: Equatable, Sendable {
    case unknown
    case failed(String)
    case waitTdlibParameters
    case waitPhoneNumber
    case waitCode
    case waitPassword(hint: String?)
    case ready
    case loggingOut
    case closed
}
