import 'package:solana_kit_addresses/solana_kit_addresses.dart'
    hide associatedTokenProgramAddress;
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart'
    as ata;
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:solana_kit_token_2022/solana_kit_token_2022.dart' as token2022;
import 'package:test/test.dart';

void main() {
  group('canonical ATA re-exports from solana_kit_token_2022', () {
    const owner = Address('11111111111111111111111111111111');
    const mint = Address('EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v');
    const signer = Address('11111111111111111111111111111115');

    test(
      'exposes canonical program constants, errors, PDAs, and builders',
      () async {
        expect(
          token2022.associatedTokenProgramAddress,
          equals(ata.associatedTokenProgramAddress),
        );
        expect(token2022.ataProgramAddress, equals(ata.ataProgramAddress));
        expect(
          token2022.AssociatedTokenInstruction.values,
          equals(ata.AssociatedTokenInstruction.values),
        );

        expect(
          token2022.associatedTokenErrorInvalidOwner,
          equals(ata.associatedTokenErrorInvalidOwner),
        );
        expect(
          token2022.isAssociatedTokenError(
            token2022.associatedTokenErrorInvalidOwner,
          ),
          isTrue,
        );
        expect(
          token2022.getAssociatedTokenErrorMessage(
            token2022.associatedTokenErrorInvalidOwner,
          ),
          equals(
            ata.getAssociatedTokenErrorMessage(
              ata.associatedTokenErrorInvalidOwner,
            ),
          ),
        );

        const seeds = token2022.AssociatedTokenSeeds(
          owner: owner,
          tokenProgram: token2022.token2022ProgramAddress,
          mint: mint,
        );
        final (derivedAsync, bumpAsync) = await token2022
            .findAssociatedTokenPda(seeds: seeds);
        final (derivedSync, bumpSync) = token2022.findAssociatedTokenPdaSync(
          seeds: seeds,
        );
        expect(derivedAsync, equals(derivedSync));
        expect(bumpAsync, equals(bumpSync));
        expect(
          token2022.getAssociatedTokenAddressSync(
            owner: owner,
            tokenProgram: token2022.token2022ProgramAddress,
            mint: mint,
          ),
          equals(derivedSync),
        );

        final recoverIx = token2022.getRecoverNestedAssociatedTokenInstruction(
          programAddress: token2022.associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: derivedSync,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: derivedSync,
          ownerAssociatedAccountAddress: derivedSync,
          ownerTokenMintAddress: mint,
          walletAddress: owner,
          tokenProgram: token2022.token2022ProgramAddress,
          multiSigners: const [signer],
        );
        expect(recoverIx.accounts, hasLength(9));
        expect(recoverIx.accounts![5].role, AccountRole.writable);
        expect(
          recoverIx.accounts![7].address,
          token2022.token2022ProgramAddress,
        );
        expect(recoverIx.accounts![8].address, signer);
        expect(recoverIx.accounts![8].role, AccountRole.readonlySigner);

        final withArgsIx = token2022
            .getCreateAssociatedTokenWithArgsInstruction(
              programAddress: token2022.associatedTokenProgramAddress,
              payer: owner,
              ata: derivedSync,
              owner: owner,
              mint: mint,
              systemProgram: owner,
              tokenProgram: token2022.token2022ProgramAddress,
              mode: token2022.CreateAssociatedTokenMode.idempotent,
            );
        expect(
          token2022
              .parseCreateAssociatedTokenWithArgsInstruction(withArgsIx)
              .mode,
          token2022.CreateAssociatedTokenMode.idempotent,
        );
      },
    );
  });
}
