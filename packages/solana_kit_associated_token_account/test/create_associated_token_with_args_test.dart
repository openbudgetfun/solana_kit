import 'dart:typed_data';

import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:test/test.dart';

const _payer = Address('11111111111111111111111111111111');
const _ata = Address('11111111111111111111111111111112');
const _owner = Address('11111111111111111111111111111113');
const _mint = Address('EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v');
const _system = Address('11111111111111111111111111111114');
const _token = Address('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA');
const _rent = Address('SysvarRent111111111111111111111111111111111');

void main() {
  group('CreateWithArgs wire format', () {
    final vectors = <(CreateAssociatedTokenWithArgsInstructionData, List<int>)>[
      (
        const CreateAssociatedTokenWithArgsInstructionData(
          mode: CreateAssociatedTokenMode.always,
        ),
        [3, 0, 0, 0, 0, 0, 0],
      ),
      (
        const CreateAssociatedTokenWithArgsInstructionData(
          mode: CreateAssociatedTokenMode.idempotent,
          bump: 253,
        ),
        [3, 1, 253, 0, 0, 0, 0],
      ),
      (
        const CreateAssociatedTokenWithArgsInstructionData(
          mode: CreateAssociatedTokenMode.always,
          accountLength: 0x04030201,
        ),
        [3, 0, 0, 1, 2, 3, 4],
      ),
      (
        const CreateAssociatedTokenWithArgsInstructionData(
          mode: CreateAssociatedTokenMode.idempotent,
          bump: 253,
          accountLength: 0x04030201,
        ),
        [3, 1, 253, 1, 2, 3, 4],
      ),
    ];

    for (final (data, bytes) in vectors) {
      test('round-trips $bytes', () {
        final codec = getCreateAssociatedTokenWithArgsInstructionDataCodec();

        expect(codec.encode(data), bytes);
        expect(codec.decode(Uint8List.fromList(bytes)), data);
        expect(data.hashCode, codec.decode(Uint8List.fromList(bytes)).hashCode);
      });
    }

    test('prints the data fields', () {
      const data = CreateAssociatedTokenWithArgsInstructionData(
        mode: CreateAssociatedTokenMode.always,
        bump: 255,
        accountLength: 165,
      );

      expect(
        data.toString(),
        contains('CreateAssociatedTokenWithArgsInstructionData'),
      );
      expect(data, isNot(equals(Object())));
      expect(
        data,
        isNot(
          const CreateAssociatedTokenWithArgsInstructionData(
            mode: CreateAssociatedTokenMode.idempotent,
            bump: 255,
            accountLength: 165,
          ),
        ),
      );
    });
  });

  group('CreateWithArgs validation', () {
    test('rejects a bump or account length of zero and other bad hints', () {
      expect(
        () => getCreateAssociatedTokenWithArgsInstructionDataEncoder().encode(
          const CreateAssociatedTokenWithArgsInstructionData(
            mode: CreateAssociatedTokenMode.always,
            bump: 0,
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => getCreateAssociatedTokenWithArgsInstructionDataEncoder().encode(
          const CreateAssociatedTokenWithArgsInstructionData(
            mode: CreateAssociatedTokenMode.always,
            bump: 256,
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => getCreateAssociatedTokenWithArgsInstructionDataEncoder().encode(
          const CreateAssociatedTokenWithArgsInstructionData(
            mode: CreateAssociatedTokenMode.always,
            accountLength: 0,
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => getCreateAssociatedTokenWithArgsInstructionDataEncoder().encode(
          const CreateAssociatedTokenWithArgsInstructionData(
            mode: CreateAssociatedTokenMode.always,
            accountLength: 0x100000000,
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => getCreateAssociatedTokenWithArgsInstructionDataEncoder().encode(
          const CreateAssociatedTokenWithArgsInstructionData(
            mode: CreateAssociatedTokenMode.always,
            discriminator: 4,
          ),
        ),
        throwsArgumentError,
      );
    });

    test('rejects a bad mode, a bad discriminator, and a bad length', () {
      final decoder = getCreateAssociatedTokenWithArgsInstructionDataDecoder();

      expect(
        () => decoder.decode(Uint8List.fromList([3, 2, 0, 0, 0, 0, 0])),
        throwsArgumentError,
      );
      expect(
        () => decoder.decode(Uint8List.fromList([4, 0, 0, 0, 0, 0, 0])),
        throwsArgumentError,
      );
      expect(
        () => decoder.decode(Uint8List.fromList([3, 0, 0, 0, 0, 0])),
        throwsArgumentError,
      );
      expect(
        () => decoder.decode(Uint8List.fromList([3, 0, 0, 0, 0, 0, 0, 0])),
        throwsArgumentError,
      );
    });
  });

  group('getCreateAssociatedTokenWithArgsInstruction', () {
    test('omits the rent sysvar unless the caller passes it', () {
      final withoutRent = getCreateAssociatedTokenWithArgsInstruction(
        programAddress: associatedTokenProgramAddress,
        payer: _payer,
        ata: _ata,
        owner: _owner,
        mint: _mint,
        systemProgram: _system,
        tokenProgram: _token,
        mode: CreateAssociatedTokenMode.idempotent,
        bump: 253,
      );
      final withRent = getCreateAssociatedTokenWithArgsInstruction(
        programAddress: associatedTokenProgramAddress,
        payer: _payer,
        ata: _ata,
        owner: _owner,
        mint: _mint,
        systemProgram: _system,
        tokenProgram: _token,
        mode: CreateAssociatedTokenMode.always,
        accountLength: 165,
        rentSysvar: _rent,
      );

      expect(withoutRent.accounts, hasLength(6));
      expect(withoutRent.accounts![0].role, AccountRole.writableSigner);
      expect(withoutRent.accounts![1].role, AccountRole.writable);
      expect(withoutRent.data, [3, 1, 253, 0, 0, 0, 0]);
      expect(withRent.accounts, hasLength(7));
      expect(withRent.accounts![6].address, _rent);
      expect(withRent.accounts![6].role, AccountRole.readonly);
      expect(
        parseCreateAssociatedTokenWithArgsInstruction(withRent).accountLength,
        165,
      );
      expect(
        parseCreateAssociatedTokenWithArgsInstruction(withoutRent).bump,
        253,
      );
    });

    test('account alias builds the same instruction', () {
      final direct = getCreateAssociatedTokenWithArgsInstruction(
        programAddress: ataProgramAddress,
        payer: _payer,
        ata: _ata,
        owner: _owner,
        mint: _mint,
        systemProgram: _system,
        tokenProgram: _token,
        mode: CreateAssociatedTokenMode.always,
      );
      final alias = getCreateAssociatedTokenAccountWithArgsInstruction(
        programAddress: ataProgramAddress,
        payer: _payer,
        ata: _ata,
        owner: _owner,
        mint: _mint,
        systemProgram: _system,
        tokenProgram: _token,
        mode: CreateAssociatedTokenMode.always,
      );

      expect(alias.programAddress, direct.programAddress);
      expect(alias.accounts, direct.accounts);
      expect(alias.data, direct.data);
      expect(
        AssociatedTokenInstruction.createAssociatedTokenWithArgs.name,
        'createAssociatedTokenWithArgs',
      );
    });

    test('parse rejects missing data', () {
      const instruction = Instruction(
        programAddress: associatedTokenProgramAddress,
      );

      expect(
        () => parseCreateAssociatedTokenWithArgsInstruction(instruction),
        throwsArgumentError,
      );
    });
  });
}
