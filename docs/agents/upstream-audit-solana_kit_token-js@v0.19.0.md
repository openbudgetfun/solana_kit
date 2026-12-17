# Upstream audit — solana-program/token js@v0.18.0 → js@v0.19.0

`js@v0.19.0` was published on 2026-12-15 with 16 commits. This note maps the release to its Dart counterparts across `solana_kit_token` and the shared `solana_kit_associated_token_account` package.

Status: the workspace tracks `js@v0.19.0` (`checkedCommit a33cf713bb43`); `clone:repos:status` verifies the pin.

## IDL diff

Comparing `idl.json` at `js@v0.18.0` and `js@v0.19.0`:

- The main SPL Token program IDL (`del(.additionalPrograms)`) is **byte-identical**. No generated SPL Token account, instruction, error, or type changes.
- Only `additionalPrograms[0]` (`associatedToken`) changed: it added `createAssociatedTokenWithArgs` (plus `createMode`) and updated `recoverNestedAssociatedToken` with an optional eighth readonly `nestedTokenProgram` account (for mixed-mint recovery) and optional `multiSigners`. Because `solana_kit_token` re-exports the canonical handwritten `solana_kit_associated_token_account` package, `scripts/generate_program_packages.mjs` strictly validates `additionalPrograms[0]` (identity, program address, instructions, PDAs, errors, defined types) and omits the redundant secondary program before rendering.
- Generator reproducibility: `packages/solana_kit_token/lib/src/generated/` was regenerated against the pinned `js@v0.19.0` IDL, the redundant `associatedToken` files and barrel `hide` list were removed, and `node scripts/generate_program_packages.mjs --check --program=token` passes cleanly.

## Breaking changes from regeneration

Regenerating `solana_kit_token` with the current `codama-renderers-dart` generator brings in two intentional hardening changes already present in `solana_kit_token_2022` (recorded with `major` intent in `.changeset/upstream-sync-token-ata-mwa-mpl.md`, which resolves to pre-1.0 `0.11.0`):

- **Fixed instruction discriminators**: Generated `*InstructionData` constructors no longer accept an explicit `discriminator:` named parameter (e.g. migrate `TransferInstructionData(discriminator: 3, amount: amount)` to `TransferInstructionData(amount: amount)`).
- **Exact account decoder byte lengths**: `getMintDecoder()` (`82` bytes), `getTokenDecoder()` (`165` bytes), and `getMultisigDecoder()` (`355` bytes) now reject truncated or trailing bytes with `SolanaErrorCode.codecsInvalidByteLength`. Callers decoding Token-2022 extended accounts should use `solana_kit_token_2022` or slice the base prefix (`Uint8List.sublistView(data, 0, tokenSize)` / `mintSize`).

## Ported

| Upstream change                                                                        | Dart counterpart                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| -------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `feat(js): add token transfer destination assertion (#190)`                            | Ported `assertValidTokenTransferDestination`, `InvalidTokenTransferDestinationError`, `InvalidTokenTransferDestinationReason`, and the sealed `InvalidTokenTransferDestinationDetails` hierarchy into `packages/solana_kit_token/lib/src/assert_valid_token_transfer_destination.dart`, with full unit tests covering all 9 rejection reasons, check ordering, Token-2022 extended account detection, and `FetchAccountConfig` forwarding.                                                                                                                                                                                                                                                                  |
| `js: add p-ata ix clients (#214)` & `js: add omitRentSysvar option to p-ata ix (#215)` | Confirmed existing `getCreateAssociatedTokenWithArgsInstruction` in `solana_kit_associated_token_account` already matches the upstream 7-byte wire layout (discriminator `3`, `mode`, `bump`, `accountLength`) and optional 7th readonly `rentSysvar` account. Extended `getRecoverNestedAssociatedTokenInstruction` in `solana_kit_associated_token_account` with optional `nestedTokenProgram` and `multiSigners` (preserving 7/8-account single-owner layouts and roles, and for non-empty `multiSigners` setting `walletAddress` writable non-signer, slot 8 readonly `nestedTokenProgram ?? tokenProgram`, and trailing `readonlySigner` accounts in order), with regression tests covering all modes. |

## Upstream changes with no Dart counterpart

| Change                                                                                                                                                                       | Why there is nothing to port                                                                                                                                                                                     |
| ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Rust program, interface docs, and `Cargo.toml` / `Cargo.lock` dependency audit bumps (`webpki`, `zstd-sys`, `openssl`, `quinn-udp`, `mollusk`, `url`, `serde_json`, `ecdsa`) | Rust workspace maintenance and docs only.                                                                                                                                                                        |
| `clients/js/src/hooked.ts` Codama JS async bump resolver (`resolveAssociatedTokenBump`)                                                                                      | Codama JS async builder helper; Dart's handwritten `getCreateAssociatedTokenWithArgsInstruction` takes explicit `bump` (from `findAssociatedTokenPdaSync`) rather than performing implicit async PDA derivation. |
| `LICENSE` Apache 2.0 appendix and README Makefile targets                                                                                                                    | Repository documentation.                                                                                                                                                                                        |

## Reference pin

`config/reference-repos.json` advanced `token` from tag `js@v0.18.0` (`checkedCommit 31646dce3df0`) to tag `js@v0.19.0` (`checkedCommit a33cf713bb43`).
