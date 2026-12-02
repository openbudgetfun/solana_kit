---
"solana_kit_keys": patch
---

# Lock Ed25519 small-order signature regression tests

`verifySignature` tests now cover the all-zero address `11111111111111111111111111111111` and the identity point, including the trivial forgery that `ed25519_edwards` accepts. Verification behavior is unchanged.
