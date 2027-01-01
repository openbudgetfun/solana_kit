---
"solana_kit_rpc": patch
"solana_kit_rpc_api": minor
"solana_kit_rpc_subscriptions": patch
"solana_kit_rpc_types": minor
"solana_kit_rpc_subscriptions_api": minor
---

# Port `@solana/kit` v8.7.0 RPC and subscription options

Adds the RPC-spec request and response surface from `@solana/kit` v8.7.0: `tokenAccountState` filters, `instructionDataEncoding`, `sortResults`, extra `minContextSlot` / `commitment` options, `recentBlockhash` on `requestAirdrop`, `keyByVoteAccount`, `innerInstructionsEncoding`, notification `dataSlice`, typed `apiVersion`, and `loadedAccountsDataSize`. Vote notifications and the `allWithVotes` logs filter are deprecated to match Agave 4.5/5.0.
