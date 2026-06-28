import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var blockedSenderStore: BlockedSenderStore

    var body: some View {
        Form {
            Section("Privacy") {
                Toggle(
                    "Hide messages from blocked users",
                    isOn: $blockedSenderStore.hidesMessagesFromBlockedUsers
                )

                Button("Refresh blocked sender list") {
                    Task {
                        await appState.refreshBlockedSendersNow()
                    }
                }
            }
        }
        .navigationTitle("Settings")
    }
}
