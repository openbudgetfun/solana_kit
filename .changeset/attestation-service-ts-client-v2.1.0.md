---
"solana_kit_attestation_service": patch
---

# Reject duplicate attestation schema field names

The attestation codec now throws `ArgumentError` when a schema repeats a field name, preventing decoded values from overwriting each other. The client tracks Solana Attestation Service `ts-client-v2.1.0` and retains the existing Dart API and wire format.
