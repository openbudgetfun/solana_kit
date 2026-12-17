// Auto-generated. Do not edit.
// ignore_for_file: type=lint

/// The address of the Token program.

import 'dart:typed_data';

import 'package:solana_kit_codecs_core/solana_kit_codecs_core.dart';
import 'package:solana_kit_codecs_numbers/solana_kit_codecs_numbers.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';

import '../instructions/instructions.dart';

export 'package:solana_kit_addresses/solana_kit_addresses.dart'
    show tokenProgramAddress;

/// Known accounts for the Token program.
enum TokenAccount {
  mint,
  token,
  multisig,
}

/// Known instructions for the Token program.
enum TokenInstruction {
  initializeMint,
  initializeAccount,
  initializeMultisig,
  transfer,
  approve,
  revoke,
  setAuthority,
  mintTo,
  burn,
  closeAccount,
  freezeAccount,
  thawAccount,
  transferChecked,
  approveChecked,
  mintToChecked,
  burnChecked,
  initializeAccount2,
  syncNative,
  initializeAccount3,
  initializeMultisig2,
  initializeMint2,
  getAccountDataSize,
  initializeImmutableOwner,
  amountToUiAmount,
  uiAmountToAmount,
  withdrawExcessLamports,
  unwrapLamports,
  batch,
}

/// Identifies the type of a Token instruction.
TokenInstruction identifyTokenInstruction(
  Uint8List data,
) {
  if (containsBytes(data, getU8Encoder().encode(0), 0)) {
    return TokenInstruction.initializeMint;
  }
  if (containsBytes(data, getU8Encoder().encode(1), 0)) {
    return TokenInstruction.initializeAccount;
  }
  if (containsBytes(data, getU8Encoder().encode(2), 0)) {
    return TokenInstruction.initializeMultisig;
  }
  if (containsBytes(data, getU8Encoder().encode(3), 0)) {
    return TokenInstruction.transfer;
  }
  if (containsBytes(data, getU8Encoder().encode(4), 0)) {
    return TokenInstruction.approve;
  }
  if (containsBytes(data, getU8Encoder().encode(5), 0)) {
    return TokenInstruction.revoke;
  }
  if (containsBytes(data, getU8Encoder().encode(6), 0)) {
    return TokenInstruction.setAuthority;
  }
  if (containsBytes(data, getU8Encoder().encode(7), 0)) {
    return TokenInstruction.mintTo;
  }
  if (containsBytes(data, getU8Encoder().encode(8), 0)) {
    return TokenInstruction.burn;
  }
  if (containsBytes(data, getU8Encoder().encode(9), 0)) {
    return TokenInstruction.closeAccount;
  }
  if (containsBytes(data, getU8Encoder().encode(10), 0)) {
    return TokenInstruction.freezeAccount;
  }
  if (containsBytes(data, getU8Encoder().encode(11), 0)) {
    return TokenInstruction.thawAccount;
  }
  if (containsBytes(data, getU8Encoder().encode(12), 0)) {
    return TokenInstruction.transferChecked;
  }
  if (containsBytes(data, getU8Encoder().encode(13), 0)) {
    return TokenInstruction.approveChecked;
  }
  if (containsBytes(data, getU8Encoder().encode(14), 0)) {
    return TokenInstruction.mintToChecked;
  }
  if (containsBytes(data, getU8Encoder().encode(15), 0)) {
    return TokenInstruction.burnChecked;
  }
  if (containsBytes(data, getU8Encoder().encode(16), 0)) {
    return TokenInstruction.initializeAccount2;
  }
  if (containsBytes(data, getU8Encoder().encode(17), 0)) {
    return TokenInstruction.syncNative;
  }
  if (containsBytes(data, getU8Encoder().encode(18), 0)) {
    return TokenInstruction.initializeAccount3;
  }
  if (containsBytes(data, getU8Encoder().encode(19), 0)) {
    return TokenInstruction.initializeMultisig2;
  }
  if (containsBytes(data, getU8Encoder().encode(20), 0)) {
    return TokenInstruction.initializeMint2;
  }
  if (containsBytes(data, getU8Encoder().encode(21), 0)) {
    return TokenInstruction.getAccountDataSize;
  }
  if (containsBytes(data, getU8Encoder().encode(22), 0)) {
    return TokenInstruction.initializeImmutableOwner;
  }
  if (containsBytes(data, getU8Encoder().encode(23), 0)) {
    return TokenInstruction.amountToUiAmount;
  }
  if (containsBytes(data, getU8Encoder().encode(24), 0)) {
    return TokenInstruction.uiAmountToAmount;
  }
  if (containsBytes(data, getU8Encoder().encode(38), 0)) {
    return TokenInstruction.withdrawExcessLamports;
  }
  if (containsBytes(data, getU8Encoder().encode(45), 0)) {
    return TokenInstruction.unwrapLamports;
  }
  if (containsBytes(data, getU8Encoder().encode(255), 0)) {
    return TokenInstruction.batch;
  }

  throw SolanaError(
    SolanaErrorCode.programClientsFailedToIdentifyInstruction,
    {
      'instructionData': data,
      'programName': 'token',
    },
  );
}

