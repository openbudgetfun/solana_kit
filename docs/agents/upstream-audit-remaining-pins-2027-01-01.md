# Upstream audit — remaining pin wave (2027-01-01)

Four tracked references moved without a `@solana/kit` or `helius-sdk` release: stake `js@v0.11.1`, loader-v4 `b49f575`, account-compression `ac-mainnet-tag` at `d9c46a98`, and Squads v4 `8c41b259`. This note maps each move to its Dart counterpart.

Status: the workspace tracks those four pins (`checkedCommit`s below); `clone:repos:status` verifies each.

## Per-repo audit

| Repo                | Old → New pin               | IDL / program source                                                 | Dart impact                                                                                                                                     |
| ------------------- | --------------------------- | -------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| stake               | `js@v0.11.0` → `js@v0.11.1` | `idl.json` changes one deactivate-delinquent account doc string      | None. Generating `solana_kit_stake` at both tags produces identical output.                                                                     |
| loader-v4           | `76f8ce27` → `b49f575`      | `idl.json` byte-identical                                            | None. JS renderer now accepts `programAddress` as a string or `{ address }`; Dart `getWriteInstruction` already takes `Address programAddress`. |
| account-compression | `b229799e` → `d9c46a98`     | LICENSE only; program crates stay `0.3.3` / noop `0.2.0`             | None.                                                                                                                                           |
| squads-v4           | `af94153f` → `8c41b259`     | `SECURITY.md` only; program crate stays `2.1.0`; Shank IDL unchanged | None.                                                                                                                                           |

## Stake `js@v0.11.1`

The release contains dependency bumps, vote-account v5 processor support, and two client-facing changes:

- `interface: Fix the DeactivateDelinquent reference vote account docs (#648)` rewrites the IDL docs from "voted at least once" to "voted in each of" the last delinquent epochs. The Dart generated instruction files do not emit those account docs, and dual-pin generation of `solana_kit_stake` is byte-identical.
- `clients/js: Parse instructions that include sysvar accounts (#678)` adds JS parsers that strip older account lists containing Clock/Rent/stake-history sysvars before calling the generated parsers. Dart `parse*Instruction` helpers decode instruction data only and do not validate account lists, so older lists already parse.

Runtime vote v5 support is on-chain. The committed Dart generated client still differs from the current renderer; that is the pre-existing generated-client drift, and it is identical at both stake tags, so this pin advance does not regenerate the package.

## Loader-v4 `b49f575`

Three commits after `76f8ce27`: Codama JS renderer bump (`1ea51f3`), cargo-audit ignore (`580d882`), and the Apache 2.0 LICENSE appendix (`b49f575`, 2026-12-11). `idl.json` is byte-identical. The regenerated TypeScript instruction helpers accept `programAddress | { address }`. The handwritten Dart loader-v4 builders already take a required `Address programAddress`.

## Account-compression `d9c46a98`

One commit: `Fix LICENSE: restore Apache 2.0 formatting and appendix (#5)`. Program sources and crate versions are unchanged, so the committed `spl_account_compression-v0.3.3.so` and `noop-v0.2.0.so` artifacts remain the binaries for this pin.

## Squads v4 `8c41b259`

`SECURITY.md` gained a Known Issues section and later wording updates. The multisig Shank IDL and program crate `2.1.0` are unchanged, so the generated Dart client and `squads_multisig-v2.1.0.so` stay valid. `config/programs/README.md` records the new pin commit.

## Reference pins

`config/reference-repos.json` advanced:

- stake from tag `js@v0.11.0` (`checkedCommit ba25b6c883e0`) to tag `js@v0.11.1` (`checkedCommit 8fd8e40462c6`)
- loader-v4 from commit `76f8ce27d3bc` to commit `b49f57575b9b`
- account-compression `checkedCommit` from `b229799e395c` to `d9c46a98cb54` on branch `ac-mainnet-tag`
- squads-v4 from commit `af94153ff77a` to commit `8c41b259aea1`
