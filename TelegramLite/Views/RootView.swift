import SwiftUI

struct RootView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            switch appState.authorizationState {
            case .ready:
                ChatListView()
            default:
                LoginView(authorizationState: appState.authorizationState)
            }
        }
        .task {
            appState.start()
        }
    }
}
