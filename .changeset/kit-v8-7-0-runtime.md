---
"solana_kit_transaction_confirmation": patch
"solana_kit_instruction_plans": patch
"solana_kit_transactions": patch
"solana_kit_offchain_messages": patch
"solana_kit_rpc_transport_http": patch
"solana_kit": patch
---

# Port `@solana/kit` v8.7.0 confirmation, packing, and decoding fixes

Blockhash confirmation now looks up the signature before reporting `BLOCK_HEIGHT_EXCEEDED`. Sequential message packing keeps packed instructions in order. Transaction decoding rejects duplicate signers and oversized signature counts. Offchain UTF-8 decoding preserves a leading BOM. Solana RPC requests may omit `params`. `getAbortablePromise` ignores a cancellation that arrives after the wrapped future has settled.
