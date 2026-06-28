import Foundation

struct TDLibAuthService {
    private let client: any TDLibClient

    init(client: any TDLibClient) {
        self.client = client
    }

    func start() {
        client.start()
    }

    func authorizationStates() -> AsyncStream<TDLibAuthorizationState> {
        client.authorizationStates()
    }

    func submitPhoneNumber(_ phoneNumber: String) async throws {
        try await client.sendPhoneNumber(phoneNumber)
    }

    func submitCode(_ code: String) async throws {
        try await client.sendAuthenticationCode(code)
    }

    func submitPassword(_ password: String) async throws {
        try await client.sendAuthenticationPassword(password)
    }
}
