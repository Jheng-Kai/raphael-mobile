# Architecture

| ID | Decision |
| --- | --- |
| A-01 | The phone is a window onto the owner's computer. Members, models, tools, files and approvals stay there. The phone keeps the pairing key, a cache of what it has shown and messages not sent yet. |
| A-02 | Phone and computer speak over iroh, sealed end to end, direct when the networks allow it and through a relay when they do not. There is no server that reads or stores messages. |
| A-03 | The link crate `rust/link` with its contract examples is the whole protocol. It is a copy of the desktop's at the commit recorded in `tool/desktop.json`, so both sides are tested against the same examples. |
| A-04 | `rust/src/api.rs` is the only bridge to the link, and `lib/data/services/phone_link.dart` is its only caller in Dart. |
| A-05 | State flows one way: services, then repositories, then a model per screen, then widgets. `PhoneRepository` holds the cached state and refreshes it when the computer reports a change. |
| A-06 | A message is written to the outbox before it is sent and leaves it when the computer returns its turn, always under the same request identifier. |
| A-07 | Slimes, colours, provider marks, reactions, icons and shared words are exported from the desktop. The phone adds only the words the desktop does not have. |

## Layout

| Folder | Holds |
| --- | --- |
| `lib/app` | Theme, shared labels and the app itself |
| `lib/data/models` | The shapes of the contract |
| `lib/data/services` | The link, the cache, the microphone and pictures |
| `lib/data/repositories` | Cached state and what changes it |
| `lib/ui` | One folder per area, a model beside each screen, shared pieces in `core` |
| `lib/l10n` | The words in fifteen languages |
| `rust` | The bridge, the link and the synthetic computer of the integration test |
| `tool` | The sync with the desktop, the rule tests and `verify.mjs` |
