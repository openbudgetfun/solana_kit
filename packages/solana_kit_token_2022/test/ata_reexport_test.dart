import 'dart:typed_data';

import 'package:solana_kit_addresses/solana_kit_addresses.dart'
    hide associatedTokenProgramAddress;
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart'
    as ata;
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:solana_kit_token_2022/solana_kit_token_2022.dart' as token2022;
import 'package:test/test.dart';

String _describeLegacyParsed(token2022.ParsedAssociatedTokenInstruction ix) {
  return switch (ix) {
    token2022.ParsedCreateAssociatedToken(:final data) =>
      'create:${data.discriminator}',
    token2022.ParsedCreateAssociatedTokenIdempotent(:final data) =>
      'createIdempotent:${data.discriminator}',
    token2022.ParsedRecoverNestedAssociatedToken(:final data) =>
      'recoverNested:${data.discriminator}',
  };
}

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

    test(
      'identifies and parses legacy 3-variant ATA instructions with exhaustive switch',
      () {
        final (_, _) = token2022.findAssociatedTokenPdaSync(
          seeds: const token2022.AssociatedTokenSeeds(
            owner: owner,
            tokenProgram: token2022.token2022ProgramAddress,
            mint: mint,
          ),
        );
        final derived = token2022.getAssociatedTokenAddressSync(
          owner: owner,
          tokenProgram: token2022.token2022ProgramAddress,
          mint: mint,
        );

        final createIx = token2022.getCreateAssociatedTokenInstruction(
          programAddress: token2022.associatedTokenProgramAddress,
          payer: owner,
          ata: derived,
          owner: owner,
          mint: mint,
          systemProgram: owner,
          tokenProgram: token2022.token2022ProgramAddress,
        );
        final idempotentIx = token2022
            .getCreateAssociatedTokenIdempotentInstruction(
              programAddress: token2022.associatedTokenProgramAddress,
              payer: owner,
              ata: derived,
              owner: owner,
              mint: mint,
              systemProgram: owner,
              tokenProgram: token2022.token2022ProgramAddress,
            );
        final recoverIx = token2022.getRecoverNestedAssociatedTokenInstruction(
          programAddress: token2022.associatedTokenProgramAddress,
          nestedAssociatedAccountAddress: derived,
          nestedTokenMintAddress: mint,
          destinationAssociatedAccountAddress: derived,
          ownerAssociatedAccountAddress: derived,
          ownerTokenMintAddress: mint,
          walletAddress: owner,
          tokenProgram: token2022.token2022ProgramAddress,
        );

        expect(
          token2022.identifyAssociatedTokenInstruction(createIx.data!),
          token2022.AssociatedTokenInstruction.createAssociatedToken,
        );
        expect(
          token2022.identifyAssociatedTokenInstruction(idempotentIx.data!),
          token2022.AssociatedTokenInstruction.createAssociatedTokenIdempotent,
        );
        expect(
          token2022.identifyAssociatedTokenInstruction(recoverIx.data!),
          token2022.AssociatedTokenInstruction.recoverNestedAssociatedToken,
        );

        final parsedCreate = token2022.parseAssociatedTokenInstruction(
          createIx,
        );
        expect(parsedCreate, isA<token2022.ParsedCreateAssociatedToken>());
        expect(
          parsedCreate.instructionType,
          token2022.AssociatedTokenInstruction.createAssociatedToken,
        );
        expect(
          (parsedCreate as token2022.ParsedCreateAssociatedToken).data,
          equals(const ata.CreateAssociatedTokenInstructionData()),
        );
        expect(_describeLegacyParsed(parsedCreate), 'create:0');

        final parsedIdempotent = token2022.parseAssociatedTokenInstruction(
          idempotentIx,
        );
        expect(
          parsedIdempotent,
          isA<token2022.ParsedCreateAssociatedTokenIdempotent>(),
        );
        expect(
          parsedIdempotent.instructionType,
          token2022.AssociatedTokenInstruction.createAssociatedTokenIdempotent,
        );
        expect(
          (parsedIdempotent as token2022.ParsedCreateAssociatedTokenIdempotent)
              .data,
          equals(const ata.CreateAssociatedTokenIdempotentInstructionData()),
        );
        expect(_describeLegacyParsed(parsedIdempotent), 'createIdempotent:1');

        final parsedRecover = token2022.parseAssociatedTokenInstruction(
          recoverIx,
        );
        expect(
          parsedRecover,
          isA<token2022.ParsedRecoverNestedAssociatedToken>(),
        );
        expect(
          parsedRecover.instructionType,
          token2022.AssociatedTokenInstruction.recoverNestedAssociatedToken,
        );
        expect(
          (parsedRecover as token2022.ParsedRecoverNestedAssociatedToken).data,
          equals(const ata.RecoverNestedAssociatedTokenInstructionData()),
        );
        expect(_describeLegacyParsed(parsedRecover), 'recoverNested:2');
      },
    );

    test(
      'rejects malformed ATA payloads and routes tag 3 via standalone parser',
      () {
        final emptyData = Uint8List(0);
        final unknownData = Uint8List.fromList(const [99]);

        for (final badData in [emptyData, unknownData]) {
          expect(
            () => token2022.identifyAssociatedTokenInstruction(badData),
            throwsA(
              isA<SolanaError>()
                  .having(
                    (e) => e.code,
                    'code',
                    SolanaErrorCode.programClientsFailedToIdentifyInstruction,
                  )
                  .having(
                    (e) => e.context['programName'],
                    'programName',
                    'associatedToken',
                  )
                  .having(
                    (e) => e.context['instructionData'],
                    'instructionData',
                    badData,
                  ),
            ),
          );
          expect(
            () => token2022.parseAssociatedTokenInstruction(
              Instruction(
                programAddress: token2022.associatedTokenProgramAddress,
                data: badData,
              ),
            ),
            throwsA(
              isA<SolanaError>().having(
                (e) => e.code,
                'code',
                SolanaErrorCode.programClientsFailedToIdentifyInstruction,
              ),
            ),
          );
        }

        expect(
          () => token2022.parseAssociatedTokenInstruction(
            const Instruction(
              programAddress: token2022.associatedTokenProgramAddress,
            ),
          ),
          throwsA(
            isA<SolanaError>().having(
              (e) => e.code,
              'code',
              SolanaErrorCode.programClientsFailedToIdentifyInstruction,
            ),
          ),
        );

        final derived = token2022.getAssociatedTokenAddressSync(
          owner: owner,
          tokenProgram: token2022.token2022ProgramAddress,
          mint: mint,
        );
        final withArgsIx = token2022
            .getCreateAssociatedTokenWithArgsInstruction(
              programAddress: token2022.associatedTokenProgramAddress,
              payer: owner,
              ata: derived,
              owner: owner,
              mint: mint,
              systemProgram: owner,
              tokenProgram: token2022.token2022ProgramAddress,
              mode: token2022.CreateAssociatedTokenMode.always,
              bump: 254,
              accountLength: 165,
            );

        expect(
          () => token2022.identifyAssociatedTokenInstruction(withArgsIx.data!),
          throwsA(
            isA<SolanaError>().having(
              (e) => e.code,
              'code',
              SolanaErrorCode.programClientsFailedToIdentifyInstruction,
            ),
          ),
        );
        expect(
          () => token2022.parseAssociatedTokenInstruction(withArgsIx),
          throwsA(
            isA<SolanaError>().having(
              (e) => e.code,
              'code',
              SolanaErrorCode.programClientsFailedToIdentifyInstruction,
            ),
          ),
        );

        final parsedWithArgs = token2022
            .parseCreateAssociatedTokenWithArgsInstruction(withArgsIx);
        expect(parsedWithArgs.discriminator, 3);
        expect(parsedWithArgs.mode, token2022.CreateAssociatedTokenMode.always);
        expect(parsedWithArgs.bump, 254);
        expect(parsedWithArgs.accountLength, 165);
      },
    );

    test(
      'keeps prefix-only identification while rejecting trailing bytes in legacy parser',
      () {
        const cases =
            <
              (
                int,
                token2022.AssociatedTokenInstruction,
                String,
              )
            >[
              (
                0,
                token2022.AssociatedTokenInstruction.createAssociatedToken,
                'createAssociatedToken instruction decoder',
              ),
              (
                1,
                token2022
                    .AssociatedTokenInstruction
                    .createAssociatedTokenIdempotent,
                'createAssociatedTokenIdempotent instruction decoder',
              ),
              (
                2,
                token2022
                    .AssociatedTokenInstruction
                    .recoverNestedAssociatedToken,
                'recoverNestedAssociatedToken instruction decoder',
              ),
            ];

        for (final (tag, expectedType, expectedDescription) in cases) {
          final trailingData = Uint8List.fromList([tag, 0xff]);
          expect(
            token2022.identifyAssociatedTokenInstruction(trailingData),
            expectedType,
          );
          expect(
            () => token2022.parseAssociatedTokenInstruction(
              Instruction(
                programAddress: token2022.associatedTokenProgramAddress,
                data: trailingData,
              ),
            ),
            throwsA(
              isA<SolanaError>()
                  .having(
                    (e) => e.code,
                    'code',
                    SolanaErrorCode.codecsInvalidByteLength,
                  )
                  .having((e) => e.context['expected'], 'expected', 1)
                  .having((e) => e.context['bytesLength'], 'bytesLength', 2)
                  .having(
                    (e) => e.context['codecDescription'],
                    'codecDescription',
                    expectedDescription,
                  ),
            ),
          );
        }
      },
    );
  });
}
