import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';

import 'package:solana_kit_transaction_messages/src/compile_accounts.dart';
import 'package:solana_kit_transaction_messages/src/transaction_message.dart';

/// The maximum number of unique signer addresses in a transaction message.
const maxTransactionSignerAddresses = 12;

/// The maximum number of unique account addresses in a legacy or v0 message.
///
/// Version 1 messages use [maxTransactionV1AccountAddresses].
const maxTransactionAccountAddresses = 64;

/// The maximum number of unique account addresses in a version 1 message.
///
/// SIMD-0596 raises the v1 account-lock limit from 64 to 96. Legacy and v0
/// messages stay at [maxTransactionAccountAddresses]. The version 1 wire size
/// limit remains 4096 bytes (`transactionV1SizeLimit`) and can be reached
/// before this account count. The static account count is a `u8`, so 96 fits
/// the message codec.
///
/// Clusters reject locks above 64 until `increase_tx_v1_account_lock_limit`
/// (`8ZVMrzG6pPBREHMbHNyrErKJsXA7b1vg9e1iycSooCeY`) is active. This client
/// still accepts a 65- to 96-account v1 message so it can be built ahead of
/// activation.
const maxTransactionV1AccountAddresses = 96;

/// Account-lock limit for [version].
int maxTransactionAccountAddressesFor(TransactionVersion version) {
  return switch (version) {
    TransactionVersion.legacy ||
    TransactionVersion.v0 => maxTransactionAccountAddresses,
    TransactionVersion.v1 => maxTransactionV1AccountAddresses,
  };
}

/// The maximum number of instructions in a transaction message.
const maxTransactionInstructions = 64;

/// The maximum number of account references in a single instruction.
const maxAccountsPerInstruction = 255;

/// Asserts that [transactionMessage] satisfies the transaction message limits
/// enforced by the Agave runtime.
void assertTransactionMessageIsWithinLimits(
  TransactionMessage transactionMessage, {
  List<OrderedAccount>? orderedAccounts,
}) {
  final instructions = transactionMessage.instructions;
  final feePayer = transactionMessage.feePayer;
  final accounts =
      orderedAccounts ??
      (feePayer == null
          ? null
          : getOrderedAccountsFromInstructions(feePayer, instructions));

  if (accounts != null) {
    final accountLimit = maxTransactionAccountAddressesFor(
      transactionMessage.version,
    );

    if (accounts.length > accountLimit) {
      throw SolanaError(SolanaErrorCode.transactionTooManyAccountAddresses, {
        'actualCount': accounts.length,
        'maxAllowed': accountLimit,
      });
    }

    final signerCount = accounts.where(_isSignerAccount).length;

    if (signerCount > maxTransactionSignerAddresses) {
      throw SolanaError(SolanaErrorCode.transactionTooManySignerAddresses, {
        'actualCount': signerCount,
        'maxAllowed': maxTransactionSignerAddresses,
      });
    }
  }

  if (instructions.length > maxTransactionInstructions) {
    throw SolanaError(SolanaErrorCode.transactionTooManyInstructions, {
      'actualCount': instructions.length,
      'maxAllowed': maxTransactionInstructions,
    });
  }

  for (var index = 0; index < instructions.length; index++) {
    final accountCount = instructions[index].accounts?.length ?? 0;

    if (accountCount > maxAccountsPerInstruction) {
      throw SolanaError(
        SolanaErrorCode.transactionTooManyAccountsInInstruction,
        {
          'instructionIndex': index,
          'actualCount': accountCount,
          'maxAllowed': maxAccountsPerInstruction,
        },
      );
    }
  }
}

bool _isSignerAccount(OrderedAccount account) => isSignerRole(account.role);
