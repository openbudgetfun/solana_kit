import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';

/// Identifies the legacy Associated Token Account instruction discriminator in
/// [data] (`0` create, `1` create idempotent, `2` recover nested).
///
/// For `CreateAssociatedTokenWithArgs` (discriminator `3`), use
/// [parseCreateAssociatedTokenWithArgsInstruction] directly.
AssociatedTokenInstruction identifyAssociatedTokenInstruction(Uint8List data) {
  return _legacyInstruction(data).type;
}

({
  AssociatedTokenInstruction type,
  ParsedAssociatedTokenInstruction Function(Instruction) parse,
})
_legacyInstruction(Uint8List data) {
  return switch (data.firstOrNull) {
    0 => (
      type: AssociatedTokenInstruction.createAssociatedToken,
      parse: (instruction) => ParsedCreateAssociatedToken(
        data: parseCreateAssociatedTokenInstruction(instruction),
      ),
    ),
    1 => (
      type: AssociatedTokenInstruction.createAssociatedTokenIdempotent,
      parse: (instruction) => ParsedCreateAssociatedTokenIdempotent(
        data: parseCreateAssociatedTokenIdempotentInstruction(instruction),
      ),
    ),
    2 => (
      type: AssociatedTokenInstruction.recoverNestedAssociatedToken,
      parse: (instruction) => ParsedRecoverNestedAssociatedToken(
        data: parseRecoverNestedAssociatedTokenInstruction(instruction),
      ),
    ),
    _ => throw SolanaError(
      SolanaErrorCode.programClientsFailedToIdentifyInstruction,
      {'instructionData': data, 'programName': 'associatedToken'},
    ),
  };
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
/// `solana_kit_associated_token_account` parsers, enforcing the exact 1-byte
/// legacy instruction payload length.
///
/// For `CreateAssociatedTokenWithArgs` (discriminator `3`), call
/// [parseCreateAssociatedTokenWithArgsInstruction] directly.
ParsedAssociatedTokenInstruction parseAssociatedTokenInstruction(
  Instruction instruction,
) {
  final data = instruction.data ?? Uint8List(0);
  final legacy = _legacyInstruction(data);

  if (data.length != 1) {
    throw SolanaError(SolanaErrorCode.codecsInvalidByteLength, {
      'codecDescription': '${legacy.type.name} instruction decoder',
      'expected': 1,
      'bytesLength': data.length,
    });
  }

  return legacy.parse(instruction);
}
