import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart';
import 'package:solana_kit_codecs_core/solana_kit_codecs_core.dart';
import 'package:solana_kit_codecs_numbers/solana_kit_codecs_numbers.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';

/// Identifies the legacy Associated Token Account instruction discriminator in
/// [data] (`0` create, `1` create idempotent, `2` recover nested).
///
/// For `CreateAssociatedTokenWithArgs` (discriminator `3`), use
/// [parseCreateAssociatedTokenWithArgsInstruction] directly.
AssociatedTokenInstruction identifyAssociatedTokenInstruction(Uint8List data) {
  if (containsBytes(data, getU8Encoder().encode(0), 0)) {
    return AssociatedTokenInstruction.createAssociatedToken;
  }
  if (containsBytes(data, getU8Encoder().encode(1), 0)) {
    return AssociatedTokenInstruction.createAssociatedTokenIdempotent;
  }
  if (containsBytes(data, getU8Encoder().encode(2), 0)) {
    return AssociatedTokenInstruction.recoverNestedAssociatedToken;
  }

  throw SolanaError(SolanaErrorCode.programClientsFailedToIdentifyInstruction, {
    'instructionData': data,
    'programName': 'associatedToken',
  });
}

/// A parsed instruction from the legacy 3-variant Associated Token Account
/// instruction set.
///
/// `CreateAssociatedTokenWithArgs` (discriminator `3`) is intentionally kept on
/// its standalone parser ([parseCreateAssociatedTokenWithArgsInstruction]) so
/// existing exhaustive `switch` expressions over
/// [ParsedAssociatedTokenInstruction] remain source-compatible.
@immutable
sealed class ParsedAssociatedTokenInstruction {
  /// Creates a [ParsedAssociatedTokenInstruction] with [instructionType].
  const ParsedAssociatedTokenInstruction(this.instructionType);

  /// The identified Associated Token Account instruction variant.
  final AssociatedTokenInstruction instructionType;
}

/// A parsed `CreateAssociatedToken` instruction.
@immutable
final class ParsedCreateAssociatedToken
    extends ParsedAssociatedTokenInstruction {
  /// Creates a [ParsedCreateAssociatedToken] holding decoded [data].
  const ParsedCreateAssociatedToken({required this.data})
    : super(AssociatedTokenInstruction.createAssociatedToken);

  /// The decoded canonical `CreateAssociatedToken` instruction data.
  final CreateAssociatedTokenInstructionData data;
}

/// A parsed `CreateAssociatedTokenIdempotent` instruction.
@immutable
final class ParsedCreateAssociatedTokenIdempotent
    extends ParsedAssociatedTokenInstruction {
  /// Creates a [ParsedCreateAssociatedTokenIdempotent] holding decoded [data].
  const ParsedCreateAssociatedTokenIdempotent({required this.data})
    : super(AssociatedTokenInstruction.createAssociatedTokenIdempotent);

  /// The decoded canonical `CreateAssociatedTokenIdempotent` instruction data.
  final CreateAssociatedTokenIdempotentInstructionData data;
}

/// A parsed `RecoverNestedAssociatedToken` instruction.
@immutable
final class ParsedRecoverNestedAssociatedToken
    extends ParsedAssociatedTokenInstruction {
  /// Creates a [ParsedRecoverNestedAssociatedToken] holding decoded [data].
  const ParsedRecoverNestedAssociatedToken({required this.data})
    : super(AssociatedTokenInstruction.recoverNestedAssociatedToken);

  /// The decoded canonical `RecoverNestedAssociatedToken` instruction data.
  final RecoverNestedAssociatedTokenInstructionData data;
}

/// Parses a legacy Associated Token Account [instruction] (`0` create, `1`
/// create idempotent, `2` recover nested) using the canonical
/// `solana_kit_associated_token_account` parsers.
///
/// For `CreateAssociatedTokenWithArgs` (discriminator `3`), call
/// [parseCreateAssociatedTokenWithArgsInstruction] directly.
ParsedAssociatedTokenInstruction parseAssociatedTokenInstruction(
  Instruction instruction,
) {
  final data = instruction.data ?? Uint8List(0);
  if (containsBytes(data, getU8Encoder().encode(0), 0)) {
    return ParsedCreateAssociatedToken(
      data: parseCreateAssociatedTokenInstruction(instruction),
    );
  }
  if (containsBytes(data, getU8Encoder().encode(1), 0)) {
    return ParsedCreateAssociatedTokenIdempotent(
      data: parseCreateAssociatedTokenIdempotentInstruction(instruction),
    );
  }
  if (containsBytes(data, getU8Encoder().encode(2), 0)) {
    return ParsedRecoverNestedAssociatedToken(
      data: parseRecoverNestedAssociatedTokenInstruction(instruction),
    );
  }

  throw SolanaError(SolanaErrorCode.programClientsFailedToIdentifyInstruction, {
    'instructionData': data,
    'programName': 'associatedToken',
  });
}
