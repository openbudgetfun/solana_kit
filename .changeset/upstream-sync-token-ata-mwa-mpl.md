---
"solana_kit_associated_token_account": minor
"solana_kit_token": minor
"solana_kit_token_2022": patch
"solana_kit_mobile_wallet_adapter": patch
"solana_kit_mobile_wallet_adapter_protocol": patch
"solana_kit_mpl_token_metadata": patch
---

# Sync upstream Token, Token-2022, MWA, and Metaplex Token Metadata pins

- **`solana_kit_associated_token_account`**: Add optional eighth readonly `nestedTokenProgram` account and optional `multiSigners` list to `getRecoverNestedAssociatedTokenInstruction` (preserving 7/8-account single-owner layouts and roles, and for non-empty `multiSigners` marking `walletAddress` writable non-signer, populating slot 8 with readonly `nestedTokenProgram ?? tokenProgram`, and appending each multisig signer as `readonlySigner` in order), matching the p-ata instruction updates in `solana-program/token` `js@v0.19.0` and `solana-program/token-2022` `js@v0.21.0`. Confirm `getCreateAssociatedTokenWithArgsInstruction` matches the upstream wire layout and optional `rentSysvar` account.
- **`solana_kit_token`**: Advance the tracked `solana-program/token` pin from `js@v0.18.0` to `js@v0.19.0` (`checkedCommit a33cf713bb43`) and port `assertValidTokenTransferDestination` with `InvalidTokenTransferDestinationError` and typed `InvalidTokenTransferDestinationDetails`.
- **`solana_kit_token_2022`**: Advance the tracked `solana-program/token-2022` pin from `js@v0.20.2` to `js@v0.21.0` (`checkedCommit 1fffe42e6531`). The main Token-2022 IDL is identical; the p-ata `additionalPrograms` updates are provided through the re-exported `solana_kit_associated_token_account` package.
- **`solana_kit_mobile_wallet_adapter` / `solana_kit_mobile_wallet_adapter_protocol`**: Advance the tracked `solana-mobile/mobile-wallet-adapter` pin from `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.2` to `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.3` (`checkedCommit e4e572545d98`, carrying `@solana-mobile/wallet-standard-mobile@0.7.2` and `@solana-mobile/mobile-wallet-adapter-protocol@3.0.3`; upstream rebuild with no functional changes).
- **`solana_kit_mpl_token_metadata`**: Move the `metaplex-foundation/mpl-token-metadata` pin from commit `353d01be4af3` to official release tag `js@v4.0.0` (`checkedCommit 7ce760f9e010`; `idls/token_metadata.json` is byte-identical).
