# Changelog

All notable changes to this project will be documented in this file.

This changelog is managed by [monochange](https://github.com/monochange/monochange).

## solana_kit_surfpool [0.5.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.5.3) (2026-12-11)

### Changed

- **No package-specific changes were recorded; `solana_kit_surfpool` was updated to 0.5.3.**

## solana_kit_surfpool [0.5.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.5.2) (2026-11-29)

### Changed

- **No package-specific changes were recorded; `solana_kit_surfpool` was updated to 0.5.2.**

## solana_kit_surfpool [0.5.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.5.1) (2026-11-01)

### Fixes

- **Pass the fork datasource URL through the environment.** `Surfnet` passed a fork's upstream RPC URL — whose query string commonly carries an API key — as a `--rpc-url` process argument, where it was world-readable through `ps` and `/proc` on the machine running Surfnet. The URL now rides in the `SURFPOOL_DATASOURCE_RPC_URL` environment variable, which the CLI supports natively; output redaction is unchanged. _Owner:_ Ifiok Jr. · _Introduced in:_ [ad4d903](https://github.com/openbudgetfun/solana_kit/commit/ad4d903443f06270c48a9ad135ad416147b020ae)

## solana_kit_surfpool [0.1.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.1.0) (2026-08-12)

### 💥 Breaking Change

#### Add Surfpool SDK package

Adds a new pure-Dart, CLI-backed Surfpool SDK package for starting local Surfnets and using Surfpool cheatcodes from Dart tests. The package intentionally avoids native napi or Flutter Rust Bridge bindings while exposing typed helpers for funding accounts, mutating token state, time travel, and program deployment.

```dart
final surfnet = await Surfnet.start();
try {
  final payer = surfnet.payer;
  await surfnet.fundSol(payer, 1_000_000_000);
} finally {
  await surfnet.stop();
}
```

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #194](https://github.com/openbudgetfun/solana_kit/pull/194)

## solana_kit_surfpool [0.2.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.2.0) (2026-08-18)

### 💥 Breaking Change

#### Kit-plugin style Surfpool client + SDK-based integration tests

##### `solana_kit_surfpool` (minor)

Add `createSurfpoolClient()` / `connectSurfpoolClient()` returning a `SurfpoolClient` wired up like the `@solana/surfpool/kit` plugin for TypeScript:

- `rpc` / `rpcSubscriptions` — Solana Kit RPC and subscriptions clients pointed at the Surfnet.
- `payer` — the Surfnet's pre-funded `KeyPairSigner` (embedded mode) or a caller-provided funded signer (attach mode).
- `cheatcodes` — a typed `SurfnetCheatcodes` RPC covering every `surfnet_*` cheatcode with the prefix stripped (`timeTravel`, `pauseClock`, `setAccount`, `writeProgram`, …).
- `rpcUrl` / `wsUrl` — the Surfnet's HTTP and WebSocket URLs.
- `airdrop` / `getMinimumBalance` — funding and rent-exemption helpers.
- `stop()` — idempotent teardown that stops the Surfnet when this client started it.

`createSurfpoolClient` stops the Surfnet if wiring fails, so no orphaned process or ports are left behind. The new API is fully unit-tested with 100% patch coverage.

##### `codama-renderers-dart` (patch)

Fix `visitSizePrefixType` so BigInt-width size prefixes (u64/u128/i64/i128) generate `transformEncoder`/`transformDecoder` wrappers instead of substituting u32. The system program's bincode String length is u64, so the u32 substitution broke on-chain encoding of seed fields.

##### `solana_kit_system` (patch)

Regenerate the system program client with the size-prefix renderer fix; `createAccountWithSeed`, `allocateWithSeed`, `assignWithSeed`, and `transferSolWithSeed` now encode their u64 String-length prefixes correctly.

##### `solana_kit_errors` (patch)

Fix `getSolanaErrorFromTransactionError` to handle `account_index` values returned as `BigInt` by some RPC nodes (e.g. SurfPool), matching the earlier instruction-error-index fix.

##### `solana_kit` (patch)

Convert `test/integration/rpc_basic_test.dart` to start its own Surfpool via the SDK instead of requiring an externally launched validator.

##### `solana_kit_mpl_bubblegum` (patch)

Convert the compressed-NFT integration test to start its own Surfpool via the SDK; add `solana_kit_surfpool` as a dev dependency.

##### `solana_kit_integration_tests` (minor)

Integration tests now start their own Surfpool per test file via the SDK (auto-allocated ports, parallel-safe) instead of requiring an externally launched instance. Adds the gap-coverage tests: loader full deploy, system seed-based instructions, config store (committed `config-v3.0.0.so` artifact), subscriptions on-chain lifecycle, ALT extend/deactivate/close, error paths, token/2022 transfer+burn+setAuthority+closeAccount, stake authorize, and ATA idempotency.

```dart
// Before: manual Surfnet wiring
final surfnet = await Surfnet.start();
final rpc = createSolanaRpc(surfnet.rpcUrl);

// After: kit-plugin style client
final client = await createSurfpoolClient();
final rpc = client.rpc;
final payer = client.payer;
await client.cheatcodes.timeTravel(...);
await client.stop();
```

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #208](https://github.com/openbudgetfun/solana_kit/pull/208)

### 🚀 Feature

#### Isolate each Surfnet's runtime state in its own working directory

`Surfnet.startWithConfig` (and therefore `Surfnet.start`, `createSurfpoolClient`, and the integration-test environment) now runs the `surfpool start` process in a dedicated per-instance temporary working directory instead of the caller's current directory.

The `surfpool` CLI writes its runtime state — log files, validator keypairs, ledger, and other `.surfpool/` files — next to its working directory. When several Surfnets started concurrently (e.g. parallel test files under `test:all`, which runs all packages in one process with up to 12-way concurrency), those instances raced on the shared `.surfpool` directory: one instance's startup cleanup could delete another's freshly-created directory, making `surfpool start` exit with `Failed to create log file
.surfpool/logs/...: unable to create parent directory .surfpool/logs` before the readiness check.

Each instance now gets its own working directory, so concurrent Surfnets can never clobber each other's state. The temporary directory is removed when the instance is stopped (including when startup fails). Artifact discovery for `deployProgram` is unaffected: it still resolves `target/deploy/` from the caller-provided (or current) directory, independent of the process working directory.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #211](https://github.com/openbudgetfun/solana_kit/pull/211)

### 🐛 Fixed

#### Harden credentials, keys, transports, and untrusted RPC decoding

Align Helius signup and project provisioning with the v3 bearer-JWT API, generate valid Ed25519 authentication keypairs, validate payment inputs, and redact WebSocket credentials.

Dispose or clear SDK-owned key material deterministically, create key files exclusively with safe POSIX permissions, and preserve caller ownership of Surfpool signers.

Reject malformed RPC transaction and inner-instruction data instead of silently dropping it, expand private WebSocket literal filtering, and update JavaScript dependency overrides to releases without the audited advisories. Make the standalone Codama renderer workspace declare its own build tools and explicitly allow only esbuild's required install script.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #213](https://github.com/openbudgetfun/solana_kit/pull/213) · _Related issues:_ [#159](https://github.com/openbudgetfun/solana_kit/issues/159), [#163](https://github.com/openbudgetfun/solana_kit/issues/163), [#186](https://github.com/openbudgetfun/solana_kit/issues/186), [#198](https://github.com/openbudgetfun/solana_kit/issues/198), [#203](https://github.com/openbudgetfun/solana_kit/issues/203), [#204](https://github.com/openbudgetfun/solana_kit/issues/204), [#205](https://github.com/openbudgetfun/solana_kit/issues/205), [#206](https://github.com/openbudgetfun/solana_kit/issues/206), [#207](https://github.com/openbudgetfun/solana_kit/issues/207), [#208](https://github.com/openbudgetfun/solana_kit/issues/208), [#210](https://github.com/openbudgetfun/solana_kit/issues/210), [#211](https://github.com/openbudgetfun/solana_kit/issues/211), [#34](https://github.com/openbudgetfun/solana_kit/issues/34), [#37](https://github.com/openbudgetfun/solana_kit/issues/37)

## solana_kit_surfpool [0.2.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.2.1) (2026-08-19)

### Changed

- No package-specific changes were recorded; `solana_kit_surfpool` was updated to 0.2.1.

## solana_kit_surfpool [0.3.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.3.0) (2026-08-30)

### 📖 Documentation

#### Unslop package docs and code comments

Rewrote every package README from a reader's perspective with verified, compilable examples, removed AI-tell phrasing from docs and code comments, and added a test that analyzes every Dart block in Markdown so examples cannot drift from the API.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #223](https://github.com/openbudgetfun/solana_kit/pull/223)

## solana_kit_surfpool [0.3.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.3.1) (2026-08-30)

### Changed

- No package-specific changes were recorded; `solana_kit_surfpool` was updated to 0.3.1.

## solana_kit_surfpool [0.3.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.3.2) (2026-09-06)

### 🐛 Fixed

#### Validate Surfpool responses

Reject malformed or mismatched JSON-RPC response envelopes instead of reporting cheatcode mutations as successful. Bound stalled startup health checks by the configured startup timeout so failed readiness triggers process cleanup.

Preserve the optional tag position when profiling a transaction with configuration only, and unwrap cheatcode context envelopes to return their documented values.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #238](https://github.com/openbudgetfun/solana_kit/pull/238)

## solana_kit_surfpool [0.3.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.3.3) (2026-09-12)

### Changed

- **No package-specific changes were recorded; `solana_kit_surfpool` was updated to 0.3.3.**

## solana_kit_surfpool [0.4.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.4.0) (2026-09-21)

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

## solana_kit_surfpool [0.5.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_surfpool/v0.5.0) (2026-10-12)

### Features

#### Track Surfpool 1.6.0 confidential-transfer cheatcodes

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #279](https://github.com/openbudgetfun/solana_kit/pull/279)

Surfpool 1.6.0 registers two new `surfnet_*` cheatcode methods, and this package now exposes both. Every method the package implemented before keeps its exact name, parameter order, and wire field names, so this release is additive.

`getConfidentialBalance` returns the decrypted confidential-transfer balances of a Token-2022 token account. `deriveConfidentialKeys` turns an owner signature into the ElGamal and AES keys the other confidential cheatcodes need, so a test can drive the confidential suite without a client-side confidential-transfer crypto dependency.

```dart
final keys = await surfnet.deriveConfidentialKeys('base58Signature');

await surfnet.setTokenAccount(
  owner,
  mint,
  SetTokenAccountUpdate(
    confidential: ConfidentialTransferAccountUpdate(
      elgamalPubkey: keys.elgamalPubkey,
      aesKey: keys.aesKey,
      amount: 1_000,
    ),
  ),
  tokenProgram: token2022ProgramAddress,
);

final balance = await surfnet.getConfidentialBalance(
  surfnet.getAta(owner, mint),
  ConfidentialBalanceKeys(aesKey: keys.aesKey),
);
```

`SetTokenAccountUpdate` gains a `confidential` field for the Token-2022 `ConfidentialTransferAccount` extension, and the `SetTokenAccount` builder gains `withConfidentialTransfer`. `ConfidentialBalanceKeys` requires at least one of `aesKey` or `elgamalSecretKey` and throws an `ArgumentError` otherwise; the response's `available` and `pending` are `null` when the matching key was not supplied.

Two upstream constants are now available in Dart: `defaultSurfnetEndpoint` (`http://127.0.0.1:8899`) and `surfnetCheatcodeMethods`, the 28-method manifest that upstream pins against the set its runtime registers.

### Fixes

- **Monostyle style pass.** Blank-line breathing room around control flow and returns, group splits, and collapsed blank runs, applied by `monostyle fix` and kept where dprint puts them. No behavior change: the renderers' emitted code and every package's API are untouched. _Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #283](https://github.com/openbudgetfun/solana_kit/pull/283)

#### Redact credentials from Surfnet process output and exceptions

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #288](https://github.com/openbudgetfun/solana_kit/pull/288)

Forking a Surfnet from a paid RPC provider means passing an upstream URL such as `https://mainnet.helius-rpc.com/?api-key=...` through `SurfnetConfig.remoteRpcUrl`. When `surfpool start` timed out or logged its configuration, the credential-bearing URL was embedded verbatim in `SurfnetProcessException` messages, error contexts, and the drained event stream — and those routinely end up in application logs.

Captured process output and readiness-timeout exceptions now run through a credential redaction pass: query parameters such as `api-key`, `token`, or `password`, and `user:password@` userinfo, are replaced with `[REDACTED]` everywhere the URL appears. URLs without credentials are unchanged.

#### Give every Surfnet a dedicated Studio port and retry port-race startups

_Owner:_ Bot · _Introduced in:_ [69277c4](https://github.com/openbudgetfun/solana_kit/commit/69277c4dc8f42fac4acf97d4e8ec8b5f6f066630)

Surfpool always binds its Studio/scenario server — even under `--no-studio` — and defaults every instance to the same fixed port, so concurrent Surfnets (one per parallel integration test file) collided on it. `SurfnetConfig` gains an optional `studioPort`, and each started instance now passes a distinct `--studio-port`, auto-allocated away from the RPC and WebSocket ports when omitted.

Port probing also released each port before the CLI bound it, so under parallel startup another process could claim the probed port in between and make `surfpool start` exit with `... port N is already in use` — the failure mode Surfpool 1.6.0 now reports instead of panicking. Starts with at least one auto-allocated port are retried with freshly probed ports (up to three attempts) when the CLI exits on a bind failure; a config that pins every port still fails immediately, since that conflict is deterministic.

## 0.0.0

- Initial unpublished package version.
