# Telegram Lite iOS

Minimal SwiftUI skeleton for an iOS Telegram client using TDLib as the backend. The first custom feature is a local privacy filter: hide messages whose `sender_id` belongs to a cached blocked-sender set.

This is not a fork of Telegram-iOS and does not alter Telegram server state. The MVP intentionally avoids message deletion, anti-recall behavior, copy/download restriction bypasses, and Premium feature spoofing.

## Current PoC

- SwiftUI app shell with TDLib-driven login.
- MVP folders follow `App/`, `TDLib/`, `Privacy/`, `Models/`, `Views/`, and `Resources/`.
- Simple chat list backed by `getChats` and `getChat`.
- Simple message list backed by `getChatHistory`.
- Text messages only; non-text messages are omitted in this PoC.
- Core app models for chats, messages, and TDLib message sender IDs.
- `getBlockedMessageSenders` pagination through the main block list.
- `BlockedSenderStore` with `shouldHideMessage(_:)`, default-on local setting, and refresh hooks.
- Centralized local filter for message lists, chat previews, search results, notification generation, shared-item lists, and quote previews.
- Local rendering filter only. Hidden messages are removed from visible SwiftUI lists and are not deleted or altered in TDLib storage.

## MVP Structure

```text
TelegramLite/
  App/
  TDLib/
  Privacy/
  Models/
  Views/
  Resources/
```

## Build Shape

The repository uses an XcodeGen `project.yml` so the Xcode project can be generated after dependencies are installed.

```sh
brew install xcodegen
cd outputs/TelegramLite
xcodegen generate
open TelegramLite.xcodeproj
```

Before running:

1. Put your Telegram API values in `TelegramLite/Resources/Secrets.xcconfig`.
2. Build TDLib for iOS and embed either `tdjson.framework`, `TDLib.framework`, or `libtdjson.dylib` in the app target with Embed & Sign.
3. Run on a device or simulator.

The app loads TDLib at runtime and searches the app bundle's Frameworks directory for:

- `tdjson.framework/tdjson`
- `TDLib.framework/TDLib`
- `libtdjson.dylib`

## Acceptance Behavior

- Login is driven by TDLib authorization states.
- Opening a chat calls TDLib for recent history.
- The blocked sender set is refreshed after login, on app activation, and from the refresh buttons.
- Messages from blocked `messageSenderUser` or `messageSenderChat` IDs are absent from the visible list.
- Chat-list previews are blank when the last message is from a blocked sender.
- Local notification content is not generated for blocked senders.
- In-chat search results omit messages from blocked senders.
- Shared media/link/file item filtering is centralized for future shared-list views.
- Reply previews show `Hidden message` when the replied-to sender is blocked and the app has enough local metadata to identify that sender.
- Unblocking the sender elsewhere and refreshing the blocked list makes the already-loaded messages visible again.
- The filter never calls delete/revoke/edit APIs and never writes filtered state back to Telegram.

## Official References

- TDLib overview and build guidance: https://github.com/tdlib/td
- TDLib getting started: https://core.telegram.org/tdlib/getting-started
- Telegram API credentials: https://core.telegram.org/api/obtaining_api_id
- `getBlockedMessageSenders`: https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1get_blocked_message_senders.html
- `searchChatMessages`: https://core.telegram.org/tdlib/docs/classtd_1_1td__api_1_1search_chat_messages.html
