import 'package:solana_kit_addresses/solana_kit_addresses.dart'
    hide associatedTokenProgramAddress, tokenProgramAddress;
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart'
    as ata;
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:solana_kit_token/solana_kit_token.dart' as token;
import 'package:test/test.dart';

void main() {
  group('canonical ATA re-exports from solana_kit_token', () {
    const owner = Address('11111111111111111111111111111111');
    const mint = Address('EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v');
    const signer = Address('11111111111111111111111111111115');

    test(
      'exposes canonical program constants, errors, PDAs, and builders',
      () async {
        expect(
          token.associatedTokenProgramAddress,
          equals(ata.associatedTokenProgramAddress),
        );
        expect(token.ataProgramAddress, equals(ata.ataProgramAddress));
        expect(
          token.AssociatedTokenInstruction.values,
          equals(ata.AssociatedTokenInstruction.values),
        );

        expect(
          token.associatedTokenErrorInvalidOwner,
          equals(ata.associatedTokenErrorInvalidOwner),
        );
        expect(
          token.isAssociatedTokenError(token.associatedTokenErrorInvalidOwner),
          isTrue,
        );
        expect(
          token.getAssociatedTokenErrorMessage(
            token.associatedTokenErrorInvalidOwner,
          ),
          equals(
            ata.getAssociatedTokenErrorMessage(
              ata.associatedTokenErrorInvalidOwner,
            ),
          ),
        );

        const seeds = token.AssociatedTokenSeeds(
          owner: owner,
          tokenProgram: token.tokenProgramAddress,
          mint: mint,
        );
        final (derivedAsync, bumpAsync) = await token.findAssociatedTokenPda(
          seeds: seeds,
        );
        final (derivedSync, bumpSync) = token.findAssociatedTokenPdaSync(
          seeds: seeds,
        );
        expect(derivedAsync, equals(derivedSync));
        expect(bumpAsync, equals(bumpSync));
        expect(
          token.getAssociatedTokenAddressSync(
            owner: owner,
            tokenProgram: token.tokenProgramAddress,
            mint: mint,
          ),
          equals(derivedSync),
        );

        final recoverIx = token.getRecoverNestedAssociatedTokenInstruction(
          programAddress: token.associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: derivedSync,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: derivedSync,
          ownerAssociatedAccountAddress: derivedSync,
          ownerTokenMintAddress: mint,
          walletAddress: owner,
          tokenProgram: token.tokenProgramAddress,
          multiSigners: const [signer],
        );
        expect(recoverIx.accounts, hasLength(9));
        expect(recoverIx.accounts![5].role, AccountRole.writable);
        expect(recoverIx.accounts![7].address, token.tokenProgramAddress);
        expect(recoverIx.accounts![8].address, signer);
        expect(recoverIx.accounts![8].role, AccountRole.readonlySigner);

        final withArgsIx = token.getCreateAssociatedTokenWithArgsInstruction(
          programAddress: token.associatedTokenProgramAddress,
          payer: owner,
          ata: derivedSync,
          owner: owner,
          mint: mint,
          systemProgram: owner,
          tokenProgram: token.tokenProgramAddress,
          mode: token.CreateAssociatedTokenMode.idempotent,
        );
        expect(
          token.parseCreateAssociatedTokenWithArgsInstruction(withArgsIx).mode,
          token.CreateAssociatedTokenMode.idempotent,
        );
      },
    );
  });
}
