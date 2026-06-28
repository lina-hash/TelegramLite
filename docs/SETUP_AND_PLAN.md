# Telegram Lite iOS PoC

## 1. Project Structure

```text
TelegramLite/
  project.yml
  TelegramLite/
    App/
      TelegramLiteApp.swift
      AppState.swift
    TDLib/
      TDLibClient.swift
      TDLibAuthService.swift
      TDLibChatService.swift
      TDLibMessageService.swift
      LiveTDLibClient.swift
      PreviewTDLibClient.swift
      TDLibAuthorizationState.swift
      TDLibConfiguration.swift
      TDLibJSONRequests.swift
      TDLibJSONValue.swift
      TDLibModelMapper.swift
      TDLibNativeRuntime.swift
      UnavailableTDLibClient.swift
    Privacy/
      BlockedSenderStore.swift
      MessageVisibilityFilter.swift
      LocalNotificationCoordinator.swift
    Models/
      ChatModel.swift
      MessageModel.swift
      SenderId.swift
      SharedMessageItem.swift
    Views/
      RootView.swift
      LoginView.swift
      ChatListView.swift
      ChatView.swift
      MessageBubbleView.swift
      MessageSearchView.swift
      SettingsView.swift
    Resources/
      Info.plist
  TelegramLiteTests/
    BlockedSenderStoreTests.swift
  Vendor/
    TDLib/
      README.md
  scripts/
    build-tdlib-ios.sh
  docs/
    SETUP_AND_PLAN.md
```

The app layer depends on thin TDLib services, not directly on TDLib JSON calls. `LiveTDLibClient` talks to the TDLib JSON C API through runtime-loaded symbols, so the Swift app can compile before the TDLib binary is placed in the bundle.

`ChatModel`, `MessageModel`, and `SenderId` keep compatibility aliases for the earlier PoC names: `TelegramChat`, `TelegramMessage`, and `MessageSenderID`.

## 2. Required Dependencies And Build Steps

Required local tools:

- Xcode 16 or newer recommended for SwiftUI on iOS 17+.
- XcodeGen to generate the starter `.xcodeproj` from `project.yml`.
- CMake, gperf, OpenSSL for TDLib builds.
- A Telegram `api_id` and `api_hash` from `my.telegram.org`.

TDLib runtime integration:

1. Build TDLib for `iphoneos-arm64` and the needed simulator architectures.
2. Package the JSON library as a signed framework or dynamic library.
3. Embed the library in the app target with Embed & Sign.
4. Keep API credentials in `TelegramLite/Resources/Secrets.xcconfig`, which is ignored by git.

`TDLibNativeRuntime` searches for `tdjson.framework/tdjson`, `TDLib.framework/TDLib`, or `libtdjson.dylib` in the app bundle at launch.

## 3. TDLib Authentication Flow Outline

TDLib authorization is update-driven. The app listens for `updateAuthorizationState` and reacts to the current state:

1. `authorizationStateWaitTdlibParameters`
   - Send `setTdlibParameters`.
   - Include `api_id`, `api_hash`, writable database and file directories, language code, device model, OS version, app version, and database options.
2. `authorizationStateWaitPhoneNumber`
   - Show phone number form.
   - Send `setAuthenticationPhoneNumber`.
3. `authorizationStateWaitCode`
   - Show login code form.
   - Send `checkAuthenticationCode`.
4. `authorizationStateWaitPassword`
   - Show two-step verification password form.
   - Send `checkAuthenticationPassword`.
5. `authorizationStateReady`
   - Load chats.
   - Refresh blocked senders immediately.
   - Start normal update handling.

The app keeps a receive loop open for TDLib responses and updates. Request responses are matched with `@extra` values. This PoC caches basic chat objects from `updateNewChat` and direct `getChat` calls.

## 4. Data Models

### `MessageSenderID`

Represents TDLib sender identity:

- `.user(Int64)` maps to `messageSenderUser.user_id`
- `.chat(Int64)` maps to `messageSenderChat.chat_id`

This distinction matters because a blocked sender can be a user or a chat.

### `TelegramChat`

MVP fields:

- `id: Int64`
- `title: String`
- `lastMessage: TelegramMessage?`
- `lastMessagePreview: String?`
- `unreadCount: Int`
- `order: Int64`

The chat list must call `BlockedSenderStore.chatListPreview(for:)`; it must not read `lastMessagePreview` directly when rendering.

### `TelegramMessage`

MVP fields:

- `messageID: Int64`
- `chatID: Int64`
- `senderID: MessageSenderID?`
- `date: Date`
- `isOutgoing: Bool`
- `content: TelegramMessageContent`
- `replyPreview: TelegramMessageReplyPreview?`

Only `.text(String)` rendering is active for the PoC. Unsupported message types are omitted rather than rendered as placeholders.

Reply previews are best-effort. If TDLib supplies only a replied message ID, the PoC resolves quote metadata against messages already loaded in the same batch.

### `BlockedSenderStore`

Central filtering store:

```swift
@MainActor
final class BlockedSenderStore: ObservableObject {
    @Published private(set) var blockedSenderIDs: Set<MessageSenderID>
    @Published var hidesMessagesFromBlockedUsers: Bool

    func refresh(using provider: any BlockedSenderProviding) async throws
    func replaceAll(_ senderIDs: Set<MessageSenderID>)
    func isBlocked(_ senderID: MessageSenderID?) -> Bool
    func shouldHideMessage(_ message: TelegramMessage) -> Bool
    func visibleMessages(_ messages: [TelegramMessage]) -> [TelegramMessage]
    func chatListPreview(for chat: TelegramChat) -> String?
    func shouldSuppressNotification(for message: TelegramMessage) -> Bool
    func visibleSearchResults(_ messages: [TelegramMessage]) -> [TelegramMessage]
    func visibleSharedItems(_ items: [SharedMessageItem]) -> [SharedMessageItem]
    func quotePreviewText(for message: TelegramMessage) -> String?
}
```

`hidesMessagesFromBlockedUsers` defaults to `true` and is stored in `UserDefaults`. The filter only affects local rendering.

All UI and notification surfaces should use these helpers instead of duplicating sender-block checks.

TDLib blocked-sender fetch:

```json
{
  "@type": "getBlockedMessageSenders",
  "block_list": { "@type": "blockListMain" },
  "offset": 0,
  "limit": 100
}
```

Pagination should continue with offsets until TDLib returns fewer than 100 senders or the reported total is exhausted.

## 5. Minimal Implementation Plan Split Into Small Commits

Completed in this PoC:

1. SwiftUI app shell, models, `BlockedSenderStore`, and settings toggle.
2. Runtime TDLib JSON loader and receive loop.
3. Request matching through `@extra`.
4. Phone, code, and 2FA password login wiring.
5. Simple chat list through `getChats` and `getChat`.
6. Simple text-only recent history through `getChatHistory`.
7. Paginated blocked sender refresh through `getBlockedMessageSenders`.
8. Message rendering filter through `BlockedSenderStore.shouldHideMessage(_:)`.
9. Chat-preview, search-result, notification, shared-item, and quote-preview filtering through `BlockedSenderStore`.

Deferred:

1. Media messages.
2. Full global search.
3. Push notification integration.
4. Stickers and voice messages.
5. Forwarding and editing.
6. App Store packaging.
7. Advanced UI.
