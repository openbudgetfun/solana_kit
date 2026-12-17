import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:test/test.dart';

void main() {
  const payer = Address('11111111111111111111111111111111');
  const ata = Address('11111111111111111111111111111112');
  const owner = Address('11111111111111111111111111111113');
  const mint = Address('EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v');
  const systemProgram = Address('11111111111111111111111111111114');
  const tokenProgram = Address('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA');

  group('getCreateAssociatedTokenInstruction', () {
    test('builds the expected accounts and discriminator', () {
      final instruction = getCreateAssociatedTokenInstruction(
        programAddress: associatedTokenProgramAddress,
        payer: payer,
        ata: ata,
        owner: owner,
        mint: mint,
        systemProgram: systemProgram,
        tokenProgram: tokenProgram,
      );

      expect(instruction.programAddress, associatedTokenProgramAddress);
      expect(instruction.accounts, hasLength(6));
      expect(instruction.accounts![0].role, AccountRole.writableSigner);
      expect(instruction.accounts![1].role, AccountRole.writable);
      expect(
        parseCreateAssociatedTokenInstruction(instruction).discriminator,
        0,
      );
      expect(
        getCreateAssociatedTokenInstructionDataCodec().decode(
          instruction.data!,
        ),
        const CreateAssociatedTokenInstructionData(),
      );
    });

    test('account alias builds the same instruction', () {
      final direct = getCreateAssociatedTokenInstruction(
        programAddress: associatedTokenProgramAddress,
        payer: payer,
        ata: ata,
        owner: owner,
        mint: mint,
        systemProgram: systemProgram,
        tokenProgram: tokenProgram,
      );
      final alias = getCreateAssociatedTokenAccountInstruction(
        programAddress: associatedTokenProgramAddress,
        payer: payer,
        ata: ata,
        owner: owner,
        mint: mint,
        systemProgram: systemProgram,
        tokenProgram: tokenProgram,
      );

      expect(alias.programAddress, direct.programAddress);
      expect(alias.accounts, direct.accounts);
      expect(alias.data, direct.data);
    });
  });

  group('getCreateAssociatedTokenIdempotentInstruction', () {
    test('uses discriminator 1', () {
      final instruction = getCreateAssociatedTokenIdempotentInstruction(
        programAddress: associatedTokenProgramAddress,
        payer: payer,
        ata: ata,
        owner: owner,
        mint: mint,
        systemProgram: systemProgram,
        tokenProgram: tokenProgram,
      );

      expect(
        parseCreateAssociatedTokenIdempotentInstruction(instruction)
            .discriminator,
        1,
      );
      expect(
        getCreateAssociatedTokenIdempotentInstructionDataCodec().decode(
          instruction.data!,
        ),
        const CreateAssociatedTokenIdempotentInstructionData(),
      );
    });
  });

  group('recover nested associated token', () {
    const ownerTokenMint = Address(
      'Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB',
    );
    const token2022Program = Address(
      'TokenzQdBNbLqP5VEhdkAS6EPFLC1PHnBqCXEpPxuEb',
    );
    const signer1 = Address('11111111111111111111111111111115');
    const signer2 = Address('11111111111111111111111111111116');

    test(
      'uses discriminator 2 and seven accounts without nestedTokenProgram',
      () {
        final instruction = getRecoverNestedAssociatedTokenInstruction(
          programAddress: associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: ata,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: payer,
          ownerAssociatedAccountAddress: owner,
          ownerTokenMintAddress: ownerTokenMint,
          walletAddress: payer,
          tokenProgram: tokenProgram,
        );

        expect(instruction.accounts, [
          const AccountMeta(address: ata, role: AccountRole.writable),
          const AccountMeta(address: mint, role: AccountRole.readonly),
          const AccountMeta(address: payer, role: AccountRole.writable),
          const AccountMeta(address: owner, role: AccountRole.readonly),
          const AccountMeta(
            address: ownerTokenMint,
            role: AccountRole.readonly,
          ),
          const AccountMeta(address: payer, role: AccountRole.writableSigner),
          const AccountMeta(address: tokenProgram, role: AccountRole.readonly),
        ]);
        expect(
          parseRecoverNestedAssociatedTokenInstruction(instruction)
              .discriminator,
          2,
        );
        expect(
          getRecoverNestedAssociatedTokenInstructionDataCodec().decode(
            instruction.data!,
          ),
          const RecoverNestedAssociatedTokenInstructionData(),
        );
      },
    );

    test(
      'treats empty multiSigners as single-owner seven-account layout',
      () {
        final instruction = getRecoverNestedAssociatedTokenInstruction(
          programAddress: associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: ata,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: payer,
          ownerAssociatedAccountAddress: owner,
          ownerTokenMintAddress: ownerTokenMint,
          walletAddress: payer,
          tokenProgram: tokenProgram,
          multiSigners: const [],
        );

        expect(instruction.accounts, hasLength(7));
        expect(
          instruction.accounts![5],
          const AccountMeta(
            address: payer,
            role: AccountRole.writableSigner,
          ),
        );
        expect(
          instruction.accounts![6],
          const AccountMeta(
            address: tokenProgram,
            role: AccountRole.readonly,
          ),
        );
      },
    );

    test(
      'appends optional eighth readonly nestedTokenProgram account for mixed single-owner recovery',
      () {
        final splTo2022 = getRecoverNestedAssociatedTokenInstruction(
          programAddress: associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: ata,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: payer,
          ownerAssociatedAccountAddress: owner,
          ownerTokenMintAddress: ownerTokenMint,
          walletAddress: payer,
          tokenProgram: tokenProgram,
          nestedTokenProgram: token2022Program,
        );

        expect(splTo2022.accounts, hasLength(8));
        expect(
          splTo2022.accounts![5],
          const AccountMeta(
            address: payer,
            role: AccountRole.writableSigner,
          ),
        );
        expect(
          splTo2022.accounts![6],
          const AccountMeta(
            address: tokenProgram,
            role: AccountRole.readonly,
          ),
        );
        expect(
          splTo2022.accounts![7],
          const AccountMeta(
            address: token2022Program,
            role: AccountRole.readonly,
          ),
        );
        expect(
          parseRecoverNestedAssociatedTokenInstruction(splTo2022).discriminator,
          2,
        );

        final t2022ToSpl = getRecoverNestedAssociatedTokenInstruction(
          programAddress: associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: ata,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: payer,
          ownerAssociatedAccountAddress: owner,
          ownerTokenMintAddress: ownerTokenMint,
          walletAddress: payer,
          tokenProgram: token2022Program,
          nestedTokenProgram: tokenProgram,
        );

        expect(t2022ToSpl.accounts, hasLength(8));
        expect(t2022ToSpl.accounts![5].role, AccountRole.writableSigner);
        expect(t2022ToSpl.accounts![6].address, token2022Program);
        expect(t2022ToSpl.accounts![7].address, tokenProgram);
      },
    );

    test(
      'multisig same-program recovery marks wallet writable non-signer, defaults slot 8 to tokenProgram, and appends readonlySigners in order',
      () {
        for (final program in [tokenProgram, token2022Program]) {
          final instruction = getRecoverNestedAssociatedTokenInstruction(
            programAddress: associatedTokenProgramAddress,
            nestedAssociatedAccountAddress: ata,
            nestedTokenMintAddress: mint,
            destinationAssociatedAccountAddress: payer,
            ownerAssociatedAccountAddress: owner,
            ownerTokenMintAddress: ownerTokenMint,
            walletAddress: payer,
            tokenProgram: program,
            multiSigners: const [signer1, signer2],
          );

          expect(instruction.accounts, [
            const AccountMeta(address: ata, role: AccountRole.writable),
            const AccountMeta(address: mint, role: AccountRole.readonly),
            const AccountMeta(address: payer, role: AccountRole.writable),
            const AccountMeta(address: owner, role: AccountRole.readonly),
            const AccountMeta(
              address: ownerTokenMint,
              role: AccountRole.readonly,
            ),
            const AccountMeta(address: payer, role: AccountRole.writable),
            AccountMeta(address: program, role: AccountRole.readonly),
            AccountMeta(address: program, role: AccountRole.readonly),
            const AccountMeta(
              address: signer1,
              role: AccountRole.readonlySigner,
            ),
            const AccountMeta(
              address: signer2,
              role: AccountRole.readonlySigner,
            ),
          ]);
          expect(
            parseRecoverNestedAssociatedTokenInstruction(instruction)
                .discriminator,
            2,
          );
        }
      },
    );

    test(
      'multisig mixed-program recovery respects explicit nestedTokenProgram at slot 8 before readonlySigners',
      () {
        final splTo2022 = getRecoverNestedAssociatedTokenInstruction(
          programAddress: associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: ata,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: payer,
          ownerAssociatedAccountAddress: owner,
          ownerTokenMintAddress: ownerTokenMint,
          walletAddress: payer,
          tokenProgram: tokenProgram,
          nestedTokenProgram: token2022Program,
          multiSigners: const [signer2, signer1],
        );

        expect(splTo2022.accounts, [
          const AccountMeta(address: ata, role: AccountRole.writable),
          const AccountMeta(address: mint, role: AccountRole.readonly),
          const AccountMeta(address: payer, role: AccountRole.writable),
          const AccountMeta(address: owner, role: AccountRole.readonly),
          const AccountMeta(
            address: ownerTokenMint,
            role: AccountRole.readonly,
          ),
          const AccountMeta(address: payer, role: AccountRole.writable),
          const AccountMeta(address: tokenProgram, role: AccountRole.readonly),
          const AccountMeta(
            address: token2022Program,
            role: AccountRole.readonly,
          ),
          const AccountMeta(
            address: signer2,
            role: AccountRole.readonlySigner,
          ),
          const AccountMeta(
            address: signer1,
            role: AccountRole.readonlySigner,
          ),
        ]);

        final t2022ToSpl = getRecoverNestedAssociatedTokenInstruction(
          programAddress: associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: ata,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: payer,
          ownerAssociatedAccountAddress: owner,
          ownerTokenMintAddress: ownerTokenMint,
          walletAddress: payer,
          tokenProgram: token2022Program,
          nestedTokenProgram: tokenProgram,
          multiSigners: const [signer1],
        );

        expect(t2022ToSpl.accounts, hasLength(9));
        expect(
          t2022ToSpl.accounts![5],
          const AccountMeta(
            address: payer,
            role: AccountRole.writable,
          ),
        );
        expect(
          t2022ToSpl.accounts![6],
          const AccountMeta(
            address: token2022Program,
            role: AccountRole.readonly,
          ),
        );
        expect(
          t2022ToSpl.accounts![7],
          const AccountMeta(
            address: tokenProgram,
            role: AccountRole.readonly,
          ),
        );
        expect(
          t2022ToSpl.accounts![8],
          const AccountMeta(
            address: signer1,
            role: AccountRole.readonlySigner,
          ),
        );
      },
    );
  });

  group('data class value semantics', () {
    test('CreateAssociatedTokenInstructionData toString/==/hashCode', () {
      const a = CreateAssociatedTokenInstructionData();
      const b = CreateAssociatedTokenInstructionData();
      const c = CreateAssociatedTokenInstructionData(discriminator: 1);

      expect(a.toString(), contains('CreateAssociatedTokenInstructionData'));
      expect(a, b);
      expect(a == c, isFalse);
      expect(a.hashCode, b.hashCode);
    });

    test(
      'CreateAssociatedTokenIdempotentInstructionData toString/==/hashCode',
      () {
        const a = CreateAssociatedTokenIdempotentInstructionData();
        const b = CreateAssociatedTokenIdempotentInstructionData();
        const c = CreateAssociatedTokenIdempotentInstructionData(
          discriminator: 0,
        );

        expect(
          a.toString(),
          contains('CreateAssociatedTokenIdempotentInstructionData'),
        );
        expect(a, b);
        expect(a == c, isFalse);
        expect(a.hashCode, b.hashCode);
      },
    );

    test(
      'RecoverNestedAssociatedTokenInstructionData toString/==/hashCode',
      () {
        const a = RecoverNestedAssociatedTokenInstructionData();
        const b = RecoverNestedAssociatedTokenInstructionData();
        const c = RecoverNestedAssociatedTokenInstructionData(discriminator: 0);

        expect(
          a.toString(),
          contains('RecoverNestedAssociatedTokenInstructionData'),
        );
        expect(a, b);
        expect(a == c, isFalse);
        expect(a.hashCode, b.hashCode);
      },
    );
  });

  group('getCreateAssociatedTokenAccountIdempotentInstruction', () {
    test('alias produces the same instruction', () {
      final direct = getCreateAssociatedTokenIdempotentInstruction(
        programAddress: associatedTokenProgramAddress,
        payer: payer,
        ata: ata,
        owner: owner,
        mint: mint,
        systemProgram: systemProgram,
        tokenProgram: tokenProgram,
      );
      final alias = getCreateAssociatedTokenAccountIdempotentInstruction(
        programAddress: associatedTokenProgramAddress,
        payer: payer,
        ata: ata,
        owner: owner,
        mint: mint,
        systemProgram: systemProgram,
        tokenProgram: tokenProgram,
      );

      expect(alias.programAddress, direct.programAddress);
      expect(alias.accounts, direct.accounts);
      expect(alias.data, direct.data);
    });
  });

  group('error helpers', () {
    test('recognize invalid owner', () {
      expect(associatedTokenErrorInvalidOwner, 0);
      expect(isAssociatedTokenError(0), isTrue);
      expect(getAssociatedTokenErrorMessage(0), isNotNull);
    });
  });
}
