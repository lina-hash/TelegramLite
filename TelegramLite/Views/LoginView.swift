import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var appState: AppState

    let authorizationState: TDLibAuthorizationState

    @State private var phoneNumber = ""
    @State private var code = ""
    @State private var password = ""

    var body: some View {
        NavigationStack {
            Form {
                switch authorizationState {
                case .failed(let message):
                    Section("TDLib") {
                        Text(message)
                            .foregroundStyle(.red)
                    }

                case .unknown, .waitTdlibParameters:
                    Section {
                        HStack {
                            ProgressView()
                            Text("Preparing Telegram")
                        }
                    }

                case .waitCode:
                    Section("Code") {
                        TextField("Login code", text: $code)
                            .textContentType(.oneTimeCode)
                            .keyboardType(.numberPad)

                        Button("Continue") {
                            appState.submitCode(code)
                        }
                        .disabled(code.isEmpty)
                    }

                case .waitPassword(let hint):
                    Section("Password") {
                        SecureField(hint ?? "Two-step password", text: $password)
                            .textContentType(.password)

                        Button("Continue") {
                            appState.submitPassword(password)
                        }
                        .disabled(password.isEmpty)
                    }

                case .waitPhoneNumber, .closed, .loggingOut, .ready:
                    Section("Phone") {
                        TextField("+1 555 0100", text: $phoneNumber)
                            .textContentType(.telephoneNumber)
                            .keyboardType(.phonePad)

                        Button("Continue") {
                            appState.submitPhoneNumber(phoneNumber)
                        }
                        .disabled(phoneNumber.isEmpty)
                    }
                }

                if let error = appState.lastError {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Telegram Lite")
        }
    }
}