/// A parsed instruction from the Token program.
sealed class ParsedTokenInstruction {
  const ParsedTokenInstruction(this.instructionType);

  final TokenInstruction instructionType;
}

/// A parsed InitializeMint instruction.
final class ParsedInitializeMint extends ParsedTokenInstruction {
  const ParsedInitializeMint({required this.data})
    : super(TokenInstruction.initializeMint);

  final InitializeMintInstructionData data;
}

/// A parsed InitializeAccount instruction.
final class ParsedInitializeAccount extends ParsedTokenInstruction {
  const ParsedInitializeAccount({required this.data})
    : super(TokenInstruction.initializeAccount);

  final InitializeAccountInstructionData data;
}

/// A parsed InitializeMultisig instruction.
final class ParsedInitializeMultisig extends ParsedTokenInstruction {
  const ParsedInitializeMultisig({required this.data})
    : super(TokenInstruction.initializeMultisig);

  final InitializeMultisigInstructionData data;
}

/// A parsed Transfer instruction.
final class ParsedTransfer extends ParsedTokenInstruction {
  const ParsedTransfer({required this.data}) : super(TokenInstruction.transfer);

  final TransferInstructionData data;
}

/// A parsed Approve instruction.
final class ParsedApprove extends ParsedTokenInstruction {
  const ParsedApprove({required this.data}) : super(TokenInstruction.approve);

  final ApproveInstructionData data;
}

/// A parsed Revoke instruction.
final class ParsedRevoke extends ParsedTokenInstruction {
  const ParsedRevoke({required this.data}) : super(TokenInstruction.revoke);

  final RevokeInstructionData data;
}

/// A parsed SetAuthority instruction.
final class ParsedSetAuthority extends ParsedTokenInstruction {
  const ParsedSetAuthority({required this.data})
    : super(TokenInstruction.setAuthority);

  final SetAuthorityInstructionData data;
}

/// A parsed MintTo instruction.
final class ParsedMintTo extends ParsedTokenInstruction {
  const ParsedMintTo({required this.data}) : super(TokenInstruction.mintTo);

  final MintToInstructionData data;
}

/// A parsed Burn instruction.
final class ParsedBurn extends ParsedTokenInstruction {
  const ParsedBurn({required this.data}) : super(TokenInstruction.burn);

  final BurnInstructionData data;
}

/// A parsed CloseAccount instruction.
final class ParsedCloseAccount extends ParsedTokenInstruction {
  const ParsedCloseAccount({required this.data})
    : super(TokenInstruction.closeAccount);

  final CloseAccountInstructionData data;
}

/// A parsed FreezeAccount instruction.
final class ParsedFreezeAccount extends ParsedTokenInstruction {
  const ParsedFreezeAccount({required this.data})
    : super(TokenInstruction.freezeAccount);

  final FreezeAccountInstructionData data;
}

/// A parsed ThawAccount instruction.
final class ParsedThawAccount extends ParsedTokenInstruction {
  const ParsedThawAccount({required this.data})
    : super(TokenInstruction.thawAccount);

  final ThawAccountInstructionData data;
}

