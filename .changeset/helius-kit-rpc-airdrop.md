---
"solana_kit_helius": minor
---

# Add shared Kit subscriptions and confirmed devnet airdrops

`HeliusClient.getKitRpcSubscriptions()` creates a standard Kit subscriptions client on first use. `helius.airdrop` requests devnet lamports, waits for the requested commitment (confirmed by default), and returns the signature. A cancellation token lets callers stop waiting.
