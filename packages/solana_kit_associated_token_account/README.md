# solana_kit_associated_token_account

[![pub package](https://img.shields.io/pub/v/solana_kit_associated_token_account.svg)](https://pub.dev/packages/solana_kit_associated_token_account) [![website](https://img.shields.io/badge/website-solana__kit__docs-0A7EA4.svg)](https://openbudgetfun.github.io/solana_kit/reference/package-catalog#solana_kit_associated_token_account) [![CI](https://github.com/openbudgetfun/solana_kit/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/openbudgetfun/solana_kit/actions/workflows/ci.yml) [![Coverage](https://codecov.io/gh/openbudgetfun/solana_kit/branch/main/graph/badge.svg?flag=solana_kit_associated_token_account)](https://codecov.io/gh/openbudgetfun/solana_kit?flag=solana_kit_associated_token_account)

Handwritten Associated Token Account (ATA) client for the Solana Kit Dart SDK.

This package exposes the canonical ATA program address, PDA derivation helpers, and typed instruction builders shared by `solana_kit_token` and `solana_kit_token_2022`.

## Usage

```dart
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart';

Future<void> main() async {
  const owner = Address('11111111111111111111111111111111');
  const mint = Address('EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v');
  const tokenProgram = Address('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA');

  final ata = getAssociatedTokenAddressSync(
    owner: owner,
    tokenProgram: tokenProgram,
    mint: mint,
  );

  print(ata.value);
}
```

## CreateWithArgs

`getCreateAssociatedTokenWithArgsInstruction` builds discriminator 3 (SIMD-0567). The program address is still `associatedTokenProgramAddress`. Pass a bump from `findAssociatedTokenPdaSync` when you have one; the builder does not derive it. A bump or account length of 0 is rejected because that byte means the hint is absent. The rent sysvar is optional and is omitted unless you pass `rentSysvar`.

The cluster accepts CreateWithArgs only after `replace_ata_with_p_ata` (`pata6uFabFDejC1U7rpmFj9s1FhmiPyWk6D51U1ksx3`) activates. `getCreateAssociatedTokenInstruction` and `getCreateAssociatedTokenIdempotentInstruction` are unchanged.

`getRecoverNestedAssociatedTokenInstruction` also accepts an optional eighth readonly `nestedTokenProgram` account for mixed-mint recovery where the nested token account belongs to a different token program than the owner token account, and an optional `multiSigners` list for multisig wallet recovery (marking `walletAddress` writable non-signer, populating slot 8 with `nestedTokenProgram ?? tokenProgram`, and appending each multisig signer as a readonly signer in order).

```dart
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart';

void main() {
  const owner = Address('11111111111111111111111111111111');
  const mint = Address('EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v');
  const tokenProgram = Address('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA');
  final (ata, bump) = findAssociatedTokenPdaSync(
    seeds: AssociatedTokenSeeds(
      owner: owner,
      tokenProgram: tokenProgram,
      mint: mint,
    ),
  );

  final instruction = getCreateAssociatedTokenWithArgsInstruction(
    programAddress: associatedTokenProgramAddress,
    payer: owner,
    ata: ata,
    owner: owner,
    mint: mint,
    systemProgram: const Address('11111111111111111111111111111111'),
    tokenProgram: tokenProgram,
    mode: CreateAssociatedTokenMode.idempotent,
    bump: bump,
  );

  print(instruction.data);
}
```

## Upstream reference

<!-- upstream-support:start -->
<!-- dprint-ignore -->
| `solana_kit_associated_token_account` version | [`associated-token-account`](https://github.com/solana-program/associated-token-account) | Released                |
| --------------------------------------------- | ---------------------------------------------------------------------------------------- | ----------------------- |
| `0.4.0` – `0.9.3`                             | `program@v8.0.0`                                                                         | 2026-05-30 – 2026-12-11 |

<!-- upstream-support:end -->
