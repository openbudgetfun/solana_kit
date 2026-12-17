import 'dart:convert';
import 'dart:typed_data';

import 'package:solana_kit_accounts/solana_kit_accounts.dart';
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_rpc_spec/solana_kit_rpc_spec.dart';
import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';
import 'package:solana_kit_test_matchers/solana_kit_test_matchers.dart';
import 'package:solana_kit_token/solana_kit_token.dart';
import 'package:test/test.dart';

const _mint = Address('EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v');
const _otherMint = Address('So11111111111111111111111111111111111111112');
// Known on-curve address (base58 of 32 bytes that decode to a valid Ed25519
// point).
const _onCurveRecipient = Address('11111111111111111111111111111111');
const _otherOwner = Address('9xQeWvG816bUx9EPjHmaT23yvVM2ZWbrrpZb9PusVFin');
const _otherProgram = Address('BPFLoaderUpgradeab1e11111111111111111111111');
const _token2022Program = Address(
  'TokenzQdBNbLqP5VEhdkAS6EPFLC1PHnBqCXEpPxuEb',
);

Map<String, Object?> _systemAccountFixture() =>
    base64RpcAccountFixture(encodedData: '', space: 0);

Map<String, Object?> _tokenAccountFixture({
  required Address mint,
  required Address owner,
  AccountState state = AccountState.initialized,
  Address programAddress = tokenProgramAddress,
  List<int> extraTrailingBytes = const [],
}) {
  final base = getTokenEncoder().encode(
    Token(
      mint: mint,
      owner: owner,
      amount: BigInt.zero,
      delegate: null,
      state: state,
      isNative: null,
      delegatedAmount: BigInt.zero,
      closeAuthority: null,
    ),
  );
  final bytes = Uint8List.fromList([...base, ...extraTrailingBytes]);

  return base64RpcAccountFixture(
    encodedData: base64Encode(bytes),
    owner: programAddress,
    space: bytes.length,
  );
}

Future<Address> _deriveAta(
  Address owner,
  Address mint, {
  Address tokenProgram = tokenProgramAddress,
  Address associatedTokenProgram = associatedTokenProgramAddress,
}) async {
  final (ata, _) = await findAssociatedTokenPda(
    seeds: AssociatedTokenSeeds(
      owner: owner,
      tokenProgram: tokenProgram,
      mint: mint,
    ),
    programAddress: associatedTokenProgram,
  );

  return ata;
}

Future<Address> _deriveOffCurveAddress() async {
  final (pda, _) = await getProgramDerivedAddress(
    programAddress: systemProgramAddress,
    seeds: ['guarded-transfer'],
  );

  return pda;
}

