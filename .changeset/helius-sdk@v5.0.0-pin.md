---
"solana_kit_helius": minor
---

# Track `helius-labs/helius-sdk` `v5.0.0`

The reference pin advances to `v5.0.0`. Upstream's major bump is driven by a behavioral break that the Dart package adopts (breaking while on 0.x, hence the minor bump):

- **Breaking: Sender goes through the mainnet gateway** (#421). The regional Sender hosts are removed along with `SenderRegion`, `senderEndpoints`, `senderPingUrl`, and the `allowInsecureHttpForTesting` regional overrides. Sender submissions now target `https://mainnet.helius-rpc.com/fast` with the API key, or a new `HeliusConfig.senderUrl` proxy (whose query string survives and which may add the key server-side). A `SenderAccess` model resolves once at client construction and the Sender helpers throw at call time before any request on a devnet client or a client with neither an API key nor a `senderUrl`. `payUSDC`, `payWithMemo`, `payPaymentLink`, and `TokenTransferParams` thread `apiKey`/`senderUrl` through to the submission.
- **Tip ceiling** (#419): `determineTipSol` clamps the Jito-derived tip to `[tier minimum, maxTipLamports]` with a default ceiling of 10,000,000 lamports (0.01 SOL); a ceiling below the tier minimum throws before the feed is contacted.
- **Tip floor cache and timeout** (#415): the tip floor now reads Jito's public feed, gives up after 2 seconds, caches fresh floors for 15 seconds (3 seconds after failure), and rejects implausible values — a stalled feed no longer hangs a send.
- **Concurrent smart transactions** (#414): `createSmartTransaction` runs the simulation, priority fee estimate, and blockhash fetch concurrently instead of sequentially.
- **`topLevelInstruction` filter** (#417): `GetTransfersByAddressConfig.topLevelInstruction` restricts transfers to a transaction's top-level instructions, excluding CPI transfers.

Deferred to the next sync: upstream #416's additive `helius.airdrop` and `getKitRpcSubscriptions()`. Each upstream change is mapped in `docs/agents/upstream-audit-solana_kit_helius-v5.0.0.md`.
