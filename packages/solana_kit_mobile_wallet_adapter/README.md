# solana_kit_mobile_wallet_adapter

[![pub package](https://img.shields.io/pub/v/solana_kit_mobile_wallet_adapter.svg)](https://pub.dev/packages/solana_kit_mobile_wallet_adapter) [![docs](https://img.shields.io/badge/docs-pub.dev-0175C2.svg)](https://pub.dev/documentation/solana_kit_mobile_wallet_adapter/latest/) [![website](https://img.shields.io/badge/website-solana__kit__docs-0A7EA4.svg)](https://openbudgetfun.github.io/solana_kit/reference/package-catalog#solana_kit_mobile_wallet_adapter) [![CI](https://github.com/openbudgetfun/solana_kit/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/openbudgetfun/solana_kit/actions/workflows/ci.yml) [![coverage](https://codecov.io/gh/openbudgetfun/solana_kit/branch/main/graph/badge.svg?flag=solana_kit_mobile_wallet_adapter)](https://codecov.io/gh/openbudgetfun/solana_kit?flag=solana_kit_mobile_wallet_adapter)

Flutter plugin for the [Solana Mobile Wallet Adapter](https://github.com/solana-mobile/mobile-wallet-adapter) (MWA) protocol.

The plugin covers both sides of the protocol:

- dApp-side client flows: launch a wallet, establish a session, request signatures
- wallet-side server flows: receive authorize/sign requests from dApps

## Platform support

| Platform | dApp (client) | Wallet (server) |
| -------- | ------------- | --------------- |
| Android  | Supported     | Supported       |
| iOS      | No-op         | No-op           |
| Web      | N/A           | N/A             |

Use `isMwaSupported()` / `assertMwaSupported()` before invoking MWA APIs.

<!-- {=androidOnlyMwaCalloutSection|replace:"MWA_FALLBACK_GUIDANCE_TOKEN":"Gate wallet-handoff flows with `isMwaSupported()` / `assertMwaSupported()` and present a clear fallback such as browser-wallet instructions, a manual deep link path, or an explicit unsupported-platform message on iOS."} -->

> **Android-only Mobile Wallet Adapter**
>
> Real wallet handoff is available only on Android today.
>
> On iOS, `solana_kit_mobile_wallet_adapter` remains a safe stub/no-op because the current Solana MWA ecosystem does not expose an equivalent iOS integration target.
>
> Gate wallet-handoff flows with `isMwaSupported()` / `assertMwaSupported()` and present a clear fallback such as browser-wallet instructions, a manual deep link path, or an explicit unsupported-platform message on iOS.

<!-- {/androidOnlyMwaCalloutSection} -->

## What this package includes

### dApp-side APIs

- `transact()` for simple one-call session lifecycle
- `LocalAssociationScenario` for explicit same-device control
- `startRemoteScenario()` for reflector-based cross-device sessions
- `KitMobileWallet` wrapper that verifies signing results from the protocol wallet

### wallet-side APIs

- `WalletScenario` lifecycle and request routing
- `WalletScenarioCallbacks` for authorize/sign/deauthorize handling
- Typed request objects (`AuthorizeDappRequest`, `SignTransactionsRequest`, etc.)
- `MwaDigitalAssetLinksHostApi` for Android package verification

## Installation

```bash
flutter pub add solana_kit_mobile_wallet_adapter
```

Inside this monorepo, workspace dependency resolution is automatic.

## dApp usage

### Simple lifecycle (`transact`)

```dart
import 'package:solana_kit_mobile_wallet_adapter/solana_kit_mobile_wallet_adapter.dart';
import 'package:solana_kit_mobile_wallet_adapter_protocol/solana_kit_mobile_wallet_adapter_protocol.dart';

Future<void> main() async {
  const base64EncodedTransaction = 'base64-encoded-transaction';
  final auth = await transact((wallet) async {
    final authorizeResult = await wallet.authorize(
      identity: const AppIdentity(name: 'My dApp'),
      chain: 'solana:mainnet',
    );

    await wallet.signTransactions(
      payloads: [base64EncodedTransaction],
    );

    return authorizeResult;
  });

  print(auth);
}
```

### Manual local association

```dart
import 'package:solana_kit_mobile_wallet_adapter/solana_kit_mobile_wallet_adapter.dart';
import 'package:solana_kit_mobile_wallet_adapter_protocol/solana_kit_mobile_wallet_adapter_protocol.dart';

Future<void> main() async {
  final scenario = LocalAssociationScenario();

  try {
    final rawWallet = await scenario.start();
    final wallet = wrapWithKitApi(rawWallet);

    final auth = await wallet.authorize(
      identity: const AppIdentity(name: 'My dApp'),
      chain: 'solana:devnet',
    );

    final signed = await wallet.signTransactions(
      payloads: ['base64tx1', 'base64tx2'],
    );

    print(auth);
    print(signed);
  } finally {
    await scenario.close();
  }
}
```

### Remote association (cross-device)

`startRemoteScenario` resolves once a real reflector ID has been negotiated and a valid association URI is available.

```dart
import 'package:solana_kit_mobile_wallet_adapter/solana_kit_mobile_wallet_adapter.dart';
import 'package:solana_kit_mobile_wallet_adapter_protocol/solana_kit_mobile_wallet_adapter_protocol.dart';

Future<void> main() async {
  final remote = await startRemoteScenario(
    const RemoteWalletAssociationConfig(
      reflectorHost: 'reflector.example.com',
    ),
  );

  // Display this as QR for wallet scan.
  final uriForQr = remote.associationUri;

  try {
    final wallet = await remote.wallet;
    await wallet.getCapabilities();
  } finally {
    remote.close();
  }

  print(uriForQr);
}
```

## wallet usage

### Start a wallet scenario

```dart
import 'package:solana_kit_mobile_wallet_adapter/solana_kit_mobile_wallet_adapter.dart';

class MyWalletCallbacks implements WalletScenarioCallbacks {
  static const base64PublicKey =
      '11111111111111111111111111111111';

  List<String> signPayloads(List<String> payloads) => payloads;

  @override
  void onAuthorizeRequest(AuthorizeDappRequest request) {
    request.completeWithAuthorize(
      accounts: [
        AuthorizedAccount(
          address: base64PublicKey,
          label: 'Main Account',
        ),
      ],
      authToken: 'issued-token',
    );
  }

  @override
  void onSignTransactionsRequest(SignTransactionsRequest request) {
    final signed = signPayloads(request.payloads);
    request.completeWithSignedPayloads(signed);
  }

  @override
  void onReauthorizeRequest(ReauthorizeDappRequest request) {
    request.completeWithReauthorize(
      accounts: [AuthorizedAccount(address: base64PublicKey)],
      authToken: 'renewed-token',
    );
  }

  @override
  void onScenarioReady() {}

  @override
  void onScenarioServingClients() {}

  @override
  void onScenarioServingComplete() {}

  @override
  void onScenarioComplete() {}

  @override
  void onScenarioError(Object? error) {}

  @override
  void onScenarioTeardownComplete() {}

  @override
  void onSignMessagesRequest(SignMessagesRequest request) {}

  @override
  void onSignAndSendTransactionsRequest(SignAndSendTransactionsRequest request) {}

  @override
  void onDeauthorizedEvent(DeauthorizedEvent event) {}
}

Future<void> main() async {
  final scenario = WalletScenario(
    walletName: 'My Wallet',
    config: const MobileWalletAdapterConfig(
      maxTransactionsPerSigningRequest: 10,
      optionalFeatures: ['solana:signTransactions'],
    ),
    callbacks: MyWalletCallbacks(),
  );

  await scenario.start();
}
```

### Digital Asset Links verification (wallet-side)

```dart
import 'package:solana_kit_mobile_wallet_adapter/solana_kit_mobile_wallet_adapter.dart';

Future<void> main() async {
  final dal = MwaDigitalAssetLinksHostApi();

  final callingPackage = await dal.getCallingPackage();
  final isVerified = await dal.verifyCallingPackage(
    clientIdentityUri: 'https://example.com',
  );

  print(callingPackage);
  print(isVerified);
}
```

This is useful when wallet policy requires Android app-origin verification before honoring sensitive requests.

## Inbound resource limits

Local and remote association configs accept `inboundLimits: InboundPayloadLimits(...)`. Defaults allow 16 MiB per binary frame (including encryption overhead), 64 JSON container levels, and one million JSON tokens. `LocalAssociationScenario` also accepts the same option directly. All limits must be positive.

Sessions reject oversized handshake and encrypted frames before copying or decrypting. Remote base64 messages are length-checked before decoding and byte-checked afterwards. Decrypted responses and session properties are checked for JSON complexity before parsing. Rejection closes the session, fails pending operations, and clears session keys. Platform WebSocket implementations assemble messages before these SDK checks run.

## Native parity and behavior notes

- `KitMobileWallet` requires authorization or reauthorization through the same wrapper before signing. It verifies output counts, transaction message equality, existing cosignatures, and Ed25519 signatures from authorized signers. Message outputs must contain the original message followed by one signature per requested address, in address order. Incorrect counts or forged signing results throw `FormatException`.
- Sign-in requests require a proof from an authorized account whose signed SIWS message matches every supplied request field. Include a fresh nonce and validate its lifetime and single use in your authentication service. Wallets may fill omitted fields. Unrequested or missing sign-in proofs are rejected.
- Sign-and-send results must verify as the submitted transaction's fee payer signature. This verifies the transaction ID; confirm submission and commitment independently through your RPC connection.
- Android wallet-side implementation is backed by Solana Mobile `walletlib` request/scenario APIs.
- Request lifecycle is explicit:
  - native request -> Dart callback -> `completeWith*` -> native resolve/cancel
- Each `WalletScenario` can be started once. Close the current scenario before creating another scenario on the same native method channel. Closing during native scenario creation also cancels startup and closes the native scenario.
- Wallet callbacks only receive native events with the active scenario's session ID. Events with missing or different session IDs and queued events received after closure are ignored before authorization or signing callbacks run.
- Local/remote transport handling enforces inbound encrypted sequence ordering.
- Remote association supports reflector protocol negotiation (`binary` and `base64`).

## Maintenance and CI

- Android native compile safety is enforced in CI by building a temporary Android Flutter app that depends on this plugin.
- Local equivalent command:

```bash
dart run scripts/check_mobile_wallet_adapter_android_compile.dart
```

## Architecture

- Dart: protocol/session handling via `solana_kit_mobile_wallet_adapter_protocol`
- Android Kotlin: intent launch + walletlib/DAL host bridges
- iOS Swift: safe no-op plugin for mixed-platform app compatibility

## Manual testing app

A runnable Android-first Flutter example app is available in [`example/`](./example/).

It demonstrates explicit boundaries for platform support gating, wallet session state, message signing, and sign-and-send transaction handoff. On iOS, the example keeps the app shell alive and shows fallback UX instead of pretending wallet handoff is supported.

```bash
cd packages/solana_kit_mobile_wallet_adapter/example
flutter pub get
flutter run
```

For emulator/device wallet setup (including Solana's mock MWA wallet), follow:

- [`example/README.md`](./example/README.md)
- https://docs.solanamobile.com/get-started/development-setup#installation

<!-- {=packageExampleSection|replace:"__PACKAGE__":"solana_kit_mobile_wallet_adapter"|replace:"__EXAMPLE_PATH__":"example/main.dart"|replace:"__IMPORT_PATH__":"package:solana_kit_mobile_wallet_adapter/solana_kit_mobile_wallet_adapter.dart"} -->

## Example

Use [`example/main.dart`](./example/main.dart) as a runnable starting point for `solana_kit_mobile_wallet_adapter`.

- Import path: `package:solana_kit_mobile_wallet_adapter/solana_kit_mobile_wallet_adapter.dart`
- This section is centrally maintained with `mdt` to keep package guidance aligned.
- After updating shared docs templates, run `docs:update` from the repo root.

## Maintenance

- Validate docs in CI and locally with `docs:check`.
- Keep examples focused on one workflow and reference package README sections for deeper API details.

<!-- {/packageExampleSection} -->

## Mobile browsers

On web the Mobile Wallet Adapter associates through the localhost WebSocket transport, which requires a secure context (HTTPS or localhost). The pairing sheet can appear before the wallet app is foreground — the session establishes as soon as the wallet app resumes. `transact` accepts a `connectionTimeout` (default: 30s on native, 3 minutes on web) and a `launchIntent` override.

To revoke a pairing, use the wallet app's linked-dApps settings or the example app's Deauthorize action.

## Upstream reference

<!-- upstream-support:start -->
<!-- dprint-ignore -->
| `solana_kit_mobile_wallet_adapter` version | [`mobile-wallet-adapter`](https://github.com/solana-mobile/mobile-wallet-adapter) | Released                |
| ------------------------------------------ | --------------------------------------------------------------------------------- | ----------------------- |
| _next release_                             | `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.3`                         | _unreleased_            |
| `0.8.0` – `0.9.0`                          | `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.2`                         | 2026-11-29 – 2026-12-11 |
| `0.7.1`                                    | `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.1`                         | 2026-11-01              |
| `0.7.0`                                    | `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.0`                         | 2026-10-12              |
| `0.6.0`                                    | `@solana-mobile/mobile-wallet-adapter-protocol-kit@0.4.0`                         | 2026-09-21              |
| `0.4.3` – `0.5.3`                          | `8642fa3e1edb`                                                                    | 2026-08-18 – 2026-09-12 |
| `0.3.2` – `0.4.2`                          | `main`                                                                            | 2026-05-30 – 2026-08-12 |

<!-- upstream-support:end -->
