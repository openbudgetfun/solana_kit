import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_instruction_plans/solana_kit_instruction_plans.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:solana_kit_keys/solana_kit_keys.dart';
import 'package:solana_kit_signers/solana_kit_signers.dart';
import 'package:solana_kit_transactions/solana_kit_transactions.dart';
import 'package:test/test.dart';

const _program = Address('11111111111111111111111111111111');
const _addressA = Address('11111111111111111111111111111111');
const _addressB = Address('22222222222222222222222222222222');
const _addressC = Address('33333333333333333333333333333333');

void main() {
  group('getSignersFromInstructionPlan', () {
    test('extracts signers from a single instruction plan', () {
      final signerA = _Partial(_addressA);
      final signerB = _Modifying(_addressB);

      final extracted = getSignersFromInstructionPlan(
        singleInstructionPlan(_instruction([signerA, signerB])),
      );

      expect(extracted, [signerA, signerB]);
    });

    test('extracts signers from a sequential instruction plan', () {
      final signerA = _Partial(_addressA);
      final signerB = _Modifying(_addressB);

      final extracted = getSignersFromInstructionPlan(
        sequentialInstructionPlan([
          _instruction([signerA]),
          _instruction([signerB]),
        ]),
      );

      expect(extracted, [signerA, signerB]);
    });

    test(
      'extracts signers from a non-divisible sequential instruction plan',
      () {
        final signerA = _Partial(_addressA);
        final signerB = _Modifying(_addressB);

        final extracted = getSignersFromInstructionPlan(
          nonDivisibleSequentialInstructionPlan([
            _instruction([signerA]),
            _instruction([signerB]),
          ]),
        );

        expect(extracted, [signerA, signerB]);
      },
    );

    test('extracts signers from a parallel instruction plan', () {
      final signerA = _Partial(_addressA);
      final signerB = _Modifying(_addressB);

      final extracted = getSignersFromInstructionPlan(
        parallelInstructionPlan([
          _instruction([signerA]),
          _instruction([signerB]),
        ]),
      );

      expect(extracted, [signerA, signerB]);
    });

    test('extracts signers from nested instruction plans', () {
      final signerA = _Partial(_addressA);
      final signerB = _Partial(_addressB);
      final signerC = _Modifying(_addressC);

      final extracted = getSignersFromInstructionPlan(
        sequentialInstructionPlan([
          _instruction([signerA]),
          parallelInstructionPlan([
            nonDivisibleSequentialInstructionPlan([
              _instruction([signerB]),
            ]),
            _instruction([signerC]),
          ]),
        ]),
      );

      expect(extracted, [signerA, signerB, signerC]);
    });

    test('removes duplicated signers across instructions', () {
      final signerA = _Partial(_addressA);
      final signerB = _Modifying(_addressB);

      final extracted = getSignersFromInstructionPlan(
        parallelInstructionPlan([
          _instruction([signerA, signerB]),
          sequentialInstructionPlan([
            _instruction([signerB]),
            _instruction([signerA]),
          ]),
        ]),
      );

      expect(extracted, [signerA, signerB]);
    });

    test('throws when different signers share the same address', () {
      final plan = sequentialInstructionPlan([
        _instruction([_Partial(_addressA)]),
        _instruction([_Modifying(_addressA)]),
      ]);

      expect(
        () => getSignersFromInstructionPlan(plan),
        throwsA(
          isA<SolanaError>().having(
            (error) => error.code,
            'code',
            SolanaErrorCode.signerAddressCannotHaveMultipleSigners,
          ),
        ),
      );
    });

    test('ignores instructions without signers', () {
      final signerA = _Partial(_addressA);
      final plan = sequentialInstructionPlan([
        const Instruction(programAddress: _program),
        const Instruction(
          programAddress: _program,
          accounts: [
            AccountMeta(address: _addressB, role: AccountRole.writable),
          ],
        ),
        _instruction([signerA]),
      ]);

      expect(getSignersFromInstructionPlan(plan), [signerA]);
    });

    test('returns an empty list when the plan has no signers', () {
      final plan = parallelInstructionPlan([
        const Instruction(programAddress: _program),
        sequentialInstructionPlan(<Object>[]),
      ]);

      expect(getSignersFromInstructionPlan(plan), isEmpty);
    });

    test('skips message packer plans without requesting their packer', () {
      final signerA = _Partial(_addressA);
      var requested = 0;
      final messagePackerPlan = MessagePackerInstructionPlan(
        getMessagePacker: () {
          requested++;
          throw StateError('message packer must not be requested');
        },
      );

      final extracted = getSignersFromInstructionPlan(
        sequentialInstructionPlan([
          _instruction([signerA]),
          messagePackerPlan,
        ]),
      );

      expect(extracted, [signerA]);
      expect(requested, 0);
    });
  });
}

Instruction _instruction(List<Object> signers) {
  return Instruction(
    programAddress: _program,
    accounts: [
      for (final signer in signers)
        AccountSignerMeta(
          address: signer is TransactionPartialSigner
              ? signer.address
              : (signer as TransactionModifyingSigner).address,
          role: AccountRole.readonlySigner,
          signer: signer,
        ),
    ],
  );
}

final class _Partial implements TransactionPartialSigner {
  _Partial(this.address);

  @override
  final Address address;

  @override
  Future<List<Map<Address, SignatureBytes>>> signTransactions(
    List<Transaction> transactions, [
    TransactionSignerConfig? config,
  ]) async => [for (final _ in transactions) <Address, SignatureBytes>{}];
}

final class _Modifying implements TransactionModifyingSigner {
  _Modifying(this.address);

  @override
  final Address address;

  @override
  Future<List<Transaction>> modifyAndSignTransactions(
    List<Transaction> transactions, [
    TransactionSignerConfig? config,
  ]) async => transactions;
}
