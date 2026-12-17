# Upstream audit — solana-program/token-2022 js@v0.20.2 → js@v0.21.0

`js@v0.21.0` was published on 2026-12-14 with 11 commits. This note maps the release to its Dart counterparts across `solana_kit_token_2022` and the shared `solana_kit_associated_token_account` package.

Status: the workspace tracks `js@v0.21.0` (`checkedCommit 1fffe42e6531`); `clone:repos:status` verifies the pin.

## IDL diff

Comparing `idl.json` at `js@v0.20.2` and `js@v0.21.0`:

- The main Token-2022 program IDL (`del(.additionalPrograms)`) is **byte-identical**. No generated Token-2022 account, extension, instruction, error, or type changes.
- Only `additionalPrograms[0]` (`associatedToken`) changed: it added `createAssociatedTokenWithArgs` (plus `createMode`) and updated `recoverNestedAssociatedToken` with an optional eighth readonly `nestedTokenProgram` account (for mixed-mint recovery) and optional `multiSigners`. Because `solana_kit_token_2022` re-exports the canonical handwritten `solana_kit_associated_token_account` package, `scripts/generate_program_packages.mjs` strictly validates `additionalPrograms[0]` (identity, program address, instructions, PDAs, errors, defined types) and omits the redundant secondary program before rendering.
- Generator reproducibility: `packages/solana_kit_token_2022/lib/src/generated/` was regenerated against the pinned `js@v0.21.0` IDL, the redundant `associatedToken` files and barrel `hide` list were removed, and `node scripts/generate_program_packages.mjs --check --program=token-2022` passes cleanly.
- Public API compatibility: `packages/solana_kit_token_2022/lib/src/associated_token_instruction_compat.dart` preserves the 6 legacy ATA parser/identifier exports (`identifyAssociatedTokenInstruction`, `parseAssociatedTokenInstruction`, `ParsedAssociatedTokenInstruction`, `ParsedCreateAssociatedToken`, `ParsedCreateAssociatedTokenIdempotent`, `ParsedRecoverNestedAssociatedToken`) using canonical `solana_kit_associated_token_account` types/parsers and retaining the 3-variant sealed hierarchy while keeping `CreateAssociatedTokenWithArgs` (tag `3`) on its standalone `parseCreateAssociatedTokenWithArgsInstruction` parser.

## Ported

| Upstream change                    | Dart counterpart                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| ---------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `js: add p-ata ix clients (#1703)` | Confirmed existing `getCreateAssociatedTokenWithArgsInstruction` in `solana_kit_associated_token_account` already matches the upstream 7-byte wire layout (discriminator `3`, `mode`, `bump`, `accountLength`) and optional 7th readonly `rentSysvar` account. Extended `getRecoverNestedAssociatedTokenInstruction` in `solana_kit_associated_token_account` with optional `nestedTokenProgram` and `multiSigners` (preserving 7/8-account single-owner layouts and roles, and for non-empty `multiSigners` setting `walletAddress` writable non-signer, slot 8 readonly `nestedTokenProgram ?? tokenProgram`, and trailing `readonlySigner` accounts in order), with regression tests covering all modes. |

## Upstream changes with no Dart counterpart

| Change                                                                                                                                                                   | Why there is nothing to port                                            |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------- |
| `[interface] Give the confidential transfer account approval flag its own type (#1672)`                                                                                  | Rust interface type refinement; the serialized IDL layout is unchanged. |
| `fix(js-legacy): map non-transferable mints to two account extensions (#1681)` & `docs(js-legacy)` (#1675)                                                               | Legacy `@solana/spl-token` client outside the Dart port's scope.        |
| `spl-token-client v0.22.0`, `spl-token-cli v6.0.0`, `@codama/renderers-rust` bump (#1690), `serde_json` / `RUSTSEC-2026-0620` audit bumps, Apache 2.0 `LICENSE` appendix | Rust/CLI releases and repo hygiene only.                                |

## Reference pin

`config/reference-repos.json` advanced `token-2022` from tag `js@v0.20.2` (`checkedCommit 0273c2438be4`) to tag `js@v0.21.0` (`checkedCommit 1fffe42e6531`).
