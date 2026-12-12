# Upstream audit — solana-program/token-2022 js@v0.20.1 → js@v0.20.2

`js@v0.20.2` was published with 42 commits. The release is Rust program behavior, CLI, dependency-bump, and JS-client work; the program's `idl.json` is byte-identical between the tags (656,612 bytes, semantically equal), so no generated Dart code changes.

Status: the workspace tracks `js@v0.20.2` (`checkedCommit 0273c2438be4`); `clone:repos:status` verifies the pin.

## Output-neutrality proof

The Dart package is generated from the repo's `idl.json`. That file is byte-identical between `js@v0.20.1` and `js@v0.20.2`, and generating the package from each tag's `idl.json` in the same environment produces byte-identical output — verified directly by dual-pin generation. The committed package therefore already matches the new pin.

## Upstream changes and why there is nothing to port

| Change                                                                                                                                                                                         | Why there is nothing to port                                                                                                                                       |
| ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `[program] Normalize the confidential transfer auto-approve flag` (#1667)                                                                                                                      | Runtime instruction behavior inside the BPF program; the IDL (instructions, accounts, types, errors) is unchanged, so the generated Dart client is unaffected.     |
| `feat(js): add instruction-offset-proof confidential mint and burn plans for tx v1` (#1561), `fix(js-legacy)` fixes (#1612, #1610, #1544, #1613, #1671), idempotent-ATA program-id fix (#1567) | Changes to the TypeScript `clients/js` and `clients/js-legacy` packages, which the Dart port does not mirror — the Dart package is generated from the program IDL. |
| CLI work: confidential fee amounts (#1560), custom keys (#1535), memos (#1623), rotate-supply-elgamal-pubkey (#1645), bench removal (#1666), signatures printing (#1674)                       | The standalone CLI binary; not a surface the Dart port implements.                                                                                                 |
| Rust dependency bumps (`quinn-udp`, `libz-sys`, `mollusk-svm`/agave 4.4, `walkdir`), `url` audit (#1665)                                                                                       | Build/audit hygiene for the Rust workspace.                                                                                                                        |
| JS tooling bumps (`oxlint`, `oxfmt`, `vitest`, `rimraf`, `oxlint-tsgolint`, `test-case`)                                                                                                       | Dev tooling for the JS clients.                                                                                                                                    |
| Security-report portal note (#1633)                                                                                                                                                            | Repository documentation.                                                                                                                                          |

## Reference pin

`config/reference-repos.json` advanced `token-2022` from tag `js@v0.20.1` (`checkedCommit a2ef578666da`) to tag `js@v0.20.2` (`checkedCommit 0273c2438be4`).