/// A parsed TransferChecked instruction.
final class ParsedTransferChecked extends ParsedTokenInstruction {
  const ParsedTransferChecked({required this.data})
    : super(TokenInstruction.transferChecked);

  final TransferCheckedInstructionData data;
}

/// A parsed ApproveChecked instruction.
final class ParsedApproveChecked extends ParsedTokenInstruction {
  const ParsedApproveChecked({required this.data})
    : super(TokenInstruction.approveChecked);

  final ApproveCheckedInstructionData data;
}

/// A parsed MintToChecked instruction.
final class ParsedMintToChecked extends ParsedTokenInstruction {
  const ParsedMintToChecked({required this.data})
    : super(TokenInstruction.mintToChecked);

  final MintToCheckedInstructionData data;
}

/// A parsed BurnChecked instruction.
final class ParsedBurnChecked extends ParsedTokenInstruction {
  const ParsedBurnChecked({required this.data})
    : super(TokenInstruction.burnChecked);

  final BurnCheckedInstructionData data;
}

/// A parsed InitializeAccount2 instruction.
final class ParsedInitializeAccount2 extends ParsedTokenInstruction {
  const ParsedInitializeAccount2({required this.data})
    : super(TokenInstruction.initializeAccount2);

  final InitializeAccount2InstructionData data;
}

/// A parsed SyncNative instruction.
final class ParsedSyncNative extends ParsedTokenInstruction {
  const ParsedSyncNative({required this.data})
    : super(TokenInstruction.syncNative);

  final SyncNativeInstructionData data;
}

/// A parsed InitializeAccount3 instruction.
final class ParsedInitializeAccount3 extends ParsedTokenInstruction {
  const ParsedInitializeAccount3({required this.data})
    : super(TokenInstruction.initializeAccount3);

  final InitializeAccount3InstructionData data;
}

/// A parsed InitializeMultisig2 instruction.
final class ParsedInitializeMultisig2 extends ParsedTokenInstruction {
  const ParsedInitializeMultisig2({required this.data})
    : super(TokenInstruction.initializeMultisig2);

  final InitializeMultisig2InstructionData data;
}

/// A parsed InitializeMint2 instruction.
final class ParsedInitializeMint2 extends ParsedTokenInstruction {
  const ParsedInitializeMint2({required this.data})
    : super(TokenInstruction.initializeMint2);

  final InitializeMint2InstructionData data;
}

/// A parsed GetAccountDataSize instruction.
final class ParsedGetAccountDataSize extends ParsedTokenInstruction {
  const ParsedGetAccountDataSize({required this.data})
    : super(TokenInstruction.getAccountDataSize);

  final GetAccountDataSizeInstructionData data;
}

/// A parsed InitializeImmutableOwner instruction.
final class ParsedInitializeImmutableOwner extends ParsedTokenInstruction {
  const ParsedInitializeImmutableOwner({required this.data})
    : super(TokenInstruction.initializeImmutableOwner);

  final InitializeImmutableOwnerInstructionData data;
}

/// A parsed AmountToUiAmount instruction.
final class ParsedAmountToUiAmount extends ParsedTokenInstruction {
  const ParsedAmountToUiAmount({required this.data})
    : super(TokenInstruction.amountToUiAmount);

  final AmountToUiAmountInstructionData data;
}

/// A parsed UiAmountToAmount instruction.
final class ParsedUiAmountToAmount extends ParsedTokenInstruction {
  const ParsedUiAmountToAmount({required this.data})
    : super(TokenInstruction.uiAmountToAmount);

  final UiAmountToAmountInstructionData data;
}

/// A parsed WithdrawExcessLamports instruction.
final class ParsedWithdrawExcessLamports extends ParsedTokenInstruction {
  const ParsedWithdrawExcessLamports({required this.data})
    : super(TokenInstruction.withdrawExcessLamports);

  final WithdrawExcessLamportsInstructionData data;
}

/// A parsed UnwrapLamports instruction.
final class ParsedUnwrapLamports extends ParsedTokenInstruction {
  const ParsedUnwrapLamports({required this.data})
    : super(TokenInstruction.unwrapLamports);

  final UnwrapLamportsInstructionData data;
}

/// A parsed Batch instruction.
final class ParsedBatch extends ParsedTokenInstruction {
  const ParsedBatch({required this.data}) : super(TokenInstruction.batch);

