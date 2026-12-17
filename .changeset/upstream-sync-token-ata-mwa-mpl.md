---
"solana_kit_associated_token_account": minor
"solana_kit_token": major
"solana_kit_token_2022": major
"solana_kit_mobile_wallet_adapter": patch
"solana_kit_mobile_wallet_adapter_protocol": patch
"solana_kit_mpl_token_metadata": patch
---

# Sync upstream Token, Token-2022, MWA, and Metaplex Token Metadata pins

- **`solana_kit_associated_token_account`**: Add optional eighth readonly `nestedTokenProgram` account and optional `multiSigners` list to `getRecoverNestedAssociatedTokenInstruction` (preserving 7/8-account single-owner layouts and roles, and for non-empty `multiSigners` marking `walletAddress` writable non-signer, populating slot 8 with readonly `nestedTokenProgram ?? tokenProgram`, and appending each multisig signer as `readonlySigner` in order), matching the p-ata instruction updates in `solana-program/token` `js@v0.19.0` and `solana-program/token-2022` `js@v0.21.0`. Confirm `getCreateAssociatedTokenWithArgsInstruction` matches the upstream wire layout and optional `rentSysvar` account.
- **`solana_kit_token`** (**breaking**): Advance the tracked `solana-program/token` pin from `js@v0.18.0` to `js@v0.19.0` (`checkedCommit a33cf713bb43`), port `assertValidTokenTransferDestination` with `InvalidTokenTransferDestinationError` and typed `InvalidTokenTransferDestinationDetails`, and regenerate the SPL Token client with the current `codama-renderers-dart` generator (omitting the redundant `associatedToken` secondary program since canonical ATA exports come from `solana_kit_associated_token_account`). Generated `*InstructionData` constructors now fix their discriminator internally (no `discriminator:` named parameter), and generated SPL Token account decoders enforce exact byte lengths (`getMintDecoder()` 82 bytes, `getTokenDecoder()` 165 bytes, `getMultisigDecoder()` 355 bytes), throwing `SolanaErrorCode.codecsInvalidByteLength` on shorter or trailing bytes:

```dart
// Before:
final legacyTransferData = TransferInstructionData(
  discriminator: 3,
  amount: BigInt.from(10),
);
final legacyExtended = getTokenDecoder().decode(token2022AccountBytes);

// After:
final transferData = TransferInstructionData(amount: BigInt.from(10));
// For SPL Token accounts (exact 165 bytes; Mint is 82, Multisig is 355):
final splAccount = getTokenDecoder().decode(splTokenAccountBytes);
// For Token-2022 extended accounts (>165 bytes), use solana_kit_token_2022 or
// slice the base 165-byte SPL Token prefix:
final basePrefix = getTokenDecoder().decode(
  Uint8List.sublistView(token2022AccountBytes, 0, tokenSize),
);
```

- **`solana_kit_token_2022`** (**breaking**): Advance the tracked `solana-program/token-2022` pin from `js@v0.20.2` to `js@v0.21.0` (`checkedCommit 1fffe42e6531`) and regenerate with `additionalPrograms.associatedToken` omitted while keeping the main Token-2022 IDL identical and serving p-ata updates from the re-exported `solana_kit_associated_token_account` package. `identifyAssociatedTokenInstruction`, `parseAssociatedTokenInstruction`, `ParsedAssociatedTokenInstruction`, `ParsedCreateAssociatedToken`, `ParsedCreateAssociatedTokenIdempotent`, and `ParsedRecoverNestedAssociatedToken` remain exported, with exact 1-byte payload validation preserved for legacy tags `0`–`2`, but their return type and fields now map to the canonical public `solana_kit_associated_token_account` types (including the 4-value `AssociatedTokenInstruction` enum) instead of the previously hidden generated 3-tag enum and private generated `*InstructionData` classes. Migrate any runtime type checks or switches on `AssociatedTokenInstruction` to the canonical public types, and parse discriminator `3` (`CreateAssociatedTokenWithArgs`) via the standalone `parseCreateAssociatedTokenWithArgsInstruction` parser:

```dart
// Canonical public ATA types from solana_kit_token_2022 / solana_kit_associated_token_account:
final legacyParsed = parseAssociatedTokenInstruction(legacyAtaIx);
final CreateAssociatedTokenInstructionData createData =
    (legacyParsed as ParsedCreateAssociatedToken).data;

// Tag 3 (CreateAssociatedTokenWithArgs) uses its standalone parser:
final withArgsData = parseCreateAssociatedTokenWithArgsInstruction(withArgsIx);
```

- **`solana_kit_mobile_wallet_adapter` / `solana_kit_mobile_wallet_adapter_protocol`**: Advance the tracked `solana-mobile/mobile-wallet-adapter` pin from `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.2` to `@solana-mobile/mobile-wallet-adapter-protocol-kit@3.0.3` (`checkedCommit e4e572545d98`, carrying `@solana-mobile/wallet-standard-mobile@0.7.2` and `@solana-mobile/mobile-wallet-adapter-protocol@3.0.3`; upstream rebuild with no functional changes).
- **`solana_kit_mpl_token_metadata`**: Move the `metaplex-foundation/mpl-token-metadata` pin from commit `353d01be4af3` to official release tag `js@v4.0.0` (`checkedCommit 7ce760f9e010`; `idls/token_metadata.json` is byte-identical).
