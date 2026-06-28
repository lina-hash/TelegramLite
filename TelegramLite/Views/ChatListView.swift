import SwiftUI

struct ChatListView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var blockedSenderStore: BlockedSenderStore
    @State private var chats: [TelegramChat] = []

    var body: some View {
        NavigationStack {
            List(chats) { chat in
                NavigationLink(value: chat) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(chat.title)
                                .font(.headline)

                            Spacer()

                            if chat.unreadCount > 0 {
                                Text("\(chat.unreadCount)")
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(.blue.opacity(0.12), in: Capsule())
                            }
                        }

                        if let preview = blockedSenderStore.chatListPreview(for: chat) {
                            Text(preview)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Chats")
            .toolbar {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
            }
            .navigationDestination(for: TelegramChat.self) { chat in
                ChatView(chat: chat)
            }
            .task {
                chats = await appState.loadChats()
            }
            .refreshable {
                chats = await appState.loadChats()
            }
        }
    }
}
