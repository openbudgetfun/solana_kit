---
"solana_kit_helius": patch
---

# Track `helius-labs/helius-sdk` `v5.0.1`

The reference pin advances to `v5.0.1`. The Dart client adopts the patch-level behavior that has a local counterpart:

- Caller-supplied REST, wallet, webhook, staking, enhanced, admin, auth, and developer-API path IDs are encoded as one URL path segment. Empty strings, `.`, and `..` are rejected so a value cannot change the request path.
- Parsed Streams deliver notifications that arrive with the subscribe acknowledgement, including after a reconnect resubscribe.
- Smart-transaction simulations include the compute-budget price and limit instructions in their final positions so small batches are not underestimated.
- Confirmation polling ends after the final status check even when the wait timer fires slightly early.
- `GetTransfersByAddressConfig.minContextSlot` serializes the new transfer-query filter.

Each upstream change is mapped in `docs/agents/upstream-audit-solana_kit_helius-v5.0.1.md`.
