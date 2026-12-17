# solana_kit_token

[![pub package](https://img.shields.io/pub/v/solana_kit_token.svg)](https://pub.dev/packages/solana_kit_token) [![website](https://img.shields.io/badge/website-solana__kit__docs-0A7EA4.svg)](https://openbudgetfun.github.io/solana_kit/reference/package-catalog#solana_kit_token) [![CI](https://github.com/openbudgetfun/solana_kit/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/openbudgetfun/solana_kit/actions/workflows/ci.yml) [![Coverage](https://codecov.io/gh/openbudgetfun/solana_kit/branch/main/graph/badge.svg?flag=solana_kit_token)](https://codecov.io/gh/openbudgetfun/solana_kit?flag=solana_kit_token)

SPL Token instruction builders, account decoders, codecs, and ergonomic helpers for the Solana Kit Dart SDK. ATA APIs from `solana_kit_associated_token_account` are re-exported for convenience.

<!-- {=packageInstallSection:"solana_kit_token"} -->

## Installation

Install the package directly:

```yaml
dependencies:
  "solana_kit_token": ^0.10.3
```

If your app uses several Solana Kit packages together, you can also depend on the umbrella package instead:

```bash
dart pub add solana_kit
```

Inside this monorepo, Dart workspace resolution uses the local package automatically.

<!-- {/packageInstallSection} -->

## Usage

Transfer tokens between accounts using the generated instruction builder:

```dart
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_token/solana_kit_token.dart';

void main() {
  const source = Address('_token_source_address_placeholder_');
  const destination = Address('token_dest_address_placeholder___');
  const authority = Address('authority_address_placeholder_');

  final ix = getTransferInstruction(
    programAddress: tokenProgramAddress,
    source: source,
    destination: destination,
    authority: authority,
    amount: BigInt.from(1000),
  );
  print(ix.programAddress);
}
```

Create a token account for a recipient using the re-exported ATA helper:

```dart
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_token/solana_kit_token.dart';

void main() {
  const payer = Address('payer_address_placeholder____');
  const owner = Address('owner_address_placeholder_____');
  const mint = Address('So11111111111111111111111111111111111111112');

  final ix = getCreateAssociatedTokenAccountInstruction(
    programAddress: associatedTokenProgramAddress,
    payer: payer,
    ata: Address('ata_address_placeholder________'),
    owner: owner,
    mint: mint,
    systemProgram: Address('11111111111111111111111111111111'),
    tokenProgram: tokenProgramAddress,
  );
  print(ix.programAddress);
}
```

Parse a transfer instruction back from its instruction data:

```dart
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_token/solana_kit_token.dart';

void main() {
  const source = Address('_token_source_address_placeholder_');
  const destination = Address('token_dest_address_placeholder___');
  const authority = Address('authority_address_placeholder_');

  final ix = getTransferInstruction(
    programAddress: tokenProgramAddress,
    source: source,
    destination: destination,
    authority: authority,
    amount: BigInt.from(1000),
  );

  final parsed = parseTransferInstruction(ix);
  print(parsed.amount);
}
```

## Key APIs

- `getTransferInstruction`, `getMintToInstruction`, `getApproveInstruction`, and other generated builders
- `getCreateAssociatedTokenAccountInstruction` (re-exported from ATA package)
- `parseTransferInstruction`, `parseMintToInstruction`, and other generated parsers
- `tokenProgramAddress` constant
- `getCreateMintInstructionPlan`, `getMintToAtaInstructionPlan`, `getTransferToAtaInstructionPlan`, `assertValidTokenTransferDestination` (ergonomic helpers)

## Re-exports

The full `solana_kit_associated_token_account` API surface is re-exported so callers can access ATA PDA helpers and instruction builders without adding a separate dependency.

## Mint creation safety

`getCreateMintInstructionPlan` keeps account creation and mint initialization in one atomic group. Use the transaction planner to keep both instructions together. If transaction limits require splitting this group, the standard executor rejects it before submitting either transaction, protecting the uninitialized mint.

## Migration notes (0.11.0)

Regenerating the SPL Token client with the current `codama-renderers-dart` generator introduces two intentional hardening changes:

1. **Fixed instruction discriminators**: Generated `*InstructionData` constructors no longer accept an explicit `discriminator:` named parameter; each instruction type hardcodes its canonical SPL Token tag.
2. **Exact account byte lengths**: Generated account decoders enforce exact SPL Token account sizes (`getMintDecoder()` requires `82` bytes, `getTokenDecoder()` requires `165` bytes, `getMultisigDecoder()` requires `355` bytes) and throw `SolanaErrorCode.codecsInvalidByteLength` on truncated or trailing bytes.

```dart
import 'dart:typed_data';

import 'package:solana_kit_token/solana_kit_token.dart';

void migrate(Uint8List splTokenBytes, Uint8List token2022Bytes) {
  // Remove explicit discriminator arguments:
  // Before: TransferInstructionData(discriminator: 3, amount: BigInt.from(10))
  final transferData = TransferInstructionData(amount: BigInt.from(10));

  // SPL Token accounts must have exact length (82 Mint, 165 Token, 355 Multisig):
  final token = getTokenDecoder().decode(splTokenBytes);

  // For Token-2022 extended accounts (>165 bytes), use solana_kit_token_2022
  // or slice the 165-byte base prefix before decoding with solana_kit_token:
  final baseToken = getTokenDecoder().decode(
    Uint8List.sublistView(token2022Bytes, 0, tokenSize),
  );
  print('${transferData.amount} ${token.amount} ${baseToken.amount}');
}
```

## Upstream reference

<!-- upstream-support:start -->
<!-- dprint-ignore -->
| `solana_kit_token` version | [`token`](https://github.com/solana-program/token) | Released                |
| -------------------------- | -------------------------------------------------- | ----------------------- |
| _next release_             | `js@v0.19.0`                                       | _unreleased_            |
| `0.10.1` – `0.10.3`        | `js@v0.18.0`                                       | 2026-11-01 – 2026-12-11 |
| `0.10.0`                   | `js@v0.17.0`                                       | 2026-10-12              |
| `0.8.2` – `0.9.0`          | `js@v0.16.1`                                       | 2026-09-06 – 2026-09-21 |
| `0.8.0` – `0.8.1`          | `js@v0.16.0`                                       | 2026-08-30              |
| `0.7.0` – `0.7.1`          | `js@v0.15.0`                                       | 2026-08-18 – 2026-08-19 |
| `0.5.2`                    | `js@v0.14.0`                                       | 2026-08-12              |
| `0.4.0` – `0.5.1`          | `js@v0.13.0`                                       | 2026-05-30 – 2026-06-03 |

<!-- upstream-support:end -->

Generated layer mirrors [solana-program/token](https://github.com/solana-program/token) at `js@v0.19.0`.
