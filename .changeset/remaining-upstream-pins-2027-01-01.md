---
"solana_kit_stake": patch
"solana_kit_loader": patch
"solana_kit_spl_account_compression": patch
"solana_kit_squads": patch
---

# Track remaining upstream pin moves

The reference pins advance to the latest published stake client and the current moving refs for loader-v4, account-compression, and Squads v4:

- **`solana_kit_stake`**: `solana-program/stake` `js@v0.11.0` → `js@v0.11.1` (`checkedCommit 8fd8e40462c6`). The IDL doc-string change and JS sysvar-account parsers do not change generated Dart output or the handwritten helpers.
- **`solana_kit_loader`**: loader-v4 commit `76f8ce27d3bc` → `b49f57575b9b`. `idl.json` is byte-identical; the handwritten Dart builders already take `programAddress`.
- **`solana_kit_spl_account_compression`**: `ac-mainnet-tag` `b229799e395c` → `d9c46a98cb54`. The move is LICENSE-only.
- **`solana_kit_squads`**: Squads v4 commit `af94153ff77a` → `8c41b259aea1`. The move is `SECURITY.md`-only; the Shank IDL is unchanged.

Each pin is mapped in `docs/agents/upstream-audit-remaining-pins-2027-01-01.md`.
