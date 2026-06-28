import SwiftUI

struct MessageSearchView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var blockedSenderStore: BlockedSenderStore

    let chat: TelegramChat

    @State private var query = ""
    @State private var results: [TelegramMessage] = []

    private var visibleResults: [TelegramMessage] {
        blockedSenderStore.visibleSearchResults(results)
    }

    var body: some View {
        List(visibleResults) { message in
            MessageBubbleView(
                message: message,
                quotePreviewText: blockedSenderStore.quotePreviewText(for: message)
            )
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Search messages")
        .onSubmit(of: .search) {
            Task {
                await runSearch()
            }
        }
        .toolbar {
            Button {
                Task {
                    await appState.refreshBlockedSendersNow()
                    await runSearch()
                }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
        }
    }

    private func runSearch() async {
        await appState.refreshBlockedSendersNow()
        results = await appState.searchMessages(chatID: chat.id, query: query)
    }
}
