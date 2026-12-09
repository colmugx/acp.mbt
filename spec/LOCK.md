# ACP protocol input lock

This lock names the only upstream input accepted by the v1 method manifest and
by the v2 stable-baseline experimental manifest. The upstream revision is
immutable; `main`, a release branch, an SDK version, or a schema package
version is not an input.

Pinned repository commit:

`3d12a9dcf004e2669d89d3420c9ff0f863c37561`

The v1 and v2 stable schemas, stable method metadata, and unstable method
metadata were retrieved from `agentclientprotocol/agent-client-protocol` at
this exact commit and hash-verified locally on 2026-12-09. The unstable metas
are vendored as membership-gate input for the deliberate `session/fork` subset;
the unstable schemas are hash-verified, non-vendored references.

| artifact | role | fixed raw URL | Git blob ID | local SHA-256 |
| --- | --- | --- | --- | --- |
| `schema/v1/schema.json` | v1 stable schema | <https://raw.githubusercontent.com/agentclientprotocol/agent-client-protocol/3d12a9dcf004e2669d89d3420c9ff0f863c37561/schema/v1/schema.json> | `05a4670d7b6bf1368b8621d9582d457ad558c770` | `9884967c09cb05f9711b350cfade59fd6517536e6348912c8b0e14ae3e8e446e` |
| `schema/v1/meta.json` | v1 stable method metadata | <https://raw.githubusercontent.com/agentclientprotocol/agent-client-protocol/3d12a9dcf004e2669d89d3420c9ff0f863c37561/schema/v1/meta.json> | `8d72a0b5a6d4edbd8e14e5b0fe5a8aff8b2c9f63` | `06dd5363b23e01659e0a9e4b40a72e08eb79d4289c383c8fac39db550a05bdba` |
| `schema/v1/meta.unstable.json` | v1 unstable-overlay method metadata; vendored input for the `session/fork` subset membership gate | <https://raw.githubusercontent.com/agentclientprotocol/agent-client-protocol/3d12a9dcf004e2669d89d3420c9ff0f863c37561/schema/v1/meta.unstable.json> | `7255a92d26cc11d5027ee76b83fe138163c65ef6` | `21740b30eee42e5d02f385f2ecbc38fe9c11219c12e5551248ab75a6af6b5b51` |
| `schema/v2/schema.json` | v2 stable-baseline Draft schema | <https://raw.githubusercontent.com/agentclientprotocol/agent-client-protocol/3d12a9dcf004e2669d89d3420c9ff0f863c37561/schema/v2/schema.json> | `255fbae633234e2b685675b54edc90b11c9617a1` | `6c644be6ba659c09916dfc18700348d64472ad0534da1c83c8ed104eeb178963` |
| `schema/v2/meta.json` | v2 stable-baseline Draft method metadata | <https://raw.githubusercontent.com/agentclientprotocol/agent-client-protocol/3d12a9dcf004e2669d89d3420c9ff0f863c37561/schema/v2/meta.json> | `8ce6b3ef9d57de553caf78ad4fafb33d65519c73` | `575caa94e4b3c9a40167e3d087939aed532749ad67b245a11df576a9573a7782` |
| `schema/v2/meta.unstable.json` | v2 unstable-overlay method metadata; vendored input for the `session/fork` subset membership gate | <https://raw.githubusercontent.com/agentclientprotocol/agent-client-protocol/3d12a9dcf004e2669d89d3420c9ff0f863c37561/schema/v2/meta.unstable.json> | `7398bf0411f6ae04deadf106991387992a8aeb4b` | `839164c31da95d239bcf9fd444655ce1beb6e78f9fd9424d223f0539d964a3ed` |
| `schema/v1/schema.unstable.json` | v1 unstable-overlay schema; hash-verified, non-vendored reference for the `session/fork` unstable subset | <https://raw.githubusercontent.com/agentclientprotocol/agent-client-protocol/3d12a9dcf004e2669d89d3420c9ff0f863c37561/schema/v1/schema.unstable.json> | `261cfd9b86b40863066ce466b45c561318a55606` | `be7ea30c0209616d413070cf12bde27d9ad387e35071068a1dc0b27750acf521` |
| `schema/v2/schema.unstable.json` | v2 unstable-overlay schema; hash-verified, non-vendored reference for the `session/fork` unstable subset | <https://raw.githubusercontent.com/agentclientprotocol/agent-client-protocol/3d12a9dcf004e2669d89d3420c9ff0f863c37561/schema/v2/schema.unstable.json> | `1ae35aa0d1af90ea3196bdae52f50b1eccd09adb` | `6ec8c237febc205696a5f0d843ac3db67753891121ac06a02028af9f6de52396` |

Their Git blob IDs came from `git hash-object`; their SHA-256 values came from
`shasum -a 256`.

## Method-count note

- **ACP v1 stable manifest (`colmugx/acp/method`)**: 28 entries — 14
  Client→Agent requests, 1 Client→Agent notification, 9 Agent→Client requests,
  3 Agent→Client notifications, and 1 bidirectional notification
  (`$/cancel_request`). Verified by `method/manifest_test.mbt`.
- **ACP v2 stable manifest (`colmugx/acp/experimental`)**: 21 entries — 14
  Client→Agent requests, 1 Client→Agent notification, 2 Agent→Client requests,
  3 Agent→Client notifications, and 1 bidirectional notification
  (`$/cancel_request`). Verified by `experimental/manifest_test.mbt`.
