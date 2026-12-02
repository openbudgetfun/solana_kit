import 'package:solana_kit_instruction_plans/src/instruction_plan.dart';
import 'package:solana_kit_signers/solana_kit_signers.dart';

/// Extracts and deduplicates the transaction signers attached to the
/// instructions of [instructionPlan].
///
/// Signers that share an address are de-duplicated. Two different signer
/// objects for the same address throw a `SolanaError` with code
/// `signerAddressCannotHaveMultipleSigners`.
///
/// Message packer plans are skipped. Their instructions exist only once they
/// are packed into a transaction message, so this function does not call
/// [MessagePackerInstructionPlan.getMessagePacker]. Read those signers with
/// [getSignersFromTransactionMessage] on the packed messages.
///
/// Added in @solana/kit v8.6.0, where it is exported from `@solana/signers`.
/// It lives in this package because [InstructionPlan] is defined here and
/// `solana_kit_instruction_plans` already depends on `solana_kit_signers`.
/// The reverse dependency would be a publish cycle.
List<Object> getSignersFromInstructionPlan(InstructionPlan instructionPlan) {
  final signers = <Object>[];

  for (final plan in flattenInstructionPlan(instructionPlan)) {
    if (plan is SingleInstructionPlan) {
      signers.addAll(getSignersFromInstruction(plan.instruction));
    }
  }

  return deduplicateSigners(signers);
}
