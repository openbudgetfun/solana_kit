# Changelog

All notable changes to this project will be documented in this file.

This changelog is managed by [monochange](https://github.com/monochange/monochange).

## solana_kit_mpl_bubblegum [0.7.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.7.3) (2026-12-11)

### Fixes

- **Refresh generated upstream version tables for v0.11.2.** Refreshes the generated per-package upstream version tables and `package-upstream-support.json` after the v0.11.2 release (releasedTo 2026-11-29). Documentation-only: README support tables record the released versions; no code changes. _Owner:_ Ifiok Jr. · _Introduced in:_ [6286056](https://github.com/openbudgetfun/solana_kit/commit/62860564978d8efa37679a229c9edb1a90368b2a)

## solana_kit_mpl_bubblegum [0.7.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.7.2) (2026-11-29)

### Fixes

- **Surface the original DAS error from `getAssetWithProof`.** `getAssetWithProof` still fetches the asset and its proof concurrently. When either request fails, it throws that failure directly (`FormatException` for a malformed payload, or the client's exception for an HTTP or RPC failure). Previously the concurrent join wrapped the failure in `ParallelWaitError`, so callers could not match the underlying error. _Owner:_ Ifiok Jr. · _Introduced in:_ [290d7ff](https://github.com/openbudgetfun/solana_kit/commit/290d7ffc341b6da2ca51ed38da5cb8a96ba1a6f8)
- **Refresh generated upstream version tables for v0.11.1.** Regenerate the upstream support config and the version tables embedded in the program-client READMEs now that the `v0.11.1` tag set exists. This is docs-only drift produced by `docs:update`; no package code changes. _Owner:_ Ifiok Jr. · _Introduced in:_ [ecc07a5](https://github.com/openbudgetfun/solana_kit/commit/ecc07a5357bf030ceb5a92d7e5a9f8e834f16807)

## solana_kit_mpl_bubblegum [0.7.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.7.1) (2026-11-01)

### Fixes

- **Reject DAS responses with missing proof and compression fields.** `HeliusDasClient` silently defaulted missing DAS fields — a proof without `node_index` decoded as index zero, a missing `tree_id` as an empty tree address, a missing `leaf_id` as nonce zero — and those values flow directly into the leaf hash, nonce, and index of Bubblegum transfer and mint instructions, producing plausible on-chain garbage. The asset and proof parsers now throw `FormatException` naming the missing field for `id`, `ownership.owner`, `ownership.frozen`, every core `compression` field (`compressed`, `data_hash`, `creator_hash`, `asset_hash`, `tree`, `seq`, `leaf_id`), every `getAssetProof` field (`root`, `proof`, `node_index`, `leaf`, `tree_id`), and each creator's `address`/`share`/`verified`. Genuinely optional DAS companions (delegate, `non_transferable`, royalty and raw leaf fields, `collection_hash`, `asset_data_hash`, `flags`, content) still parse leniently. _Owner:_ Ifiok Jr. · _Introduced in:_ [eedf4a4](https://github.com/openbudgetfun/solana_kit/commit/eedf4a41807028ea4e43b01badd3b330013c7016)
- **Reject incorrect instruction discriminators and trailing bytes.** Reject incorrect instruction discriminators and trailing bytes in the remaining legacy generated instruction data decoders and named parsers. Preserve their existing data classes, encoder APIs, and decoder size metadata. Add regression coverage for instruction classification, truncated input, and nonzero decoder offsets. _Owner:_ Ifiok Jr. · _Introduced in:_ [ed8882e](https://github.com/openbudgetfun/solana_kit/commit/ed8882e603d58d4d8def43d8578d4f87a4086fad)

## solana_kit_mpl_bubblegum [0.2.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.2.0) (2026-05-30)

### 💥 Breaking Change

#### Add Metaplex Bubblegum (compressed NFT) package

New package providing mpl-bubblegum compressed NFT utilities for the Solana Kit Dart SDK:

- **Keccak-256 hashing** (`bubblegumHash`, `hashLeafV1`, `hashLeafV2`) matching on-chain program logic
- **Merkle tree** construction and proof verification (`MerkleTree`, `computeEmptyNode`)
- **PDA derivation** (`findTreeAuthorityPda`, `findLeafAssetIdPda`, `findBubblegumSignerPda`)
- **Leaf schema V2 flags** (`LeafSchemaV2Flags`) for parsing compressed NFT leaf data
- **Transfer eligibility** (`canTransfer`) for checking frozen/non-transferable status
- **Program addresses** (`mplBubblegumProgramAddress`, `tokenMetadataProgramAddress`)

> **Note:** Codama-generated instruction builders and account decoders are not yet available and will be added in a future release once the IDL-to-Dart pipeline supports these programs.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`fccec7f`](https://github.com/openbudgetfun/solana_kit/commit/fccec7f2c1aba7d58766e43cd9a5201ff2b9621a) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

### 🚀 Feature

#### Add composite helpers, DAS client, and V2 support

- Add getMintV2InstructionPlan() for V2 minting
- Add getMintToCollectionV1InstructionPlan() for collection minting
- Add getCreateTreeV2InstructionPlan() for V2 tree creation
- Add HeliusDasClient for DAS API integration
- Add MetadataArgsV2 encoder
- Add README documentation

_Owner:_ Ifiok Jr. · _Introduced in:_ [`ff2ad0e`](https://github.com/openbudgetfun/solana_kit/commit/ff2ad0e5d055a5aee984b3d0bf6c381b8c580e58) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

### 🐛 Fixed

#### Add per-package coverage badges

Add codecov flags and per-package coverage badges to all package READMEs.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`bed1b1f`](https://github.com/openbudgetfun/solana_kit/commit/bed1b1f1241fa99e2f6c71e7ad5024c1fa42e910) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

#### Add on-chain integration tests and compressed NFT example

Add integration tests for compressed NFT operations and a Dart CLI example.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`99a29b3`](https://github.com/openbudgetfun/solana_kit/commit/99a29b34f41a35e5e3a20601da2f04e62da42ca7) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

#### Fix barrel export ambiguity

Fix ambiguous_export, directives_ordering, and eol_at_end_of_file lint issues in the barrel file.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`d5765af`](https://github.com/openbudgetfun/solana_kit/commit/d5765af199ad10b93ff613abe46a942b70205ba1)

#### Refactor to idiomatic Dart patterns

- Add `concatBytes()` and `concatAll()` utilities for efficient byte array concatenation
- Replace `Uint8List.fromList([...a, ...b])` with `concatBytes(a, b)` in merkle tree and hash functions
- Add `@immutable` annotation to internal `_MerkleNode` class
- Use `const` constructor for immutable classes
- Add `zeroBytes32()`, `bytes32FromHex()`, `bytes32ToHex()` utilities for 32-byte arrays

_Owner:_ Ifiok Jr. · _Introduced in:_ [`9dc6bc6`](https://github.com/openbudgetfun/solana_kit/commit/9dc6bc6bf16d1e883c2ebb1e806c1a710468dfd3) · _Last updated in:_ [`93b3cd3`](https://github.com/openbudgetfun/solana_kit/commit/93b3cd3a255039e6d5025da78154c3d99bd7eb3e)

## solana_kit_mpl_bubblegum [0.3.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.3.0) (2026-06-01)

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

### 🧪 Testing

#### Optimize compressed NFT integration test polling

Replaced a fixed local airdrop delay with short balance polling so integration tests complete faster while preserving the same assertion.

_Owner:_ Ifiok Jr. · _Introduced in:_ [`ead9932`](https://github.com/openbudgetfun/solana_kit/commit/ead9932533e0ebd1dabf7e8fde813b1d6d372208)

## solana_kit_mpl_bubblegum [0.3.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.3.1) (2026-08-12)

### 📖 Documentation

#### Centralize package version documentation

Centralize package version metadata in `versions.json` and render package installation snippets from the shared MDT data source. Published package behavior is unchanged.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #188](https://github.com/openbudgetfun/solana_kit/pull/188)

#### Point package README website badges at package docs

Updated package README website badges to link directly to each package's docs catalog entry and added missing package entries to the documentation website catalog/index.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #192](https://github.com/openbudgetfun/solana_kit/pull/192)

## solana_kit_mpl_bubblegum [0.4.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.4.0) (2026-08-18)

### 💥 Breaking Change

#### Sync MPL Bubblegum errors and instruction discriminators

Added the upstream Bubblegum collection seller-fee errors from commit `68e4bc20`, exported generated error helpers from the generated barrel, corrected the canonical Bubblegum program address, and encoded generated instructions with Anchor 8-byte discriminators instead of ordinal indices.

```dart
// Before: instructions encoded with an ordinal index discriminator
final data = Uint8List.fromList([0x00, ...args]);

// After: generated encoders emit the Anchor 8-byte discriminator
final data = getTransferInstructionDataEncoder().encode(
  TransferInstructionData(leafOwner: owner, ...),
);
```

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #204](https://github.com/openbudgetfun/solana_kit/pull/204)

### 🐛 Fixed

#### On-chain integration tests for program clients + sendTransaction encoding fix

##### `solana_kit_transaction_confirmation` (patch)

Fix `sendAndConfirmTransaction` so the `sendTransaction` RPC call declares `encoding: base64`. The helper encodes the transaction as base64 via `getBase64EncodedWireTransaction` but previously left the `encoding` field unset, so real RPC nodes (including SurfPool) defaulted to base58 and rejected the payload with `invalid base58 encoding`. This path had only been exercised against a mocked transport, so the bug was latent.

##### `solana_kit_errors` (patch)

Fix `getSolanaErrorFromTransactionError` to handle instruction-error indices returned as `BigInt` (as SurfPool does). The instruction index was cast `as num`, which threw `_BigIntImpl is not a subtype of num` and masked the real on-chain instruction error. It now converts `BigInt` indices to `int`.

##### `solana_kit_address_constants` / `solana_kit_spl_account_compression` (patch)

Fix the SPL Account Compression, Noop, and MPL Bubblegum program addresses to the live mainnet IDs:

- `splAccountCompressionProgramAddress`: `cmtDvXzGgh4bcrDY2gZqFaGQqat4RNQPhKJ4jAc7uLi` -> `cmtDvXumGCrqC1Age74AVPhSRVXJMd8PJS91L8KbNCK`
- `noopProgramAddress`: `noopb9bkMVz3tFhZ5L7bJGby9DreGG5J2P4V4Wxe8tK` -> `noopb9bkMVfRPU8AsbpTUg8AQkHtKwMYZiFUjNRtMmV`
- `mplBubblegumProgramAddress`: `BGUMAp9Gph7G9Jn2tU58R5L2qPG1Mj9HP7G3G7VYV2Ma` -> `BGUMAp9Gq7iTEuizy4pqaxsTyUCBK68MDfK752saRPUY`
- `stakeConfigAddress`: `StakeConfig1111111111111111111111111111` (truncated, invalid length) -> `StakeConfig11111111111111111111111111111111`

The previous values point to accounts that do not exist on mainnet. An audit of every constant in the package against mainnet confirmed all other addresses are correct (native/runtime programs and sysvars are canonical per `solana-sdk-ids`; some native programs and lazily-created sysvars legitimately have no materialized account). SurfPool integration tests for MPL Bubblegum confirmed the corrected IDs resolve to deployed programs.

##### `solana_kit_integration_tests` (new, internal)

A non-published workspace package that runs every generated program client end-to-end against a local SurfPool Surfnet. It ships a shared `IntegrationTestEnv` harness (connects-or-starts SurfPool, funds a payer, builds/signs/sends/confirms transactions, deploys programs) and on-chain suites that assert the real on-chain outcome of each instruction:

- Builtin programs: Memo, System (transfer), Compute Budget, Token (createMint -> mintTo), Token-2022, Associated Token Account, Address Lookup Table, Stake (initialize), and BPF Loader (initializeBuffer).
- Subscriptions: the compiled program (`.so`) is committed under `config/programs/` and deployed on-chain; `initSubscriptionAuthority` runs and its PDA is verified on-chain.
- MPL Bubblegum: Bubblegum + SPL Account Compression + Noop are deployed on-chain (verified executable + owned by the BPF loader) and the full compressed-NFT lifecycle runs end-to-end: `createTree` (with the merkle-tree account sized per the account-compression layout formulas, 31800 bytes for (maxDepth=14, maxBufferSize=64, canopyDepth=0)) -> `mintV1` -> `transfer` (leaf owner signs) -> `burn` (new owner signs). The tree state (root, proof, index) is parsed from the on-chain ConcurrentMerkleTree account and the data/creator hashes are recomputed client-side to drive transfer and burn.

The compiled `.so` artifacts are committed (not rebuilt per run) and pinned to `config/reference-repos.json`; see `config/programs/README.md` for how they are built and when they must be regenerated. Artifact names follow `<package-name-minus-solana_kit>-<program-version>.so` (e.g. `subscriptions-v0.5.0.so`, `mpl_bubblegum-v0.12.0.so`, `spl_account_compression-v0.3.3.so`, `noop-v0.2.0.so`). All four are compiled from the pinned source with `cargo build-sbf` (agave 4.2.0 / platform-tools v1.54) via `scripts/build_program_artifacts.mjs` (devenv task `build:program-artifacts`), which also applies the ahash 0.7.6 `stdsimd` patch needed by the solana-program 1.18.x programs and verifies the baked-in program IDs.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #205](https://github.com/openbudgetfun/solana_kit/pull/205)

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

## solana_kit_mpl_bubblegum [0.4.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.4.1) (2026-08-19)

### Changed

- No package-specific changes were recorded; `solana_kit_mpl_bubblegum` was updated to 0.4.1.

## solana_kit_mpl_bubblegum [0.5.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.5.0) (2026-08-30)

### 🐛 Fixed

#### Refresh upstream reference pins for solana-program/* and mpl-bubblegum

- Tracks the latest upstream references in `config/reference-repos.json`: `solana-program/system` `js@v0.14.0` (was `js@v0.13.0`), `solana-program/token` `js@v0.16.0` (was `js@v0.15.0`), `solana-program/token-2022` `js@v0.16.0` (was `js@v0.14.1`), `solana-program/address-lookup-table` `js@v0.14.0` (was `js@v0.13.0`), `solana-program/memo` `js@v0.13.0` (was `js@v0.12.0`), `solana-program/compute-budget` `js@v0.18.0` (was `js@v0.17.0`), `solana-program/stake` `js@v0.9.0` (was `js@v0.8.0`), `solana-program/loader-v3` `js@v0.6.0` (was `js@v0.5.0`), `solana-program/loader-v4` commit `4f62fb2e` (was commit `1d6335be`), and `mpl-bubblegum` commit `6a6a77e3` (was commit `68e4bc20`).
- All of the `js` releases are `@solana/kit` ^7 → ^8 dependency bumps with no instructions, accounts, types, or wire-format changes; the IDL additions are Codama display metadata, which the Dart renderer does not render. Regenerating every affected client from the old and new pins produced byte-identical Dart output, so the generated clients are unchanged. The `mpl-bubblegum` new commit only re-exports the JS `mintV2` helpers and the `loader-v4` new commit only bumps its JS client to `@solana/kit` v8; both IDLs are unchanged. The `token-2022` pin supersedes the stale PR #222 (`js@v0.15.0`).
- `solana-program/stake` restructured its IDL to the Codama v1.8.0 format (program metadata block, `lockupParams` argument links renamed from `lockupArgs`, IDL program node renamed from `solanaStakeInterface` to `stake`). `scripts/generate_program_packages.mjs` now maps both argument link names and keeps the `solanaStakeInterface` renderer-facing program name, so the generated APIs (flattened `setLockup`/`setLockupChecked`/`authorizeWithSeed` argument fields, `SolanaStakeInterface` identifiers) stay stable. No generated Dart code changed.
- Package READMEs now cite the refreshed upstream versions they mirror.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #226](https://github.com/openbudgetfun/solana_kit/pull/226) · _Related issues:_ [#222](https://github.com/openbudgetfun/solana_kit/issues/222), [#225](https://github.com/openbudgetfun/solana_kit/issues/225)

### 📖 Documentation

#### Unslop package docs and code comments

Rewrote every package README from a reader's perspective with verified, compilable examples, removed AI-tell phrasing from docs and code comments, and added a test that analyzes every Dart block in Markdown so examples cannot drift from the API.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #223](https://github.com/openbudgetfun/solana_kit/pull/223)

## solana_kit_mpl_bubblegum [0.5.1](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.5.1) (2026-08-30)

### Changed

- No package-specific changes were recorded; `solana_kit_mpl_bubblegum` was updated to 0.5.1.

## solana_kit_mpl_bubblegum [0.5.2](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.5.2) (2026-09-06)

### 🐛 Fixed

#### Validate Merkle proofs and correct compressed NFT data

Reject Merkle proof index aliases and hash nodes that are not 32 bytes. Preserve DAS owner and delegate addresses, use the compression leaf ID as the nonce, and convert the proof node index to its leaf index.

Calculate concurrent Merkle tree account sizes using the on-chain change-log, path, and canopy layouts. An omitted canopy depth now allocates no canopy, matching the upstream SDK.

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #238](https://github.com/openbudgetfun/solana_kit/pull/238)

## solana_kit_mpl_bubblegum [0.5.3](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.5.3) (2026-09-12)

### Changed

- **No package-specific changes were recorded; `solana_kit_mpl_bubblegum` was updated to 0.5.3.**

## solana_kit_mpl_bubblegum [0.6.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.6.0) (2026-09-21)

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

## solana_kit_mpl_bubblegum [0.7.0](https://github.com/openbudgetfun/solana_kit/releases/tag/solana_kit_mpl_bubblegum/v0.7.0) (2026-10-12)

### Features

#### Port the mpl-bubblegum DAS inherited-royalty leaf metadata

_Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #284](https://github.com/openbudgetfun/solana_kit/pull/284)

The reference pin moves from commit `07180c73` to the tag `release/bubblegum@2.0.0` (commit `79e1a195`), which carries upstream JS client v6.0.0 and the DAS `_raw` leaf-royalty work. Unlike the other program pins in this sync, this one carries real client behavior, so the corresponding port is included here.

##### Why the inherited-royalty handling matters

Bubblegum hashes the _leaf_ value of the seller fee basis points into the Merkle leaf. When a compressed NFT inherits its royalties from a Core collection, DAS reports two different numbers: the display rate under `royalty.basis_points` and the leaf rate under `royalty.basis_points_raw` (frequently the `0xffff` inherit sentinel). Hashing or writing with the display value produces a proof the tree rejects. These helpers resolve the leaf-canonical metadata before hashing or building a write instruction, and never mutate the display value.

##### New API

`solana_kit_mpl_bubblegum` now exports the leaf-metadata resolution helpers and the metadata hashes they feed:

```dart
import 'package:solana_kit_mpl_bubblegum/solana_kit_mpl_bubblegum.dart';

// Resolve leaf-canonical metadata from an AssetWithProof value.
final leafMetadata = asCurrentMetadataV2(
  asset.metadata,
  RoyaltyRawFields(
    sellerFeeBasisPointsRaw: asset.sellerFeeBasisPointsRaw,
    creatorsRaw: asset.creatorsRaw,
  ),
);

// Hash it the way the tree does.
final dataHash = hashMetadataDataV2(leafMetadata);
final leafHash = hashMetadataV2(leafMetadata);
```

- `toLeafMetadata`, `toLeafMetadataV2`, `resolveLeafRoyaltyFields`, `asCurrentMetadata`, `asCurrentMetadataV2`, `isV1MetadataArgs`, `RoyaltyRawFields`, and `sellerFeeBasisPointsInherit`.
- `hashMetadata`, `hashMetadataV2`, `hashMetadataData`, `hashMetadataDataV2`, and `hashMetadataCreators`.
- `DasAsset.royalty`, `DasAsset.creatorsRaw`, `DasAsset.collection`, `DasAsset.mutable`, and `DasAsset.editionNonce`; `DasAssetRoyalty`; `DasAssetContent.jsonUri`; `DasAssetGrouping.verified`; and the `collectionHash`, `assetDataHash`, and `flags` compression fields. `HeliusDasClient` parses all of them, so the DAS royalty data is no longer discarded on the way in.
- `AssetWithProof` gains required `metadata` and `currentMetadata` fields plus optional `collectionHash`, `assetDataHash`, `flags`, `sellerFeeBasisPointsRaw`, `creatorsRaw`, and `inherited`. `getAssetWithProof` derives them, including the inherit-sentinel fallback that supplies `0xffff` and an empty creator list when DAS omits the raw values.

`AssetWithProof`'s two new required fields make this a `minor` rather than a `patch` for callers that construct the type directly.

##### Fixed alongside

Two encoders emitted byte layouts that did not match the on-chain program, so any instruction built from them would have been rejected:

- `encodeMetadataArgsV2` wrote the **V1** field layout — 63 bytes including `editionNonce`, `uses`, and `tokenProgramVersion`. The on-chain `MetadataArgsV2` struct has nine fields and no such members; the correct encoding is 60 bytes. This affected `mintV2`, whose handwritten builder called the broken encoder.
- `UpdateArgs` declared `collection`, `uses`, and `tokenStandard` and omitted `creators`, while the on-chain struct is `name`, `symbol`, `uri`, `creators`, `sellerFeeBasisPoints`, `primarySaleHappened`, `isMutable`. This made `updateMetadataV2` instruction data malformed.

Both now match, verified byte-for-byte against `@metaplex-foundation/mpl-bubblegum` 6.0.0's own serializers, and the previously-swallowed `mintV2` workaround is gone.

### Fixes

- **Monostyle style pass.** Blank-line breathing room around control flow and returns, group splits, and collapsed blank runs, applied by `monostyle fix` and kept where dprint puts them. No behavior change: the renderers' emitted code and every package's API are untouched. _Owner:_ [@ifiokjr](https://github.com/ifiokjr) · _Review:_ [PR #283](https://github.com/openbudgetfun/solana_kit/pull/283)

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
