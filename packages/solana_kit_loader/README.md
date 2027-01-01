# solana_kit_loader

[![pub package](https://img.shields.io/pub/v/solana_kit_loader.svg)](https://pub.dev/packages/solana_kit_loader) [![website](https://img.shields.io/badge/website-solana__kit__docs-0A7EA4.svg)](https://openbudgetfun.github.io/solana_kit/reference/package-catalog#solana_kit_loader) [![CI](https://github.com/openbudgetfun/solana_kit/actions/workflows/ci.yml/badge.svg)](https://github.com/openbudgetfun/solana_kit/actions/workflows/ci.yml) [![codecov](https://codecov.io/gh/openbudgetfun/solana_kit/branch/main/graph/badge.svg)](https://codecov.io/gh/openbudgetfun/solana_kit)

Dart helpers for Solana's BPF Loader v3 (Upgradeable) and Loader v4 programs.

## Usage

```dart
import 'dart:typed_data';

import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_loader/solana_kit_loader.dart';

final instruction = getWriteInstruction(
  programAddress: solanaLoaderV3ProgramProgramAddress,
  bufferAccount: const Address('11111111111111111111111111111111'),
  bufferAuthority: const Address('11111111111111111111111111111112'),
  offset: 0,
  bytes: Uint8List.fromList([1, 2, 3]),
);
```

## Key APIs

- Program constants: `solanaLoaderV3ProgramProgramAddress`, `bpfLoaderUpgradeableProgramAddress`, and `loaderV4ProgramAddress`.
- Generated Loader v3 instructions: initialize buffer, write, deploy with max data length, upgrade, set authority, close, extend program, and checked authority update.
- Handwritten Loader v3 account-header codecs: `BufferAccount` and `ProgramDataAccount`.
- Loader v4 instructions: write, truncate, deploy, retract, transfer authority, and finalize.
- Handwritten Loader v4 account-header codec: `ProgramStateAccount`.
- Planning helpers: `getDeployProgramInstructionPlan` and `getUpgradeProgramInstructionPlan` chunk program bytes into loader writes before the deploy or upgrade instruction.

## Uploading programs

Prepare the buffer and program accounts before running the planning helpers. Their sequential plans allow buffer writes to span transactions. The final deploy or upgrade executes after all writes succeed, so normal program binaries work with the standard transaction planner and executor. If a write fails, the existing program remains unchanged and the prepared buffer can be reused or closed.

The helpers upload the ELF bytes you supply. They do not rewrite the sBPF version header. Once `disable_sbpf_v0_v1_v2_deployment` (SIMD-0500, `B8JJXCy5amZyWG9r7EnUYLwzXSXTxG7GZ1qZ1qggo83g`) is active, a new Loader v3 deploy or upgrade, and Loader v4 finalization, must be an sBPF v3 program. Programs that are already deployed as sBPF v0, v1, or v2 keep executing. Build new programs with platform-tools that target sBPF v3 (`enable_sbpf_v3_deployment_and_execution`, `5cC3foj77CWun58pC51ebHFUWavHWKarWyR5UUik7dnC`).

## Upstream reference

<!-- upstream-support:start -->
<!-- dprint-ignore -->
| `solana_kit_loader` version | [`loader-v3`](https://github.com/solana-program/loader-v3)<br />[`loader-v4`](https://github.com/solana-program/loader-v4) | Released                |
| --------------------------- | -------------------------------------------------------------------------------------------------------------------------- | ----------------------- |
| _next release_              | `js@v0.8.0`<br />`b49f57575b9b`                                                                                            | _unreleased_            |
| `0.6.1` – `0.6.3`           | `js@v0.8.0`<br />`76f8ce27d3bc`                                                                                            | 2026-11-01 – 2026-12-11 |
| `0.6.0`                     | `js@v0.7.0`<br />`76f8ce27d3bc`                                                                                            | 2026-10-12              |
| `0.5.0`                     | `js@v0.6.1`<br />`5bb854dbd2b6`                                                                                            | 2026-09-21              |
| `0.4.2` – `0.4.3`           | `js@v0.6.1`<br />`4f62fb2e25c8`                                                                                            | 2026-09-06 – 2026-09-12 |
| `0.4.0` – `0.4.1`           | `js@v0.6.0`<br />`4f62fb2e25c8`                                                                                            | 2026-08-30              |
| `0.3.0` – `0.3.1`           | `js@v0.5.0`<br />`1d6335be`                                                                                                | 2026-08-18 – 2026-08-19 |
| `0.1.1`                     | `js@v0.4.0`<br />`5df834d`                                                                                                 | 2026-08-12              |
| `0.1.0`                     | `js@v0.3.0`<br />`5df834d`                                                                                                 | 2026-06-01              |

<!-- upstream-support:end -->
