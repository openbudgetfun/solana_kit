# Changelog

All notable changes to this project will be documented in this file.

This changelog is managed by [monochange](https://github.com/monochange/monochange).

## solana_kit_sysvars [0.7.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.7.3) (2026-12-11)

### Changed

- **No package-specific changes were recorded; `solana_kit_sysvars` was updated to 0.7.3.**

## solana_kit_sysvars [0.7.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.7.2) (2026-11-29)

### Changed

- **No package-specific changes were recorded; `solana_kit_sysvars` was updated to 0.7.2.**

## solana_kit_sysvars [0.7.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.7.1) (2026-11-01)

### Fixes

- **Fix the `SlotHashes` and `RecentBlockhashes` sysvar length prefix.** Ports the wire-format fix from `@solana/sysvars` v8.5.0 (#2116): the entry arrays of `SysvarSlotHashes` and `SysvarRecentBlockhashes` are prefixed with a `u64` length on chain, not a `u32` one. The codecs now use `u64`, so decoded slots, hashes, and fee values are no longer shifted by four bytes. _Owner:_ Ifiok Jr. · _Introduced in:_ [253a913](https://github.com/openbudgetfun/solana_kit/commit/253a9130ef81c0dd25e822fdcecebad7508a01cf)

## solana_kit_sysvars [0.3.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.3.2) (2026-05-30)

### 🚀 Feature

#### Detached from main group

This package is now released independently rather than as part of the main solana_kit group. System variable access is a standalone utility package that does not depend on the core solana_kit release cycle, so an independent release track is more appropriate.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`fccec7f`](https://github.com/openbudgetfun/solana_kit/commit/fccec7f2c1aba7d58766e43cd9a5201ff2b9621a) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

### 🐛 Fixed

#### Add per-package coverage badges

Add codecov flags and per-package coverage badges to all package READMEs.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`bed1b1f`](https://github.com/openbudgetfun/solana_kit/commit/bed1b1f1241fa99e2f6c71e7ad5024c1fa42e910) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

#### Improve handwritten test coverage across RPC

_Owner:_ Ifiok Jr. · _Introduced in:_ [`68fa2e3`](https://github.com/openbudgetfun/solana_kit/commit/68fa2e39683da95e11b79ec3d45e03624948cbe9) · _Last updated in:_ [`a526ea3`](https://github.com/openbudgetfun/solana_kit/commit/a526ea31d2faf8581f9310013ee2ee4b169f9591)

#### Add sysvar layout mapping helpers

Add shared fixed-layout sysvar mapping helpers for typed…

Add shared fixed-layout sysvar mapping helpers for typed struct encoders/decoders plus reusable structured formatting utilities, and migrate representative sysvar models to use them.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`f440ae7`](https://github.com/openbudgetfun/solana_kit/commit/f440ae7dc60c7a90014e76e669896b694761202e) · _Last updated in:_ [`0ee3d60`](https://github.com/openbudgetfun/solana_kit/commit/0ee3d604028aa8a0fcbcf7e7da9840db39755ccf)

## solana_kit_sysvars [0.4.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.4.0) (2026-06-01)

### 💥 Breaking Change

#### Raise minimum Dart SDK to 3.12

Raise the minimum supported Dart SDK constraint to `^3.12.0` across public Dart packages.

This is a breaking change because consumers must use Dart 3.12 or newer. Flutter consumers must use a Flutter SDK that bundles Dart 3.12 or newer.

```yaml
environment:
  sdk: ^3.12.0
```

_Owner:_ Ifiok Jr. · _Introduced in:_ [`32d5d36`](https://github.com/openbudgetfun/solana_kit/commit/32d5d367abb7615fea5ee341f03d17c2bc0d66dd)

### 🐛 Fixed

#### Add well-known program, sysvar, SPL, Metaplex, and token mint address constants

Add centralized address constants to `solana_kit_addresses` so that any package can reference well-known on-chain addresses without importing the full domain package or hardcoding strings.

New exports:

- `program_addresses.dart` — All Agave/Solana native program addresses (system, ALT, BPF loaders, compute budget, config, stake, vote, etc.)
- `sysvar_addresses.dart` — All sysvar addresses (clock, rent, recentBlockhashes, fees, rewards, etc.) plus the sysvar owner address
- `spl_addresses.dart` — SPL program addresses (Token, Token-2022, ATA, Memo, Memo Legacy)
- `metaplex_addresses.dart` — Metaplex program addresses (Token Metadata, Bubblegum, Auth Rules, Core, SPL Account Compression, Noop)
- `well_known_addresses.dart` — Well-known token mint addresses (Wrapped SOL, USDC, USDT)

Also re-exports from `solana_kit_address` (Address type, codecs, comparator, PublicKey) and `solana_kit_address_constants` (well-known address constants).

_Owner:_ Ifiok Jr. · _Introduced in:_ [`3f596ef`](https://github.com/openbudgetfun/solana_kit/commit/3f596ef95c0d00714db97a4338ac9342f1fabfb7) · _Last updated in:_ [`4643648`](https://github.com/openbudgetfun/solana_kit/commit/46436481a28eab1c803175bee56e98e89fe8fac6)

## solana_kit_sysvars [0.4.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.4.1) (2026-08-12)

### 📖 Documentation

#### Centralize package version documentation

Centralize package version metadata in `versions.json` and render package installation snippets from the shared MDT data source. Published package behavior is unchanged.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #188](https://github.com/openbudgetfun/solana_kit/pull/188)

#### Point package README website badges at package docs

Updated package README website badges to link directly to each package's docs catalog entry and added missing package entries to the documentation website catalog/index.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #192](https://github.com/openbudgetfun/solana_kit/pull/192)

## solana_kit_sysvars [0.4.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.4.2) (2026-08-18)

### 📖 Documentation

#### Reformat package docs

Docs have been reformatted to remove line wrapping.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #212](https://github.com/openbudgetfun/solana_kit/pull/212)

## solana_kit_sysvars [0.4.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.4.3) (2026-08-19)

### Changed

- No package-specific changes were recorded; `solana_kit_sysvars` was updated to 0.4.3.

## solana_kit_sysvars [0.5.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.5.0) (2026-08-30)

### 📖 Documentation

#### Unslop package docs and code comments

Rewrote every package README from a reader's perspective with verified, compilable examples, removed AI-tell phrasing from docs and code comments, and added a test that analyzes every Dart block in Markdown so examples cannot drift from the API.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #223](https://github.com/openbudgetfun/solana_kit/pull/223)

## solana_kit_sysvars [0.5.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.5.1) (2026-08-30)

### Changed

- No package-specific changes were recorded; `solana_kit_sysvars` was updated to 0.5.1.

## solana_kit_sysvars [0.5.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.5.2) (2026-09-06)

### Changed

- No package-specific changes were recorded; `solana_kit_sysvars` was updated to 0.5.2.

## solana_kit_sysvars [0.5.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.5.3) (2026-09-12)

### Changed

- **No package-specific changes were recorded; `solana_kit_sysvars` was updated to 0.5.3.**

## solana_kit_sysvars [0.6.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.6.0) (2026-09-21)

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

## solana_kit_sysvars [0.7.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_sysvars/v0.7.0) (2026-10-12)

### Fixes

- **Monostyle style pass.** Blank-line breathing room around control flow and returns, group splits, and collapsed blank runs, applied by `monostyle fix` and kept where dprint puts them. No behavior change: the renderers' emitted code and every package's API are untouched. _Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #283](https://github.com/openbudgetfun/solana_kit/pull/283)
