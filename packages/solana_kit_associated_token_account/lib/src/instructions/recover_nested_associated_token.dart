import 'package:meta/meta.dart';
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_codecs_core/solana_kit_codecs_core.dart';
import 'package:solana_kit_codecs_data_structures/solana_kit_codecs_data_structures.dart';
import 'package:solana_kit_codecs_numbers/solana_kit_codecs_numbers.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';

/// Data for the nested ATA recovery instruction.
@immutable
class RecoverNestedAssociatedTokenInstructionData {
  /// Creates [RecoverNestedAssociatedTokenInstructionData].
  const RecoverNestedAssociatedTokenInstructionData({this.discriminator = 2});

  /// The ATA instruction discriminator.
  final int discriminator;

  @override
  String toString() {
    return 'RecoverNestedAssociatedTokenInstructionData('
        'discriminator: $discriminator)';
  }

  @override
  bool operator ==(Object other) {
    return other is RecoverNestedAssociatedTokenInstructionData &&
        other.discriminator == discriminator;
  }

  @override
  int get hashCode => discriminator.hashCode;
}

/// Returns the encoder for [RecoverNestedAssociatedTokenInstructionData].
Encoder<RecoverNestedAssociatedTokenInstructionData>
getRecoverNestedAssociatedTokenInstructionDataEncoder() {
  final structEncoder = getStructEncoder(<(String, Encoder<Object?>)>[
    ('discriminator', getU8Encoder()),
  ]);

  return transformEncoder(
    structEncoder,
    (value) => <String, Object?>{'discriminator': value.discriminator},
  );
}

/// Returns the decoder for [RecoverNestedAssociatedTokenInstructionData].
Decoder<RecoverNestedAssociatedTokenInstructionData>
getRecoverNestedAssociatedTokenInstructionDataDecoder() {
  final structDecoder = getStructDecoder(<(String, Decoder<Object?>)>[
    ('discriminator', getU8Decoder()),
  ]);

  return transformDecoder(
    structDecoder,
    (map, bytes, offset) => RecoverNestedAssociatedTokenInstructionData(
      discriminator: map['discriminator']! as int,
    ),
  );
}

/// Returns the codec for [RecoverNestedAssociatedTokenInstructionData].
Codec<
  RecoverNestedAssociatedTokenInstructionData,
  RecoverNestedAssociatedTokenInstructionData
>
getRecoverNestedAssociatedTokenInstructionDataCodec() {
  return combineCodec(
    getRecoverNestedAssociatedTokenInstructionDataEncoder(),
    getRecoverNestedAssociatedTokenInstructionDataDecoder(),
  );
}

/// Creates the nested ATA recovery instruction.
///
/// Accounts are: nested associated account (writable), nested token mint
/// (readonly), destination associated account (writable), owner associated
/// account (readonly), owner token mint (readonly), wallet (writableSigner for
/// single-owner recovery, or writable non-signer when [multiSigners] is
/// non-empty), and [tokenProgram] (readonly).
///
/// When [nestedTokenProgram] is provided, it is placed at index 7 (slot 8) as a
/// readonly account for mixed-mint recovery where the nested mint uses a
/// different token program from the owner mint.
///
/// When [multiSigners] is non-empty, [walletAddress] is marked writable
/// (non-signer), slot 8 (index 7) is always included as readonly
/// [nestedTokenProgram] defaulting to [tokenProgram], and each address in
/// [multiSigners] is appended in order as a readonlySigner.
Instruction getRecoverNestedAssociatedTokenInstruction({
  required Address programAddress,
  required Address nestedAssociatedAccountAddress,
  required Address nestedTokenMintAddress,
  required Address destinationAssociatedAccountAddress,
  required Address ownerAssociatedAccountAddress,
  required Address ownerTokenMintAddress,
  required Address walletAddress,
  required Address tokenProgram,
  Address? nestedTokenProgram,
  List<Address>? multiSigners,
}) {
  const instructionData = RecoverNestedAssociatedTokenInstructionData();
  final hasMultiSigners = multiSigners != null && multiSigners.isNotEmpty;
  final resolvedNestedTokenProgram = hasMultiSigners
      ? (nestedTokenProgram ?? tokenProgram)
      : nestedTokenProgram;

  return Instruction(
    programAddress: programAddress,
    accounts: [
      AccountMeta(
        address: nestedAssociatedAccountAddress,
        role: AccountRole.writable,
      ),
      AccountMeta(address: nestedTokenMintAddress, role: AccountRole.readonly),
      AccountMeta(
        address: destinationAssociatedAccountAddress,
        role: AccountRole.writable,
      ),
      AccountMeta(
        address: ownerAssociatedAccountAddress,
        role: AccountRole.readonly,
      ),
      AccountMeta(address: ownerTokenMintAddress, role: AccountRole.readonly),
      AccountMeta(
        address: walletAddress,
        role: hasMultiSigners
            ? AccountRole.writable
            : AccountRole.writableSigner,
      ),
      AccountMeta(address: tokenProgram, role: AccountRole.readonly),
      if (resolvedNestedTokenProgram != null)
        AccountMeta(
          address: resolvedNestedTokenProgram,
          role: AccountRole.readonly,
        ),
      if (hasMultiSigners)
        for (final signer in multiSigners)
          AccountMeta(address: signer, role: AccountRole.readonlySigner),
    ],
    data: getRecoverNestedAssociatedTokenInstructionDataEncoder().encode(
      instructionData,
    ),
  );
}

/// Parses a nested ATA recovery instruction from [instruction].
RecoverNestedAssociatedTokenInstructionData
parseRecoverNestedAssociatedTokenInstruction(Instruction instruction) {
  return getRecoverNestedAssociatedTokenInstructionDataDecoder().decode(
    instruction.data!,
  );
}
