# Reference repos

Clone or update reference repos with:

```bash
clone:repos
```

Check whether your local clones still match the configured refs with:

```bash
clone:repos:status
```

Reference repo definitions live in [`config/reference-repos.json`](../../config/reference-repos.json). They are cloned under `.repos/`.

## Config-driven workflow

`clone:repos` reads the JSON file and applies each configured ref:

- `branch` — clones or fast-forwards a named branch
- `tag` — clones or checks out a pinned tag
- `commit` — clones or checks out a pinned commit hash

When you need to update an upstream pin, change the JSON config first instead of editing `devenv.nix` directly.

## Core SDK references

- `.repos/kit` — upstream TypeScript source from `anza-xyz/kit`, pinned to tag `v8.6.0` (last checked `37301ae0f2e8`)
- `.repos/mobile-wallet-adapter` — Solana Mobile Wallet Adapter reference from `solana-mobile/mobile-wallet-adapter`, pinned to tag `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.3` (last checked `e4e572545d98`)
- `.repos/helius-labs/helius-sdk` — Helius SDK reference from `helius-labs/helius-sdk`, pinned to the v4.0.0 release tag (last checked `022dbf028f9e`)

### Retired comparison-only references

- `espresso-cash-public` — retired from `config/reference-repos.json` (`clone:repos`) on 2026-12-17 after both `brij-digital/espresso-cash-public` and the former `espresso-cash/espresso-cash-public` returned GitHub HTTP 404. It was a comparison-only Dart reference with no generated package; historical rows (last checked `master` @ `77150680d6bf`) remain preserved in `config/upstream-versions.json`.

## solana-program/* references

Each program repo is pinned to a specific tag or commit in `config/reference-repos.json`. When a new version ships upstream, update the config, run `clone:repos`, regenerate the affected package with `codama-renderers-dart`, bump the package version, and add a changeset.

| Path                                                  | Repo                                                                                                            | Pinned version                             | Used by                                                                                |
| ----------------------------------------------------- | --------------------------------------------------------------------------------------------------------------- | ------------------------------------------ | -------------------------------------------------------------------------------------- |
| `.repos/solana-program/system`                        | [solana-program/system](https://github.com/solana-program/system)                                               | `js@v0.16.0`                               | `solana_kit_system` (#131)                                                             |
| `.repos/solana-program/token`                         | [solana-program/token](https://github.com/solana-program/token)                                                 | `js@v0.19.0`                               | `solana_kit_token`                                                                     |
| `.repos/solana-program/token-2022`                    | [solana-program/token-2022](https://github.com/solana-program/token-2022)                                       | `js@v0.21.0`                               | `solana_kit_token_2022`                                                                |
| `.repos/solana-foundation/subscriptions`              | [solana-foundation/subscriptions](https://github.com/solana-foundation/subscriptions)                           | `ts-client-v0.5.0`                         | `solana_kit_subscriptions`                                                             |
| `.repos/solana-program/associated-token-account`      | [solana-program/associated-token-account](https://github.com/solana-program/associated-token-account)           | `program@v8.0.0`                           | `solana_kit_associated_token_account` (#132) — handwritten, use as interface reference |
| `.repos/solana-program/address-lookup-table`          | [solana-program/address-lookup-table](https://github.com/solana-program/address-lookup-table)                   | `js@v0.16.0`                               | `solana_kit_address_lookup_table` (#134)                                               |
| `.repos/solana-program/memo`                          | [solana-program/memo](https://github.com/solana-program/memo)                                                   | `js@v0.16.0`                               | `solana_kit_memo` (#135)                                                               |
| `.repos/solana-program/compute-budget`                | [solana-program/compute-budget](https://github.com/solana-program/compute-budget)                               | `js@v0.20.0`                               | `solana_kit_compute_budget` (#133)                                                     |
| `.repos/solana-program/stake`                         | [solana-program/stake](https://github.com/solana-program/stake)                                                 | `js@v0.11.0`                               | `solana_kit_stake` (#136)                                                              |
| `.repos/solana-program/config`                        | [solana-program/config](https://github.com/solana-program/config)                                               | `solana-config-program-client@v1.1.0`      | `solana_kit_config` (#137)                                                             |
| `.repos/solana-program/account-compression`           | [solana-program/account-compression](https://github.com/solana-program/account-compression)                     | branch `ac-mainnet-tag`                    | `solana_kit_spl_account_compression` (#131)                                            |
| `.repos/solana-program/loader-v3`                     | [solana-program/loader-v3](https://github.com/solana-program/loader-v3)                                         | `js@v0.8.0`                                | `solana_kit_loader` (#138)                                                             |
| `.repos/solana-program/loader-v4`                     | [solana-program/loader-v4](https://github.com/solana-program/loader-v4)                                         | commit `76f8ce27` (2026-09-26, no tag yet) | `solana_kit_loader` (#138)                                                             |
| `.repos/metaplex-foundation/mpl-bubblegum`            | [metaplex-foundation/mpl-bubblegum](https://github.com/metaplex-foundation/mpl-bubblegum)                       | tag `release/bubblegum@2.0.0`              | `solana_kit_mpl_bubblegum` (#131); Anchor IDL at `idls/bubblegum.json`                 |
| `.repos/metaplex-foundation/mpl-token-metadata`       | [metaplex-foundation/mpl-token-metadata](https://github.com/metaplex-foundation/mpl-token-metadata)             | tag `js@v4.0.0`                            | `solana_kit_mpl_token_metadata`; Shank IDL at `idls/token_metadata.json`               |
| `.repos/metaplex-foundation/mpl-core`                 | [metaplex-foundation/mpl-core](https://github.com/metaplex-foundation/mpl-core)                                 | tag `release/core@0.15.3`                  | `solana_kit_mpl_core`; Shank IDL at `idls/mpl_core.json`                               |
| `.repos/Squads-Protocol/v4`                           | [Squads-Protocol/v4](https://github.com/Squads-Protocol/v4)                                                     | commit `af94153f`                          | `solana_kit_squads`; multisig Shank IDL                                                |
| `.repos/solana-foundation/solana-attestation-service` | [solana-foundation/solana-attestation-service](https://github.com/solana-foundation/solana-attestation-service) | commit `5b64cf09` (2026-09-01, no tag yet) | `solana_kit_attestation_service`; Shank IDL at `idl/solana_attestation_service.json`   |

## Updating a pinned version

For the `kit` repository specifically, the scheduled `upstream-version-sync` workflow automates steps 1–2 and the version tables: when npm publishes a new stable `@solana/kit`, it opens a draft pull request with the pin updates and a changeset (driven by `scripts/sync_upstream_kit_release.dart`). Merge it only after the upstream audit and a passing `upstream:parity`.

1. Find the new upstream tag or commit.
2. Update `config/reference-repos.json`.
3. Run `clone:repos` to fetch the new revision.
4. Run `clone:repos:status` to confirm your local clones match the config.
5. Re-run the Codama generator or handwritten implementation work for the affected package.
6. If the program has a committed `.so` artifact (see `config/programs/README.md`), rebuild it with `build:program-artifacts` and update the artifact version in `config/programs/artifacts.json` if the program crate version changed.
7. Review the diff, bump the package version, and add a changeset.
