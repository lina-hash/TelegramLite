# TDLib Vendor

Place the TDLib iOS artifact here while developing locally.

Accepted runtime artifact shapes:

```text
Vendor/TDLib/
  TDLib.xcframework      # acceptable if it embeds tdjson.framework or TDLib.framework
  libtdjson.dylib        # acceptable if embedded and signed in the app bundle
```

The Swift PoC does not import TDLib headers at compile time. It loads these JSON symbols at runtime:

- `td_json_client_create`
- `td_json_client_send`
- `td_json_client_receive`
- `td_json_client_execute`
- `td_json_client_destroy`
