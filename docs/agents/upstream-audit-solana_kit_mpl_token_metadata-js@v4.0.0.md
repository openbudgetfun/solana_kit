# Upstream audit — metaplex-foundation/mpl-token-metadata 353d01be → js@v4.0.0

`js@v4.0.0` was published on 2026-11-10, 6 commits ahead of the previous commit pin `353d01be4af3`. This moves `mpl-token-metadata` from a raw commit pin to an official immutable release tag.

Status: the workspace tracks `js@v4.0.0` (`checkedCommit 7ce760f9e010`); `clone:repos:status` verifies the pin.

## Output-neutrality proof

The Dart package is generated from the Shank IDL at `idls/token_metadata.json`. That file is **byte-identical** between `353d01be4af3018e1daf49d0cd35ba9f731d9c9c` and tag `js@v4.0.0` (`7ce760f9e010cb9819ffd7dd86986a44691bd1f8`): 178,015 bytes, SHA-256 `58f1a1397a1e4f6c671d2a3bf8f6e9465eedd8abb0025c943d42030180ff411f`. No generated Dart accounts, instructions, errors, or types change.

## Upstream changes with no Dart counterpart

| Change                                                                                                                                     | Why there is nothing to port                                                                                                                    |
| ------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| `feat(js): ship tree-shakeable ESM + CJS builds, on mpl-toolbox ^0.12.0 (#195)`                                                            | TypeScript/JavaScript bundler configuration (`rollup.config.mjs`, `tsconfig*.json`, `package.json`, `pnpm-lock.yaml`) and JS test updates only. |
| `Modernize CI to match mpl-core (#194)`                                                                                                    | GitHub Actions workflow modernization only.                                                                                                     |
| Dependency bumps (`body-parser` CVE-2026-111181 #191, `js-yaml` #192, `brace-expansion` #193) and `chore: release JS client v4.0.0 (#196)` | Upstream JS lockfile/package version updates only.                                                                                              |

## Reference pin

`config/reference-repos.json` advanced `mpl-token-metadata` from commit `353d01be4af3018e1daf49d0cd35ba9f731d9c9c` to tag `js@v4.0.0` (`checkedCommit 7ce760f9e010cb9819ffd7dd86986a44691bd1f8`).