void main() {
  group('assertValidTokenTransferDestination', () {
    test('accepts an existing associated token account of a System-owned recipient', () async {
      final destination = await _deriveAta(_onCurveRecipient, _mint);
      final rpc = createAccountsFixtureRpc({
        _onCurveRecipient: _systemAccountFixture(),
        destination: _tokenAccountFixture(
          mint: _mint,
          owner: _onCurveRecipient,
        ),
      });

      await expectLater(
        assertValidTokenTransferDestination(
          rpc,
          AssertValidTokenTransferDestinationInput(
            mint: _mint,
            destination: destination,
            recipient: _onCurveRecipient,
          ),
        ),
        completes,
      );
    });

    test('accepts a missing associated token account by default', () async {
      final destination = await _deriveAta(_onCurveRecipient, _mint);
      final rpc = createAccountsFixtureRpc({
        _onCurveRecipient: _systemAccountFixture(),
      });

      await expectLater(
        assertValidTokenTransferDestination(
          rpc,
          AssertValidTokenTransferDestinationInput(
            mint: _mint,
            destination: destination,
            recipient: _onCurveRecipient,
          ),
        ),
        completes,
      );
    });

    test('rejects a missing associated token account when '
        'allowMissingAssociatedTokenAccount is false', () async {
      final destination = await _deriveAta(_onCurveRecipient, _mint);
      final rpc = createAccountsFixtureRpc({
        _onCurveRecipient: _systemAccountFixture(),
      });

      await expectLater(
        assertValidTokenTransferDestination(
          rpc,
          AssertValidTokenTransferDestinationInput(
            mint: _mint,
            destination: destination,
            recipient: _onCurveRecipient,
          ),
          const AssertValidTokenTransferDestinationConfig(
            allowMissingAssociatedTokenAccount: false,
          ),
        ),
        throwsA(
          isA<InvalidTokenTransferDestinationError>()
              .having((e) => e.destination, 'destination', destination)
              .having((e) => e.recipient, 'recipient', _onCurveRecipient)
              .having(
                (e) => e.details,
                'details',
                const MissingTokenAccountDestinationDetails(),
              )
              .having(
                (e) => e.reason,
                'reason',
                InvalidTokenTransferDestinationReason.missingTokenAccount,
              ),
        ),
      );
    });

    test('rejects a recipient owned by an unexpected program and accepts '
        'matching programOwner', () async {
      final destination = await _deriveAta(_onCurveRecipient, _mint);
      final rpc = createAccountsFixtureRpc({
        _onCurveRecipient: base64RpcAccountFixture(
          encodedData: '',
          owner: _otherProgram,
          space: 0,
        ),
      });
      final input = AssertValidTokenTransferDestinationInput(
        mint: _mint,
        destination: destination,
        recipient: _onCurveRecipient,
      );

      await expectLater(
        assertValidTokenTransferDestination(rpc, input),
        throwsA(
          isA<InvalidTokenTransferDestinationError>().having(
            (e) => e.details,
            'details',
            const UnexpectedOwnerDestinationDetails(owner: _otherProgram),
          ),
        ),
      );

      await expectLater(
        assertValidTokenTransferDestination(
          rpc,
          input,
          const AssertValidTokenTransferDestinationConfig(
            programOwner: _otherProgram,
          ),
        ),
        completes,
      );
    });

    test('rejects an unfunded recipient by default and accepts with '
        'allowUnfundedRecipient', () async {
      final destination = await _deriveAta(_onCurveRecipient, _mint);
      final rpc = createAccountsFixtureRpc({});
      final input = AssertValidTokenTransferDestinationInput(
        mint: _mint,
        destination: destination,
        recipient: _onCurveRecipient,
      );

      await expectLater(
        assertValidTokenTransferDestination(rpc, input),
        throwsA(
          isA<InvalidTokenTransferDestinationError>().having(
            (e) => e.details,
            'details',
            const UnfundedRecipientDestinationDetails(),
          ),
        ),
      );

      await expectLater(
        assertValidTokenTransferDestination(
          rpc,
          input,
          const AssertValidTokenTransferDestinationConfig(
            allowUnfundedRecipient: true,
          ),
        ),
        completes,
      );
    });

    test('allows off-curve recipients by default and rejects when '
        'allowOffCurve is false', () async {
      final offCurveRecipient = await _deriveOffCurveAddress();
      final destination = await _deriveAta(offCurveRecipient, _mint);
      final rpc = createAccountsFixtureRpc({
        offCurveRecipient: _systemAccountFixture(),
      });
      final input = AssertValidTokenTransferDestinationInput(
        mint: _mint,
        destination: destination,
        recipient: offCurveRecipient,
      );

      await expectLater(
        assertValidTokenTransferDestination(rpc, input),
        completes,
      );

      await expectLater(
        assertValidTokenTransferDestination(
          rpc,
          input,
          const AssertValidTokenTransferDestinationConfig(allowOffCurve: false),
        ),
        throwsA(
          isA<InvalidTokenTransferDestinationError>().having(
            (e) => e.details,
            'details',
            const OffCurveDestinationDetails(),
          ),
        ),
      );
    });

    test(
      'rejects a non-associated destination by default and accepts an '
      'existing non-ATA when allowNonAssociatedTokenAccount is true',
      () async {
        const nonAtaDestination = Address(
          'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA',
        );
        final rpc = createAccountsFixtureRpc({
          _onCurveRecipient: _systemAccountFixture(),
          nonAtaDestination: _tokenAccountFixture(
            mint: _mint,
            owner: _onCurveRecipient,
          ),
        });
        const input = AssertValidTokenTransferDestinationInput(
          mint: _mint,
          destination: nonAtaDestination,
          recipient: _onCurveRecipient,
        );

        await expectLater(
          assertValidTokenTransferDestination(rpc, input),
          throwsA(
            isA<InvalidTokenTransferDestinationError>().having(
              (e) => e.details,
              'details',
              const AtaMismatchDestinationDetails(),
            ),
          ),
        );

        await expectLater(
          assertValidTokenTransferDestination(
            rpc,
            input,
            const AssertValidTokenTransferDestinationConfig(
              allowNonAssociatedTokenAccount: true,
            ),
          ),
          completes,
        );
      },
    );

    test('rejects a missing non-ATA destination even when '
        'allowMissingAssociatedTokenAccount is true', () async {
      const nonAtaDestination = Address(
        'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA',
      );
      final rpc = createAccountsFixtureRpc({
        _onCurveRecipient: _systemAccountFixture(),
      });

      await expectLater(
        assertValidTokenTransferDestination(
          rpc,
          const AssertValidTokenTransferDestinationInput(
            mint: _mint,
            destination: nonAtaDestination,
            recipient: _onCurveRecipient,
          ),
          const AssertValidTokenTransferDestinationConfig(
            allowNonAssociatedTokenAccount: true,
          ),
        ),
        throwsA(
          isA<InvalidTokenTransferDestinationError>().having(
            (e) => e.details,
            'details',
            const MissingTokenAccountDestinationDetails(),
          ),
        ),
      );
    });

    test(
      'rejects non-token, uninitialized, wrong-program, oversized-Token, and '
      'Token-2022 multisig/non-account destinations as notTokenAccount',
      () async {
        final destination = await _deriveAta(_onCurveRecipient, _mint);
        final input = AssertValidTokenTransferDestinationInput(
          mint: _mint,
          destination: destination,
          recipient: _onCurveRecipient,
        );

        // 1. Uninitialized token account.
        final uninitializedRpc = createAccountsFixtureRpc({
          _onCurveRecipient: _systemAccountFixture(),
          destination: _tokenAccountFixture(
            mint: _mint,
            owner: _onCurveRecipient,
            state: AccountState.uninitialized,
          ),
        });
        await expectLater(
          assertValidTokenTransferDestination(uninitializedRpc, input),
          throwsA(
            isA<InvalidTokenTransferDestinationError>().having(
              (e) => e.details,
              'details',
              const NotTokenAccountDestinationDetails(),
            ),
          ),
        );

        // 2. Account owned by another program.
        final wrongProgramRpc = createAccountsFixtureRpc({
          _onCurveRecipient: _systemAccountFixture(),
          destination: _tokenAccountFixture(
            mint: _mint,
            owner: _onCurveRecipient,
            programAddress: _otherProgram,
          ),
        });
        await expectLater(
          assertValidTokenTransferDestination(wrongProgramRpc, input),
          throwsA(
            isA<InvalidTokenTransferDestinationError>().having(
              (e) => e.details,
              'details',
              const NotTokenAccountDestinationDetails(),
            ),
          ),
        );

        // 3. Classic Token program rejects accounts longer than 165 bytes.
        final oversizedClassicRpc = createAccountsFixtureRpc({
          _onCurveRecipient: _systemAccountFixture(),
          destination: _tokenAccountFixture(
            mint: _mint,
            owner: _onCurveRecipient,
            extraTrailingBytes: const [2, 0, 0],
          ),
        });
        await expectLater(
          assertValidTokenTransferDestination(oversizedClassicRpc, input),
          throwsA(
            isA<InvalidTokenTransferDestinationError>().having(
              (e) => e.details,
              'details',
              const NotTokenAccountDestinationDetails(),
            ),
          ),
        );

        // 4. Token-2022 rejects 355-byte multisig accounts even if byte 165 == 2.
        final t22Dest = await _deriveAta(
          _onCurveRecipient,
          _mint,
          tokenProgram: _token2022Program,
        );
        final multisigPadding = List<int>.filled(multisigSize - tokenSize, 0)
          ..[0] = 2;
        final t22MultisigRpc = createAccountsFixtureRpc({
          _onCurveRecipient: _systemAccountFixture(),
          t22Dest: _tokenAccountFixture(
            mint: _mint,
            owner: _onCurveRecipient,
            programAddress: _token2022Program,
            extraTrailingBytes: multisigPadding,
          ),
        });
        await expectLater(
          assertValidTokenTransferDestination(
            t22MultisigRpc,
            AssertValidTokenTransferDestinationInput(
              mint: _mint,
              destination: t22Dest,
              recipient: _onCurveRecipient,
            ),
            const AssertValidTokenTransferDestinationConfig(
              tokenProgram: _token2022Program,
            ),
          ),
          throwsA(
            isA<InvalidTokenTransferDestinationError>().having(
              (e) => e.details,
              'details',
              const NotTokenAccountDestinationDetails(),
            ),
          ),
        );

        // 5. Token-2022 rejects extended accounts whose AccountType byte != 2.
        final t22MintMarkerRpc = createAccountsFixtureRpc({
          _onCurveRecipient: _systemAccountFixture(),
          t22Dest: _tokenAccountFixture(
            mint: _mint,
            owner: _onCurveRecipient,
            programAddress: _token2022Program,
            extraTrailingBytes: const [1, 0, 0],
          ),
        });
        await expectLater(
          assertValidTokenTransferDestination(
            t22MintMarkerRpc,
            AssertValidTokenTransferDestinationInput(
              mint: _mint,
              destination: t22Dest,
              recipient: _onCurveRecipient,
            ),
            const AssertValidTokenTransferDestinationConfig(
              tokenProgram: _token2022Program,
            ),
          ),
          throwsA(
            isA<InvalidTokenTransferDestinationError>().having(
              (e) => e.details,
              'details',
              const NotTokenAccountDestinationDetails(),
            ),
          ),
        );
      },
    );

    test(
      'accepts a Token-2022 extended token account when tokenProgram is set',
      () async {
        final t22Dest = await _deriveAta(
          _onCurveRecipient,
          _mint,
          tokenProgram: _token2022Program,
        );
        final rpc = createAccountsFixtureRpc({
          _onCurveRecipient: _systemAccountFixture(),
          t22Dest: _tokenAccountFixture(
            mint: _mint,
            owner: _onCurveRecipient,
            programAddress: _token2022Program,
            extraTrailingBytes: const [2, 7, 0, 0, 0],
          ),
        });
        final input = AssertValidTokenTransferDestinationInput(
          mint: _mint,
          destination: t22Dest,
          recipient: _onCurveRecipient,
        );

        await expectLater(
          assertValidTokenTransferDestination(
            rpc,
            input,
            const AssertValidTokenTransferDestinationConfig(
              tokenProgram: _token2022Program,
            ),
          ),
          completes,
        );

        await expectLater(
          assertValidTokenTransferDestination(rpc, input),
          throwsA(
            isA<InvalidTokenTransferDestinationError>().having(
              (e) => e.details,
              'details',
              const AtaMismatchDestinationDetails(),
            ),
          ),
        );
      },
    );

    test('rejects mint-mismatch, token-owner-mismatch, and frozen', () async {
      final destination = await _deriveAta(_onCurveRecipient, _mint);
      final input = AssertValidTokenTransferDestinationInput(
        mint: _mint,
        destination: destination,
        recipient: _onCurveRecipient,
      );

      final wrongMintRpc = createAccountsFixtureRpc({
        _onCurveRecipient: _systemAccountFixture(),
        destination: _tokenAccountFixture(
          mint: _otherMint,
          owner: _onCurveRecipient,
        ),
      });
      await expectLater(
        assertValidTokenTransferDestination(wrongMintRpc, input),
        throwsA(
          isA<InvalidTokenTransferDestinationError>().having(
            (e) => e.details,
            'details',
            const MintMismatchDestinationDetails(mint: _otherMint),
          ),
        ),
      );

      final wrongOwnerRpc = createAccountsFixtureRpc({
        _onCurveRecipient: _systemAccountFixture(),
        destination: _tokenAccountFixture(mint: _mint, owner: _otherOwner),
      });
      await expectLater(
        assertValidTokenTransferDestination(wrongOwnerRpc, input),
        throwsA(
          isA<InvalidTokenTransferDestinationError>().having(
            (e) => e.details,
            'details',
            const TokenOwnerMismatchDestinationDetails(tokenOwner: _otherOwner),
          ),
        ),
      );

      final frozenRpc = createAccountsFixtureRpc({
        _onCurveRecipient: _systemAccountFixture(),
        destination: _tokenAccountFixture(
          mint: _mint,
          owner: _onCurveRecipient,
          state: AccountState.frozen,
        ),
      });
      await expectLater(
        assertValidTokenTransferDestination(frozenRpc, input),
        throwsA(
          isA<InvalidTokenTransferDestinationError>().having(
            (e) => e.details,
            'details',
            const FrozenDestinationDetails(),
          ),
        ),
      );
    });

    test('derives ATA using custom associatedTokenProgram and forwards '
        'fetchConfig without guard options', () async {
      final destination = await _deriveAta(_onCurveRecipient, _mint);
      final recordedParams = <List<Object?>>[];
      final api = MapRpcApi({
        'getAccountInfo': (params) => RpcPlan<Object?>(
          execute: (_) async {
            recordedParams.add(params);
            final addr = params[0]! as String;
            return <String, Object?>{
              'context': <String, Object?>{'slot': BigInt.zero},
              'value': addr == _onCurveRecipient.value
                  ? _systemAccountFixture()
                  : null,
            };
          },
        ),
      });
      final rpc = Rpc(api: api, transport: (_) async => null);

      await assertValidTokenTransferDestination(
        rpc,
        AssertValidTokenTransferDestinationInput(
          mint: _mint,
          destination: destination,
          recipient: _onCurveRecipient,
        ),
        const AssertValidTokenTransferDestinationConfig(
          allowUnfundedRecipient: true,
          allowNonAssociatedTokenAccount: true,
          fetchConfig: FetchAccountConfig(commitment: Commitment.confirmed),
        ),
      );

      expect(recordedParams, hasLength(2));
      for (final call in recordedParams) {
        final opts = call[1]! as Map<String, Object?>;
        expect(opts['commitment'], 'confirmed');
        expect(opts['encoding'], 'base64');
        expect(opts.keys, unorderedEquals(['commitment', 'encoding']));
      }

      await expectLater(
        assertValidTokenTransferDestination(
          rpc,
          AssertValidTokenTransferDestinationInput(
            mint: _mint,
            destination: destination,
            recipient: _onCurveRecipient,
          ),
          const AssertValidTokenTransferDestinationConfig(
            associatedTokenProgram: _otherProgram,
          ),
        ),
        throwsA(
          isA<InvalidTokenTransferDestinationError>().having(
            (e) => e.details,
            'details',
            const AtaMismatchDestinationDetails(),
          ),
        ),
      );
    });

    test(
      'value semantics, inequality, reasons, and toString on details and error',
      () {
        // Construct non-const instances so operator== does not short-circuit on
        // identical() via const canonicalization.
        final ownerA = UnexpectedOwnerDestinationDetails(
          owner: Address(_otherProgram.value),
        );
        final ownerB = UnexpectedOwnerDestinationDetails(
          owner: Address(_otherProgram.value),
        );
        final ownerDiff = UnexpectedOwnerDestinationDetails(
          owner: Address(_mint.value),
        );
        expect(identical(ownerA, ownerB), isFalse);
        expect(ownerA == ownerA, isTrue);
        expect(ownerA, equals(ownerB));
        expect(ownerA.hashCode, equals(ownerB.hashCode));
        expect(ownerA, isNot(equals(ownerDiff)));
        expect(ownerA, isNot(equals(const FrozenDestinationDetails())));
        expect(
          ownerA.reason,
          InvalidTokenTransferDestinationReason.unexpectedOwner,
        );
        expect(
          ownerA.toString(),
          'UnexpectedOwnerDestinationDetails(owner: $_otherProgram)',
        );

        final mintA = MintMismatchDestinationDetails(
          mint: Address(_mint.value),
        );
        final mintB = MintMismatchDestinationDetails(
          mint: Address(_mint.value),
        );
        final mintDiff = MintMismatchDestinationDetails(
          mint: Address(_otherMint.value),
        );
        expect(identical(mintA, mintB), isFalse);
        expect(mintA == mintA, isTrue);
        expect(mintA, equals(mintB));
        expect(mintA.hashCode, equals(mintB.hashCode));
        expect(mintA, isNot(equals(mintDiff)));
        expect(mintA, isNot(equals(ownerA)));
        expect(
          mintA.reason,
          InvalidTokenTransferDestinationReason.mintMismatch,
        );
        expect(
          mintA.toString(),
          'MintMismatchDestinationDetails(mint: $_mint)',
        );

        final tokenOwnerA = TokenOwnerMismatchDestinationDetails(
          tokenOwner: Address(_otherOwner.value),
        );
        final tokenOwnerB = TokenOwnerMismatchDestinationDetails(
          tokenOwner: Address(_otherOwner.value),
        );
        final tokenOwnerDiff = TokenOwnerMismatchDestinationDetails(
          tokenOwner: Address(_onCurveRecipient.value),
        );
        expect(identical(tokenOwnerA, tokenOwnerB), isFalse);
        expect(tokenOwnerA == tokenOwnerA, isTrue);
        expect(tokenOwnerA, equals(tokenOwnerB));
        expect(tokenOwnerA.hashCode, equals(tokenOwnerB.hashCode));
        expect(tokenOwnerA, isNot(equals(tokenOwnerDiff)));
        expect(tokenOwnerA, isNot(equals(mintA)));
        expect(
          tokenOwnerA.reason,
          InvalidTokenTransferDestinationReason.tokenOwnerMismatch,
        );
        expect(
          tokenOwnerA.toString(),
          'TokenOwnerMismatchDestinationDetails(tokenOwner: $_otherOwner)',
        );

        final unitCases =
            <
              (
                InvalidTokenTransferDestinationDetails Function(),
                InvalidTokenTransferDestinationReason,
                String,
              )
            >[
              (
                UnfundedRecipientDestinationDetails.new,
                InvalidTokenTransferDestinationReason.unfundedRecipient,
                'UnfundedRecipientDestinationDetails()',
              ),
              (
                OffCurveDestinationDetails.new,
                InvalidTokenTransferDestinationReason.offCurve,
                'OffCurveDestinationDetails()',
              ),
              (
                AtaMismatchDestinationDetails.new,
                InvalidTokenTransferDestinationReason.ataMismatch,
                'AtaMismatchDestinationDetails()',
              ),
              (
                MissingTokenAccountDestinationDetails.new,
                InvalidTokenTransferDestinationReason.missingTokenAccount,
                'MissingTokenAccountDestinationDetails()',
              ),
              (
                NotTokenAccountDestinationDetails.new,
                InvalidTokenTransferDestinationReason.notTokenAccount,
                'NotTokenAccountDestinationDetails()',
              ),
              (
                FrozenDestinationDetails.new,
                InvalidTokenTransferDestinationReason.frozen,
                'FrozenDestinationDetails()',
              ),
            ];

        for (var i = 0; i < unitCases.length; i++) {
          final (build, expectedReason, expectedRepr) = unitCases[i];
          final first = build();
          final second = build();
          final other = unitCases[(i + 1) % unitCases.length].$1();

          expect(identical(first, second), isFalse);
          expect(first == first, isTrue);
          expect(first, equals(second));
          expect(first.hashCode, equals(second.hashCode));
          expect(first, isNot(equals(other)));
          expect(first, isNot(equals(ownerA)));
          expect(first.reason, expectedReason);
          expect(first.toString(), expectedRepr);
        }

        final error = InvalidTokenTransferDestinationError(
          message: 'boom',
          destination: _otherOwner,
          recipient: _onCurveRecipient,
          details: ownerA,
        );
        expect(error.destination, _otherOwner);
        expect(error.recipient, _onCurveRecipient);
        expect(
          error.reason,
          InvalidTokenTransferDestinationReason.unexpectedOwner,
        );
        expect(error.toString(), 'InvalidTokenTransferDestinationError: boom');
      },
    );
  });
}
