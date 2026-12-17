# Solana Attestation Service upstream audit

The reference advances from `5b64cf09843d` to [`ts-client-v2.1.0`](https://github.com/solana-foundation/solana-attestation-service/tree/3164299aac2c74c4925aada8643cb4531b5dbb55). The SHA-256 of `idl/solana_attestation_service.json` is `f0526b4ffe636c5d7be94a02bc05973682da170147c956aab3496548229e68de`.

## Wire compatibility

The IDL moved from Shank to Codama. Comparing both revisions confirms the same program address, 12 instruction discriminators, argument names, and 73 ordered account roles including signer and writable flags.

- `schemaMint`, `attestationMint`, `eventAuthority`, and `sasAuthority` are empty accounts that declare PDA seeds. The Dart package retains its seven handwritten PDA helpers and the 12 matching `AttestationServiceError` codes.
- The program writes a one-byte tag before each attestation, credential, and schema struct. The generator prepends that field and keeps schema account blobs as bytes.
- `createSchema` and `changeSchemaVersion` accept a u32-prefixed list of the 26 one-byte `SchemaDataType` variants in program order.
- `CloseAttestationEvent` represents the body after the eight-byte self-CPI tag `e445a52e51cb9a1d`. The body already includes event kind 0, the schema address, and the u32-prefixed attestation data.

The adapter preserves the camel-case program name in Dart error context. Running `node scripts/generate_program_packages.mjs --check --program=solana-attestation-service` against the pinned Codama IDL reproduced the committed Dart client byte for byte.

## Schema validation

The upstream TypeScript codec checks for duplicate field names before constructing the struct codec. Dart now rejects these schemas before a map can overwrite values. The TypeScript guard against `__proto__` is specific to JavaScript objects. Dart maps treat it as an ordinary string key. The Dart decoder already preserves non-UTF-8 string data as hex. The TypeScript package exports and module formats have no effect on the Dart API.
