# Upstream audit — solana-mobile/mobile-wallet-adapter protocol-kit@3.0.2 → protocol-kit@3.0.3

`@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.3` was published on 2026-12-11 with 16 commits across the monorepo (the same commit carries `@solana-mobile/wallet-standard-mobile@0.7.2` and `@solana-mobile/mobile-wallet-adapter-protocol@3.0.3`).

Status: the workspace tracks `protocol-kit@3.0.3` (`checkedCommit e4e572545d98`); `clone:repos:status` verifies the pin.

## Dart impact

**None.** Every published package changelog in the release records only `"Rebuild with the updated build tooling. No functional changes."` Zero runtime source files changed under `js/packages/mobile-wallet-adapter-protocol`, `js/packages/mobile-wallet-adapter-protocol-kit`, or `js/packages/wallet-standard-mobile`.

## Upstream changes with no Dart counterpart

| Change                                                                                                                                         | Why there is nothing to port                       |
| ---------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------- |
| Build tooling and dev-dependency bumps (`eslint`, `prettier`, `vitest`, `vite`, `ws`, `@vitejs/plugin-react`, `agent-browser`, GitHub Actions) | Upstream JS build/CI tooling only.                 |
| `ci: publish npm packages from the production branch (#1855)` & `chore: version packages (#1874)`                                              | Upstream npm release automation and version bumps. |
| `test(example-web-app): run the confirmSignature deadline test on fake timers (#1872)`                                                         | Example web app test only.                         |

## Reference pin

`config/reference-repos.json` advanced `mobile-wallet-adapter` from tag `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.2` (`checkedCommit 2695142af520`) to tag `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.3` (`checkedCommit e4e572545d98`).