  final BatchInstructionData data;
}

/// Parses a Token instruction.
ParsedTokenInstruction parseTokenInstruction(
  Instruction instruction,
) {
  return switch (identifyTokenInstruction(
    instruction.data ?? Uint8List(0),
  )) {
    TokenInstruction.initializeMint => ParsedInitializeMint(
      data: parseInitializeMintInstruction(instruction),
    ),
    TokenInstruction.initializeAccount => ParsedInitializeAccount(
      data: parseInitializeAccountInstruction(instruction),
    ),
    TokenInstruction.initializeMultisig => ParsedInitializeMultisig(
      data: parseInitializeMultisigInstruction(instruction),
    ),
    TokenInstruction.transfer => ParsedTransfer(
      data: parseTransferInstruction(instruction),
    ),
    TokenInstruction.approve => ParsedApprove(
      data: parseApproveInstruction(instruction),
    ),
    TokenInstruction.revoke => ParsedRevoke(
      data: parseRevokeInstruction(instruction),
    ),
    TokenInstruction.setAuthority => ParsedSetAuthority(
      data: parseSetAuthorityInstruction(instruction),
    ),
    TokenInstruction.mintTo => ParsedMintTo(
      data: parseMintToInstruction(instruction),
    ),
    TokenInstruction.burn => ParsedBurn(
      data: parseBurnInstruction(instruction),
    ),
    TokenInstruction.closeAccount => ParsedCloseAccount(
      data: parseCloseAccountInstruction(instruction),
    ),
    TokenInstruction.freezeAccount => ParsedFreezeAccount(
      data: parseFreezeAccountInstruction(instruction),
    ),
    TokenInstruction.thawAccount => ParsedThawAccount(
      data: parseThawAccountInstruction(instruction),
    ),
    TokenInstruction.transferChecked => ParsedTransferChecked(
      data: parseTransferCheckedInstruction(instruction),
    ),
    TokenInstruction.approveChecked => ParsedApproveChecked(
      data: parseApproveCheckedInstruction(instruction),
    ),
    TokenInstruction.mintToChecked => ParsedMintToChecked(
      data: parseMintToCheckedInstruction(instruction),
    ),
    TokenInstruction.burnChecked => ParsedBurnChecked(
      data: parseBurnCheckedInstruction(instruction),
    ),
    TokenInstruction.initializeAccount2 => ParsedInitializeAccount2(
      data: parseInitializeAccount2Instruction(instruction),
    ),
    TokenInstruction.syncNative => ParsedSyncNative(
      data: parseSyncNativeInstruction(instruction),
    ),
    TokenInstruction.initializeAccount3 => ParsedInitializeAccount3(
      data: parseInitializeAccount3Instruction(instruction),
    ),
    TokenInstruction.initializeMultisig2 => ParsedInitializeMultisig2(
      data: parseInitializeMultisig2Instruction(instruction),
    ),
    TokenInstruction.initializeMint2 => ParsedInitializeMint2(
      data: parseInitializeMint2Instruction(instruction),
    ),
    TokenInstruction.getAccountDataSize => ParsedGetAccountDataSize(
      data: parseGetAccountDataSizeInstruction(instruction),
    ),
    TokenInstruction.initializeImmutableOwner => ParsedInitializeImmutableOwner(
      data: parseInitializeImmutableOwnerInstruction(instruction),
    ),
    TokenInstruction.amountToUiAmount => ParsedAmountToUiAmount(
      data: parseAmountToUiAmountInstruction(instruction),
    ),
    TokenInstruction.uiAmountToAmount => ParsedUiAmountToAmount(
      data: parseUiAmountToAmountInstruction(instruction),
    ),
    TokenInstruction.withdrawExcessLamports => ParsedWithdrawExcessLamports(
      data: parseWithdrawExcessLamportsInstruction(instruction),
    ),
    TokenInstruction.unwrapLamports => ParsedUnwrapLamports(
      data: parseUnwrapLamportsInstruction(instruction),
    ),
    TokenInstruction.batch => ParsedBatch(
      data: parseBatchInstruction(instruction),
    ),
  };
}
