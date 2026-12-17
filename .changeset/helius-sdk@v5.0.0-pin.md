---
"solana_kit_helius": major
---

# Track `helius-labs/helius-sdk` `v5.0.0`

The reference pin advances to `v5.0.0`. Upstream's major bump is driven by a breaking Sender change that the Dart package adopts (`major` intent shifts to `0.11.0` on `0.x`):

- **Breaking: Sender goes through the mainnet gateway** (#421). The regional Sender hosts are removed along with `SenderRegion`, `senderEndpoints`, `senderPingUrl`, and the `allowInsecureHttpForTesting` regional overrides. Sender submissions now target `https://mainnet.helius-rpc.com/fast` with a percent-encoded `api-key`, or a new HTTPS `HeliusConfig.senderUrl` proxy (whose query string survives and which may omit `apiKey` for Sender-only proxy usage while keeping API-key enforcement on all non-Sender APIs). A `SenderAccess` model resolves once at client construction, rejects cleartext/hostless/invalid URLs without leaking credentials, and guards `sendTransactionWithSender`, `broadcastTransaction`, and the auth payment helpers (`buildAndSendTokenTransfer`, `payUSDC`, `payWithMemo`, `payPaymentLink`, `signupAndPay`) before keypair loading, signing, or network calls on devnet or unavailable clients.
- **Tip ceiling** (#419): `determineTipSol` clamps the Jito-derived tip to `[tier minimum, maxTipLamports]` with a default ceiling of 10,000,000 lamports (0.01 SOL), falls back to the tier minimum on non-finite values, and throws before contacting the feed when the ceiling is below the tier minimum.
- **Tip floor cache and timeout** (#415): the tip floor now reads Jito's public feed, gives up after 2 seconds, caches fresh floors per endpoint for 15 seconds (3 seconds after failure), preserves fresher cached floors against late concurrent failures, and rejects implausible values — a stalled feed no longer hangs a send.
- **Concurrent smart transactions** (#414): `createSmartTransaction` runs the simulation, priority fee estimate, and blockhash fetch concurrently instead of sequentially.
- **`topLevelInstruction` filter** (#417): `GetTransfersByAddressConfig.topLevelInstruction` restricts transfers to a transaction's top-level instructions, excluding CPI transfers.
- **Wallet identity payload compatibility**: `Identity` and `ResolvedBatchIdentity` now parse official Helius Wallet API v4/v5 payloads (`address`, `type`, `name`, `category`, `tags`, and optional `inputDomain`) without requiring `socials`, expose `address`, `type`, `category`, and `tags` on `Identity`, validate `tags`/`socials`/unresolved invariants strictly, and preserve legacy `pfpUrl`/`domain`/`socials` profile fields when present.

Migration from the removed regional Sender helpers to the mainnet gateway or an HTTPS `senderUrl` proxy:

```dart
final helius = createHelius(HeliusConfig(apiKey: 'YOUR_HELIUS_API_KEY'));
final signature = await helius.transactions.sendTransactionWithSender(
  BroadcastTransactionRequest(transaction: signedBase64Tx),
  swqosOnly: true,
);

// Or configure a keyless HTTPS Sender proxy for Sender-only usage:
final proxyHelius = createHelius(
  HeliusConfig(senderUrl: 'https://proxy.example.com/fast'),
);
```

Upstream #416's additive `helius.airdrop` and `getKitRpcSubscriptions()` are tracked separately; each upstream change is mapped in `docs/agents/upstream-audit-solana_kit_helius-v5.0.0.md`.
