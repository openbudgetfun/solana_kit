# Upstream audit — solana-program/token js@v0.18.0 → js@v0.19.0

`js@v0.19.0` was published on 2026-12-15 with 16 commits. This note maps the release to its Dart counterparts across `solana_kit_token` and the shared `solana_kit_associated_token_account` package.

Status: the workspace tracks `js@v0.19.0` (`checkedCommit a33cf713bb43`); `clone:repos:status` verifies the pin.

## IDL diff

Comparing `idl.json` at `js@v0.18.0` and `js@v0.19.0`:

- The main SPL Token program IDL (`del(.additionalPrograms)`) is **byte-identical**. No generated SPL Token account, instruction, error, or type changes.
- Only `additionalPrograms[0]` (`associatedToken`) changed: it added `createAssociatedTokenWithArgs` (plus `createMode`) and updated `recoverNestedAssociatedToken` with an optional eighth readonly `nestedTokenProgram` account (for mixed-mint recovery) and optional `multiSigners`. Because `solana_kit_token` hides the generated `associatedToken` symbols and re-exports the handwritten `solana_kit_associated_token_account` package, those ATA updates live in `solana_kit_associated_token_account`.

## Ported

| Upstream change                                                                        | Dart counterpart                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| -------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `feat(js): add token transfer destination assertion (#190)`                            | Ported `assertValidTokenTransferDestination`, `InvalidTokenTransferDestinationError`, `InvalidTokenTransferDestinationReason`, and the sealed `InvalidTokenTransferDestinationDetails` hierarchy into `packages/solana_kit_token/lib/src/assert_valid_token_transfer_destination.dart`, with full unit tests covering all 9 rejection reasons, check ordering, Token-2022 extended account detection, and `FetchAccountConfig` forwarding.                        |
| `js: add p-ata ix clients (#214)` & `js: add omitRentSysvar option to p-ata ix (#215)` | Confirmed existing `getCreateAssociatedTokenWithArgsInstruction` in `solana_kit_associated_token_account` already matches the upstream 7-byte wire layout (discriminator `3`, `mode`, `bump`, `accountLength`) and optional 7th readonly `rentSysvar` account. Extended `getRecoverNestedAssociatedTokenInstruction` in `solana_kit_associated_token_account` with optional 8th readonly `nestedTokenProgram` and tests for both 7-account and 8-account lengths. |

## Upstream changes with no Dart counterpart

| Change                                                                                                                                                                       | Why there is nothing to port                                                                                                                                                                  |
| ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Rust program, interface docs, and `Cargo.toml` / `Cargo.lock` dependency audit bumps (`webpki`, `zstd-sys`, `openssl`, `quinn-udp`, `mollusk`, `url`, `serde_json`, `ecdsa`) | Rust workspace maintenance and docs only.                                                                                                                                                     |
| `clients/js/src/hooked.ts` Codama JS resolvers (`resolveAssociatedTokenBump`, `hasRecoverNestedMultiSigners`)                                                                | Codama JS client-generation hooks specific to the generated TypeScript builders; Dart serves ATA instructions via the explicit handwritten builders in `solana_kit_associated_token_account`. |
| `LICENSE` Apache 2.0 appendix and README Makefile targets                                                                                                                    | Repository documentation.                                                                                                                                                                     |

## Reference pin

`config/reference-repos.json` advanced `token` from tag `js@v0.18.0` (`checkedCommit 31646dce3df0`) to tag `js@v0.19.0` (`checkedCommit a33cf713bb43`).
