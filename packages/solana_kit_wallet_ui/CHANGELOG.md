# Changelog

All notable changes to this project will be documented in this file.

This changelog is managed by [monochange](https://github.com/monochange/monochange).

## wallet [0.5.0](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.5.0) (2026-12-11)

### Changed

#### No package-specific changes were recorded; `solana_kit_wallet_ui` was updated to 0.5.0 as part of group `wallet`.

## wallet [0.4.0](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.4.0) (2026-11-29)

### Changed

#### No package-specific changes were recorded; `solana_kit_wallet_ui` was updated to 0.4.0 as part of group `wallet`.

## wallet [0.3.1](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.3.1) (2026-11-01)

### Changed

- **No package-specific changes were recorded; `solana_kit_wallet_ui` was updated to 0.3.1 as part of group `wallet`.**

## wallet [0.1.0](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.1.0) (2026-08-30)

### 💥 Breaking Change

#### Add cross-platform Flutter wallet support

Add Wallet Standard contracts, browser discovery, Android Mobile Wallet Adapter support, Solana Kit signer integration, and responsive Material, Cupertino, and adaptive wallet UI. Applications can use the default interface, customize its theme and builders, or bring entirely custom widgets.

```dart
final registry = createDefaultWalletRegistry(
  appIdentity: const WalletAppIdentity(name: 'My app'),
  chain: SolanaChainId.mainnet,
);
final controller = WalletController(registry);
await controller.initialize();
```

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #224](https://github.com/openbudgetfun/solana_kit/pull/224)

## wallet [0.1.1](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.1.1) (2026-08-30)

### Changed

- No package-specific changes were recorded; `solana_kit_wallet_ui` was updated to 0.1.1 as part of group `wallet`.

## wallet [0.1.2](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.1.2) (2026-09-06)

### 🐛 Fixed

#### List detected wallets in the embedded demo

`createDefaultWalletRegistry` accepts `additionalWallets` that stay available alongside the wallets detected on the platform. The embedded docs demo now composes the deterministic demo wallet with the visitor's installed Wallet Standard wallets, so Phantom, Backpack, Solflare, and any other standard-compatible extension appear in the picker the same way the wallet adapter examples surface them.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #235](https://github.com/openbudgetfun/solana_kit/pull/235)

#### Verify deployed docs pages and the wallet demo

The docs site smoke test now builds the embedded wallet demo for the deployment base path and verifies, browser-style, that the demo's base href matches where it is served and that every asset it references resolves. It also walks every documented content page and asserts the shared site chrome renders, and a widget test connects the deterministic demo wallet and signs a message through the example app. The demo build script accepts `--base-path` in both `--flag value` and `--flag=value` spellings again, so deployments under a GitHub Pages subdirectory keep resolvable asset URLs.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #234](https://github.com/openbudgetfun/solana_kit/pull/234) · _Related issues:_ [#231](https://github.com/openbudgetfun/solana_kit/issues/231)

#### Fallback logos for popular wallets

Wallets that announce no icon — or an icon that is not a strict base64 data URI — used to be dropped by browser discovery entirely, and icons that failed to render left an empty slot. Browser discovery now substitutes a bundled logo keyed by wallet name (official logos for 36 popular wallets including Phantom, Solflare, MetaMask, and Backpack, sourced from the wallets' own adapter and extension repositories), `WalletAvatar` renders a neutral generic glyph when an icon fails to decode, and `walletLogoFallback` plus `genericWalletLogo` are exported for custom UIs.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #237](https://github.com/openbudgetfun/solana_kit/pull/237)

#### Deduplicate detected wallets and clean up picker text

The registry now ignores wallets whose name is already registered, so extensions that announce themselves more than once (additional content-script worlds, reloads) no longer produce duplicate picker tiles. Wallet picker content carries an explicit default text style, which removes the framework fallback's yellow double underline that leaked under every label in Cupertino presentations.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #236](https://github.com/openbudgetfun/solana_kit/pull/236)

## wallet [0.1.3](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.1.3) (2026-09-12)

### Changed

- **No package-specific changes were recorded; `solana_kit_wallet_ui` was updated to 0.1.3 as part of group `wallet`.**

## wallet [0.2.0](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.2.0) (2026-09-21)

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

### Features

#### Add a hand-drawn Skribble wallet presentation

The wallet components can now render with [skribble](https://pub.dev/packages/skribble), the hand-drawn Flutter design system. `SkribbleWalletButton` mirrors the Material and Cupertino connect buttons — connect, progress, connected-account, and disconnect states — using a `WiredFilledButton` and a hand-drawn disconnect sheet, and `showSkribbleWalletPicker` opens the picker as a `WiredBottomSheet` on compact viewports or a `WiredDialog` on wide ones, with rough-inked wallet tiles and a doodle-marked empty state over the same `WalletPickerContent` behavior as the other presentations.

`skribbleWalletPalette` maps a `WiredThemeData` onto the framework-neutral `WalletUiPalette` for applications that embed `WalletPickerContent` in their own hand-drawn shell, and `resolveSkribbleWalletTheme` resolves the effective theme (explicit override, then nearest `WiredTheme`, then skribble's default ink). The example app — which is also the embedded docs demo — gained a presentation selector covering Adaptive, Material, Cupertino, and Skribble so the hand-drawn wallet can be compared live.

Skribble is a direct dependency, so the package's Flutter floor rises from 3.44 to 3.47 and the workspace FVM pin moves to 3.47.4 accordingly.

```dart
SkribbleWalletButton(
  controller: walletController,
  theme: WiredThemeData.cuddly(),
);
```

_Owner:_ Ifiok Jr. · _Introduced in:_ [e041e73](https://github.com/openbudgetfun/solana_kit/commit/e041e731bb0291af05c06c16d7042fdbf51166a1)

## wallet [0.3.0](https://github.com/openbudgetfun/solana_kit/releases/tag/wallet/v0.3.0) (2026-10-12)

### Fixes

- **Monostyle style pass.** Blank-line breathing room around control flow and returns, group splits, and collapsed blank runs, applied by `monostyle fix` and kept where dprint puts them. No behavior change: the renderers' emitted code and every package's API are untouched. _Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #283](https://github.com/openbudgetfun/solana_kit/pull/283)
