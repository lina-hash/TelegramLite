import SwiftUI

struct MessageBubbleView: View {
    let message: TelegramMessage
    let quotePreviewText: String?

    var body: some View {
        HStack {
            if message.isOutgoing {
                Spacer(minLength: 40)
            }

            VStack(alignment: .leading, spacing: 6) {
                if let quotePreviewText {
                    Text(quotePreviewText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .padding(.leading, 8)
                        .overlay(alignment: .leading) {
                            Rectangle()
                                .fill(Color.secondary.opacity(0.35))
                                .frame(width: 3)
                        }
                }

                Text(message.content.displayText)
                    .foregroundStyle(message.isOutgoing ? .white : .primary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(message.isOutgoing ? .blue : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))

            if !message.isOutgoing {
                Spacer(minLength: 40)
            }
        }
    }
}

typealias MessageRowView = MessageBubbleView
