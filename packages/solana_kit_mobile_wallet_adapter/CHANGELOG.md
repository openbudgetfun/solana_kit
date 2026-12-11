# Changelog

All notable changes to this project will be documented in this file.

This changelog is managed by [monochange](https://github.com/monochange/monochange).

## solana_kit_mobile_wallet_adapter [0.9.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.9.0) (2026-12-11)

### Fixes

- **Refresh generated upstream version tables for v0.11.2.** Refreshes the generated per-package upstream version tables and `package-upstream-support.json` after the v0.11.2 release (releasedTo 2026-11-29). Documentation-only: README support tables record the released versions; no code changes. _Owner:_ Ifiok Jr. · _Introduced in:_ [6286056](https://github.com/openbudgetfun/solana_kit/commit/62860564978d8efa37679a229c9edb1a90368b2a)

## solana_kit_mobile_wallet_adapter [0.8.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.8.0) (2026-11-29)

### Fixes

- **Track `mobile-wallet-adapter` `protocol-kit@3.0.2`.** The reference pin advances to `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.2` (the same commit carries `wallet-standard-mobile@0.7.1` and `mobile-wallet-adapter-protocol@3.0.2`). The Dart-visible part of the release is the clientlib fix from upstream #1788: `LocalAssociationScenario.start()` on a scenario that was already closed now throws `mwaSessionClosed` ("Scenario closed before it was started") instead of launching a fresh association, and the WebSocket connect-retry loop stops as soon as the scenario is closed instead of retrying until the connection deadline — so cancelling an association never waits out the retry schedule. The remaining upstream changes are React Native fork and bundler-resolution fixes, Wallet Standard adapter fixes outside the pinned packages, and dependency bumps; each is mapped in `docs/agents/upstream-audit-solana_kit_mobile_wallet_adapter-v3.0.2.md`. _Owner:_ Ifiok Jr. · _Introduced in:_ [4d62ebd](https://github.com/openbudgetfun/solana_kit/commit/4d62ebd2149e0d122c599705f74bee875e0ad5ea)
- **Refresh generated upstream version tables for v0.11.1.** Regenerate the upstream support config and the version tables embedded in the program-client READMEs now that the `v0.11.1` tag set exists. This is docs-only drift produced by `docs:update`; no package code changes. _Owner:_ Ifiok Jr. · _Introduced in:_ [ecc07a5](https://github.com/openbudgetfun/solana_kit/commit/ecc07a5357bf030ceb5a92d7e5a9f8e834f16807)

## solana_kit_mobile_wallet_adapter [0.7.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.7.1) (2026-11-01)

### Fixes

- **Bound untrusted inbound transport payloads.** Add configurable inbound limits of 16 MiB, 64 JSON container levels, and one million JSON tokens. HTTP responses stop streaming on overflow, including when Content-Length is absent or understated, and custom decoders receive only bounded JSON. WebSocket channels close with application code 4009 on message or paused-listener queue overflow; queues default to 128 messages and 16 MiB per listener. Local and remote wallet sessions bound binary and base64 frames before copying or decrypting, validate decrypted JSON before parsing, and release session keys when a rejected frame closes the session. _Owner:_ Ifiok Jr. · _Introduced in:_ [f240282](https://github.com/openbudgetfun/solana_kit/commit/f240282055735bd5694832f94d7d8f6a905d5960)
- **Track `@solana-mobile/mobile-wallet-adapter-protocol-kit` `3.0.1`.** The reference pin shared by the Mobile Wallet Adapter packages advances to `protocol-kit@3.0.1`. The upstream release is a JavaScript module-organization refactor — `startRemoteScenario` moves into its own module so React Native builds can exclude it — plus example-app and dev dependency bumps. The function body is unchanged from 3.0.0 and the Dart port has no module-graph or React Native fork concept, so no Dart code changes; the released patch carries the pin advance and the re-rendered support tables. See `docs/agents/upstream-audit-solana_kit_mobile_wallet_adapter-v3.0.1.md`. _Owner:_ Ifiok Jr. · _Introduced in:_ [07caf83](https://github.com/openbudgetfun/solana_kit/commit/07caf83dfae39efc8438d4acf1a459fb7d680fdb)
- **Refresh generated upstream version tables and align validation tests.** Regenerate the upstream version tables embedded in the generated program-client READMEs after the 2026-10-12 release (docs-only, produced by `docs:update`), and update two validation tests to the address-scoped error code now thrown for non-base58 strings: `assertIsBlockhash` and the RPC transaction decoder's loaded-address checks expect `addressesInvalidBase58EncodedAddress` instead of the codec-internal error that used to leak through. _Owner:_ Ifiok Jr. · _Introduced in:_ [eedf4a4](https://github.com/openbudgetfun/solana_kit/commit/eedf4a41807028ea4e43b01badd3b330013c7016)
- **Verify direct mobile wallet signing results.** Verify direct `KitMobileWallet` signing responses before returning them. Reject incorrect output counts, changed transaction or message bytes, forged signatures, altered existing cosignatures, and sign-in proofs that do not match the authorized account and requested SIWS fields. Validate reported transaction IDs against the submitted message and fee payer. Signing now requires authorization or reauthorization through the same wrapper, and pending responses are rejected if authorization changes. _Owner:_ Ifiok Jr. · _Introduced in:_ [e1a8dad](https://github.com/openbudgetfun/solana_kit/commit/e1a8dad6a309ebe488e35cdc8733f3d874558e7a)

## solana_kit_mobile_wallet_adapter [0.3.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.3.2) (2026-05-30)

### 🚀 Feature

#### Detached from main group

These packages are now released independently rather than as part of the main solana_kit group. The Mobile Wallet Adapter packages target Flutter mobile platforms and are not tightly coupled to the core solana_kit release cycle, so an independent release track is more appropriate.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`fccec7f`](https://github.com/openbudgetfun/solana_kit/commit/fccec7f2c1aba7d58766e43cd9a5201ff2b9621a) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

### 🐛 Fixed

#### Add per-package coverage badges

Add codecov flags and per-package coverage badges to all package READMEs.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`bed1b1f`](https://github.com/openbudgetfun/solana_kit/commit/bed1b1f1241fa99e2f6c71e7ad5024c1fa42e910) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

#### Add Android-first Flutter MWA example

Expand the Mobile Wallet Adapter Flutter example into an…

Expand the Mobile Wallet Adapter Flutter example into an Android-first app with explicit platform support gating, wallet session state boundaries, sign-and-send transaction handoff, and clear iOS fallback UX guidance.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`2320606`](https://github.com/openbudgetfun/solana_kit/commit/2320606360e071f308616a15513aeb71f58c82e5) · _Last updated in:_ [`0ee3d60`](https://github.com/openbudgetfun/solana_kit/commit/0ee3d604028aa8a0fcbcf7e7da9840db39755ccf)

#### Update MWA example override metadata

Update the mobile wallet adapter example override…

Update the mobile wallet adapter example override metadata so the example remains aligned with the workspace package graph after the 6.9 compatibility additions.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`9ee2e44`](https://github.com/openbudgetfun/solana_kit/commit/9ee2e442b5831d9abe1a7b1494955c1728063b6b) · _Last updated in:_ [`0ee3d60`](https://github.com/openbudgetfun/solana_kit/commit/0ee3d604028aa8a0fcbcf7e7da9840db39755ccf)

## solana_kit_mobile_wallet_adapter [0.4.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.4.0) (2026-06-01)

### 💥 Breaking Change

#### Raise minimum Dart SDK to 3.12

Raise the minimum supported Dart SDK constraint to `^3.12.0` across public Dart packages.

This is a breaking change because consumers must use Dart 3.12 or newer. Flutter consumers must use a Flutter SDK that bundles Dart 3.12 or newer.

```yaml
environment:
  sdk: ^3.12.0
```

_Owner:_ Ifiok Jr. · _Introduced in:_ [`32d5d36`](https://github.com/openbudgetfun/solana_kit/commit/32d5d367abb7615fea5ee341f03d17c2bc0d66dd)

### 🔖 None

#### Update Android compile check command

Update the README maintenance command for the Android compile check to use the Dart project script.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`17fb23f`](https://github.com/openbudgetfun/solana_kit/commit/17fb23fce427bce1dd22b34fea8482ef2278c161)

## solana_kit_mobile_wallet_adapter [0.4.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.4.1) (2026-06-03)

### Changed

- No package-specific changes were recorded; `solana_kit_mobile_wallet_adapter` was updated to 0.4.1.

## solana_kit_mobile_wallet_adapter [0.4.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.4.2) (2026-08-12)

### 📖 Documentation

#### Point package README website badges at package docs

Updated package README website badges to link directly to each package's docs catalog entry and added missing package entries to the documentation website catalog/index.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #192](https://github.com/openbudgetfun/solana_kit/pull/192)

## solana_kit_mobile_wallet_adapter [0.4.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.4.3) (2026-08-18)

### 📖 Documentation

#### Reformat package docs

Docs have been reformatted to remove line wrapping.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #212](https://github.com/openbudgetfun/solana_kit/pull/212)

## solana_kit_mobile_wallet_adapter [0.4.4](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.4.4) (2026-08-19)

### Changed

- No package-specific changes were recorded; `solana_kit_mobile_wallet_adapter` was updated to 0.4.4.

## solana_kit_mobile_wallet_adapter [0.5.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.5.0) (2026-08-30)

### 📖 Documentation

#### Unslop package docs and code comments

Rewrote every package README from a reader's perspective with verified, compilable examples, removed AI-tell phrasing from docs and code comments, and added a test that analyzes every Dart block in Markdown so examples cannot drift from the API.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #223](https://github.com/openbudgetfun/solana_kit/pull/223)

## solana_kit_mobile_wallet_adapter [0.5.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.5.1) (2026-08-30)

### Changed

- No package-specific changes were recorded; `solana_kit_mobile_wallet_adapter` was updated to 0.5.1.

## solana_kit_mobile_wallet_adapter [0.5.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.5.2) (2026-09-06)

### 🐛 Fixed

#### Isolate mobile wallet scenario callbacks

Reject native wallet events from other sessions, events without session IDs, and queued events received after closure before they can invoke authorization or signing callbacks. Prevent an existing wallet scenario from starting a second native session, and close native scenarios whose creation finishes after the wallet scenario was closed.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #238](https://github.com/openbudgetfun/solana_kit/pull/238)

## solana_kit_mobile_wallet_adapter [0.5.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.5.3) (2026-09-12)

### Features

- **Keep the mobile-browser association retry alive while the pairing sheet is up.** On web, the Mobile Wallet Adapter pairing sheet can appear before the wallet app is foreground — Chrome keeps the page alive in the background while the user switches to the wallet, and the session establishes as soon as the wallet activity resumes. The association retry window on web is extended to 3 minutes (native stays at 30 seconds), so the first-time pairing no longer fails with a faded, uninteractive sheet while the wallet app waits for the dApp session. `transact` accepts a `connectionTimeout` override, and the example README documents pairing revocation. _Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #250](https://github.com/openbudgetfun/solana_kit/pull/250)

#### Use the Mobile Wallet Adapter from mobile browsers

The Mobile Wallet Adapter now works from Chrome (and other Chromium browsers) on Android devices, not just from native apps:

- `isMwaSupported()` returns `true` on web pages in a secure context (HTTPS or localhost), and the association intent is launched through a hidden iframe with page-blur detection mirroring the reference JS implementation; app-link URLs navigate directly.
- `transact` accepts an optional `launchIntent` override replacing the removed `clientApi` parameter.
- The wallet adapter's default web registry registers the Mobile Wallet Adapter wallet alongside browser-registered Wallet Standard wallets when the page runs in a mobile browser on Android, so mobile users keep wallet-app access from the picker.
- The example app gains the web platform so the flow can be tried in Chrome on a device.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #249](https://github.com/openbudgetfun/solana_kit/pull/249)

## solana_kit_mobile_wallet_adapter [0.6.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.6.0) (2026-09-21)

### Breaking changes

#### Raise the Dart and Flutter baseline

The workspace now builds against Dart 3.13.3 and Flutter 3.47.4, and every package declares that floor instead of the previous Dart 3.12 range. Consumers on older SDKs can no longer resolve these packages, so this release is breaking even though no Dart API changed.

The Flutter floor rises from 3.44 to 3.47 for `solana_kit_mobile_wallet_adapter`, `solana_kit_mobile_wallet_adapter_protocol`, and `solana_kit_wallet_adapter`, matching the floor `solana_kit_wallet_ui` already required. `solana_kit_lints` ships the raised floor to consumers, so it carries the same breaking bump. Every other package raises only the Dart SDK floor.

Raising the language version also switches `dart format` to the tall style, so 83 files across library, test, script, and Codama-generated trees are reflowed. The renderer pipes generated output through `dart format`, so regenerating stays consistent.

Align your own SDK constraint with the workspace:

```yaml
environment:
  sdk: ^3.13.0
  # Omit for pure Dart packages; required for the Flutter packages above.
  flutter: ">=3.47.0"
```

_Owner:_ Ifiok Jr. · _Introduced in:_ [5f5fe01](https://github.com/openbudgetfun/solana_kit/commit/5f5fe01f3e2220ccfee54cc26e82c3face26589d) · _Last updated in:_ [19932db](https://github.com/openbudgetfun/solana_kit/commit/19932dba1979f1190b7501947b87eb8a4d4cc8d5)

### Fixes

- **Refresh analyzer excludes for the Flutter 3.47 toolchain.** The Flutter 3.47 tooling rewrites package `analysis_options.yaml` files during resolution to exclude generated `build/**` output from analysis. This applies the same exclusion to the wallet adapter and mobile wallet adapter packages (and the mobile example), keeping their analysis options stable under the updated FVM pin. No public API or behavior changes. _Owner:_ Ifiok Jr. · _Introduced in:_ [e041e73](https://github.com/openbudgetfun/solana_kit/commit/e041e731bb0291af05c06c16d7042fdbf51166a1)

## solana_kit_mobile_wallet_adapter [0.7.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mobile_wallet_adapter/v0.7.0) (2026-10-12)

### Fixes

- **Monostyle style pass.** Blank-line breathing room around control flow and returns, group splits, and collapsed blank runs, applied by `monostyle fix` and kept where dprint puts them. No behavior change: the renderers' emitted code and every package's API are untouched. _Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #283](https://github.com/openbudgetfun/solana_kit/pull/283)

#### Tolerate empty WebSocket frames in connected MWA sessions

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #300](https://github.com/openbudgetfun/solana_kit/pull/300) · _Related issues:_ [#1640](https://github.com/openbudgetfun/solana_kit/issues/1640), [#1659](https://github.com/openbudgetfun/solana_kit/issues/1659), [#1715](https://github.com/openbudgetfun/solana_kit/issues/1715), [#1716](https://github.com/openbudgetfun/solana_kit/issues/1716), [#299](https://github.com/openbudgetfun/solana_kit/issues/299)

Ports the connected-state hardening from `@solana-mobile/mobile-wallet-adapter-protocol` 3.0.0: an empty binary frame (e.g. a wallet keep-alive) arriving during an established association session is now skipped without advancing the inbound sequence number, instead of failing the session with `mwaInvalidSequenceNumber` and tearing down every pending request. Short frames, out-of-order sequence numbers, and unknown response ids keep their existing strict handling; in-flight requests still settle with `mwaSessionClosed` when the transport ends. Remote sessions also no longer surface a stray unhandled zone error alongside the thrown exception when the reflector connection fails before the association handshake: the internal reflector-id and wallet completers now ignore errors at creation, so teardown before a listener attaches stays silent while later awaiters still receive results and errors normally.

The reference pin advances from `@solana-mobile/mobile-wallet-adapter-protocol-kit@0.4.0` to `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.0`. The remaining upstream 3.0.0 changes are JavaScript packaging (ESM-only build, Kit-8 peer range) or target surfaces the Dart port does not implement (Nostr association, Android walletlib); see `docs/agents/upstream-audit-solana_kit_mobile_wallet_adapter-v3.0.0.md`.

#### Clear MWA session secrets on close and validate parsed association URIs

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #291](https://github.com/openbudgetfun/solana_kit/pull/291)

Closing a local or remote Mobile Wallet Adapter session now zeroes the AES session key (`Uint8List.fillRange`) and releases the handshake keypair references, so session secrets no longer outlive the session object. The P-256 private scalars live inside PointyCastle `BigInt`s, which Dart cannot zero deterministically, so only their references are dropped — the limitation stays documented in the workspace security policy.

`parseAssociationUri` now runs the same validators the URI builder uses: a crafted local association URI with a port outside the RFC 6335 dynamic range (49152-65535) or a reflector ID above 2^53-1 is rejected with the existing typed MWA errors instead of silently accepted, and the Android wallet bridge no longer reinterprets malformed base64 payloads as raw UTF-8 bytes — a corrupt address or auth token now fails the request instead of becoming a plausible-looking value.

### Documentation

#### Publish a per-package upstream support table in each package README

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #285](https://github.com/openbudgetfun/solana_kit/pull/285) · _Related issues:_ [#223](https://github.com/openbudgetfun/solana_kit/issues/223), [#284](https://github.com/openbudgetfun/solana_kit/issues/284)

Every package that ports something outside `@solana/kit` now documents which upstream revision each of its releases was generated and verified against, so a reader can pick the Dart version that matches the upstream program version they target.

```markdown
| `solana_kit_system` version | `system`     | Released                |
| --------------------------- | ------------ | ----------------------- |
| _next release_              | `js@v0.15.0` | _unreleased_            |
| `0.7.2` – `0.8.0`           | `js@v0.14.1` | 2026-09-06 – 2026-09-21 |
| `0.7.0` – `0.7.1`           | `js@v0.14.0` | 2026-08-30              |
```

**One row per upstream revision, not per release.** Consecutive releases that were generated against the same upstream ref collapse into a single `0.7.2` – `0.8.0` range, so a package that shipped several patches against one upstream tag reports one row instead of burying the mapping in repetition. Packages whose releases moved with the umbrella `solana_kit` version (the lockstep group members) are keyed by that version and label the column accordingly.

The leading `_next release_` row shows the pin the working tree is currently generated against, so the mapping for unreleased work is visible before the release tooling assigns a version.

Tables are generated, not hand-written. `scripts/sync_package_upstream_support.dart` reads `config/reference-repos.json` at every `"<package>/v<version>"` release tag, collapses the ranges, and writes `config/package-upstream-support.json`; `scripts/generate_upstream_docs.dart` renders that into each README between `upstream-support` markers. Both run through `docs:update`, so the tables refresh alongside the other generated docs. The history is committed rather than derived at check time because CI checks out shallowly and would see no tags.

No package code changes; this is documentation only.
