import SwiftUI

struct ChatView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var blockedSenderStore: BlockedSenderStore

    let chat: TelegramChat

    @State private var messages: [TelegramMessage] = []

    private var visibleMessages: [TelegramMessage] {
        blockedSenderStore.visibleMessages(messages)
    }

    var body: some View {
        List(visibleMessages) { message in
            MessageBubbleView(
                message: message,
                quotePreviewText: blockedSenderStore.quotePreviewText(for: message)
            )
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .navigationTitle(chat.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button {
                Task {
                    await appState.refreshBlockedSendersNow()
                }
            } label: {
                Image(systemName: "arrow.clockwise")
            }

            NavigationLink {
                MessageSearchView(chat: chat)
            } label: {
                Image(systemName: "magnifyingglass")
            }
        }
        .task {
            await appState.refreshBlockedSendersNow()
            messages = await appState.loadRecentMessages(chatID: chat.id)
        }
    }
}

typealias MessageListView = ChatView
