---
"solana_kit_surfpool": patch
---

# Bind a dedicated TPU QUIC port per Surfnet

Surfpool 1.10 binds a TPU QUIC listener on a fixed default port (`8004`), so a second concurrent Surfnet exited with `TPU QUIC port 8004 is already in use` and every test that started one failed during setup. Each Surfnet now allocates its own free UDP port and passes it as `--tpu-quic-port`, mirroring the existing Studio-port handling. `SurfnetConfig.tpuQuicPort` pins the port explicitly when a test needs a fixed one.
