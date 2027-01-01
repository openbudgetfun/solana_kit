---
"solana_kit_errors": minor
---

# Track `@solana/errors` v8.7.0

Adds `isSimulationError` and `jsonRpcServerErrorLeaderScheduleIdentityNotFound` (`-32022`). Preflight failures without simulation data now fill every simulation field with `null` and keep the server message. Known JSON-RPC codes without structured data also keep `__serverMessage`. Unknown numeric codes still surface as `malformedJsonRpcError` with the original payload.
