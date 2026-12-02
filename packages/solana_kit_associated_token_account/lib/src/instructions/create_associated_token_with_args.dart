import 'package:meta/meta.dart';
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_codecs_core/solana_kit_codecs_core.dart';
import 'package:solana_kit_codecs_data_structures/solana_kit_codecs_data_structures.dart';
import 'package:solana_kit_codecs_numbers/solana_kit_codecs_numbers.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';

/// Wire size of a CreateWithArgs instruction. The program rejects any other
/// length.
const createAssociatedTokenWithArgsDataLength = 7;

const int _createWithArgsDiscriminator = 3;
const int _maxU32 = 4294967295;

/// Whether CreateWithArgs behaves like Create or CreateIdempotent.
///
/// These are the `CreateMode` values from the associated-token-account
/// program. Any other mode byte is rejected.
enum CreateAssociatedTokenMode {
  /// Create the account and fail if it already exists.
  always(0),

  /// Create the account, or succeed if it already exists.
  idempotent(1);

  const CreateAssociatedTokenMode(this.value);

  /// The on-chain mode byte.
  final int value;
}

/// Data for the ATA CreateWithArgs instruction (discriminator 3).
///
/// The wire layout is exactly 7 bytes: discriminator, mode, bump hint, then
/// a little-endian `u32` account-length hint. A bump or account length of 0
/// means that hint is absent. A real bump of 0 cannot be hinted.
@immutable
class CreateAssociatedTokenWithArgsInstructionData {
  /// Creates [CreateAssociatedTokenWithArgsInstructionData].
  const CreateAssociatedTokenWithArgsInstructionData({
    required this.mode,
    this.discriminator = _createWithArgsDiscriminator,
    this.bump,
    this.accountLength,
  });

  /// The ATA instruction discriminator. CreateWithArgs is 3.
  final int discriminator;

  /// Create or idempotent create.
  final CreateAssociatedTokenMode mode;

  /// ATA PDA bump hint, from 1 to 255.
  ///
  /// Null omits the hint. `findAssociatedTokenPdaSync` returns a bump that
  /// can be passed here. This builder does not derive one.
  final int? bump;

  /// Account data length hint, from 1 to 2^32-1.
  ///
  /// Null omits the hint. Zero is the on-wire sentinel for "absent" and is
  /// rejected.
  final int? accountLength;

  @override
  String toString() {
    return 'CreateAssociatedTokenWithArgsInstructionData('
        'discriminator: $discriminator, mode: $mode, bump: $bump, '
        'accountLength: $accountLength)';
  }

  @override
  bool operator ==(Object other) {
    return other is CreateAssociatedTokenWithArgsInstructionData &&
        other.discriminator == discriminator &&
        other.mode == mode &&
        other.bump == bump &&
        other.accountLength == accountLength;
  }

  @override
  int get hashCode => Object.hash(discriminator, mode, bump, accountLength);
}

/// Returns the encoder for [CreateAssociatedTokenWithArgsInstructionData].
Encoder<CreateAssociatedTokenWithArgsInstructionData>
getCreateAssociatedTokenWithArgsInstructionDataEncoder() {
  final structEncoder = getStructEncoder(<(String, Encoder<Object?>)>[
    ('discriminator', getU8Encoder()),
    ('mode', getU8Encoder()),
    ('bump', getU8Encoder()),
    ('accountLength', getU32Encoder()),
  ]);

  return transformEncoder(structEncoder, (value) {
    _assertCreateWithArgs(value);

    return <String, Object?>{
      'discriminator': value.discriminator,
      'mode': value.mode.value,
      'bump': value.bump ?? 0,
      'accountLength': value.accountLength ?? 0,
    };
  });
}

/// Returns the decoder for [CreateAssociatedTokenWithArgsInstructionData].
///
/// The bytes passed to `decode` must be exactly 7 bytes long. The program
/// rejects a short payload and a trailing byte.
Decoder<CreateAssociatedTokenWithArgsInstructionData>
getCreateAssociatedTokenWithArgsInstructionDataDecoder() {
  final structDecoder = getStructDecoder(<(String, Decoder<Object?>)>[
    ('discriminator', getU8Decoder()),
    ('mode', getU8Decoder()),
    ('bump', getU8Decoder()),
    ('accountLength', getU32Decoder()),
  ]);

  return FixedSizeDecoder(
    fixedSize: createAssociatedTokenWithArgsDataLength,
    read: (bytes, offset) {
      final remaining = bytes.length - offset;

      if (remaining != createAssociatedTokenWithArgsDataLength) {
        throw ArgumentError.value(
          remaining,
          'data',
          'CreateWithArgs instruction data is exactly '
              '$createAssociatedTokenWithArgsDataLength bytes',
        );
      }

      final (map, next) = structDecoder.read(bytes, offset);

      return (_dataFromMap(map), next);
    },
  );
}

/// Returns the codec for [CreateAssociatedTokenWithArgsInstructionData].
Codec<
  CreateAssociatedTokenWithArgsInstructionData,
  CreateAssociatedTokenWithArgsInstructionData
>
getCreateAssociatedTokenWithArgsInstructionDataCodec() {
  return combineCodec(
    getCreateAssociatedTokenWithArgsInstructionDataEncoder(),
    getCreateAssociatedTokenWithArgsInstructionDataDecoder(),
  );
}

/// Creates the ATA CreateWithArgs instruction.
///
/// Accounts match Create: payer, associated token account, owner, mint,
/// system program, and token program. [rentSysvar] is appended only when it
/// is passed. The program accepts the rent sysvar but does not require it,
/// and supplying it can increase compute use.
///
/// The cluster accepts this instruction only after `replace_ata_with_p_ata`
/// (`pata6uFabFDejC1U7rpmFj9s1FhmiPyWk6D51U1ksx3`) activates. Create and
/// CreateIdempotent are unchanged.
Instruction getCreateAssociatedTokenWithArgsInstruction({
  required Address programAddress,
  required Address payer,
  required Address ata,
  required Address owner,
  required Address mint,
  required Address systemProgram,
  required Address tokenProgram,
  required CreateAssociatedTokenMode mode,
  int? bump,
  int? accountLength,
  Address? rentSysvar,
}) {
  final instructionData = CreateAssociatedTokenWithArgsInstructionData(
    mode: mode,
    bump: bump,
    accountLength: accountLength,
  );

  return Instruction(
    programAddress: programAddress,
    accounts: [
      AccountMeta(address: payer, role: AccountRole.writableSigner),
      AccountMeta(address: ata, role: AccountRole.writable),
      AccountMeta(address: owner, role: AccountRole.readonly),
      AccountMeta(address: mint, role: AccountRole.readonly),
      AccountMeta(address: systemProgram, role: AccountRole.readonly),
      AccountMeta(address: tokenProgram, role: AccountRole.readonly),
      if (rentSysvar != null)
        AccountMeta(address: rentSysvar, role: AccountRole.readonly),
    ],
    data: getCreateAssociatedTokenWithArgsInstructionDataEncoder().encode(
      instructionData,
    ),
  );
}

/// Backwards-compatible alias with the explicit "Account" noun included.
Instruction getCreateAssociatedTokenAccountWithArgsInstruction({
  required Address programAddress,
  required Address payer,
  required Address ata,
  required Address owner,
  required Address mint,
  required Address systemProgram,
  required Address tokenProgram,
  required CreateAssociatedTokenMode mode,
  int? bump,
  int? accountLength,
  Address? rentSysvar,
}) {
  return getCreateAssociatedTokenWithArgsInstruction(
    programAddress: programAddress,
    payer: payer,
    ata: ata,
    owner: owner,
    mint: mint,
    systemProgram: systemProgram,
    tokenProgram: tokenProgram,
    mode: mode,
    bump: bump,
    accountLength: accountLength,
    rentSysvar: rentSysvar,
  );
}

/// Parses a CreateWithArgs instruction from [instruction].
CreateAssociatedTokenWithArgsInstructionData
parseCreateAssociatedTokenWithArgsInstruction(Instruction instruction) {
  final data = instruction.data;

  if (data == null) {
    throw ArgumentError.notNull('data');
  }

  return getCreateAssociatedTokenWithArgsInstructionDataDecoder().decode(data);
}

void _assertCreateWithArgs(CreateAssociatedTokenWithArgsInstructionData value) {
  if (value.discriminator != _createWithArgsDiscriminator) {
    throw ArgumentError.value(
      value.discriminator,
      'discriminator',
      'CreateWithArgs discriminator is $_createWithArgsDiscriminator',
    );
  }

  final bump = value.bump;

  if (bump != null && (bump <= 0 || bump > 255)) {
    throw ArgumentError.value(
      bump,
      'bump',
      'ATA bump hint must be 1-255; 0 means the hint is absent',
    );
  }

  final accountLength = value.accountLength;

  if (accountLength != null &&
      (accountLength <= 0 || accountLength > _maxU32)) {
    throw ArgumentError.value(
      accountLength,
      'accountLength',
      'ATA account-length hint must fit in a non-zero u32; '
          '0 means the hint is absent',
    );
  }
}

CreateAssociatedTokenWithArgsInstructionData _dataFromMap(
  Map<String, Object?> map,
) {
  final discriminator = map['discriminator']! as int;
  final modeByte = map['mode']! as int;
  final bumpByte = map['bump']! as int;
  final accountLength = map['accountLength']! as int;

  if (discriminator != _createWithArgsDiscriminator) {
    throw ArgumentError.value(
      discriminator,
      'discriminator',
      'CreateWithArgs discriminator is $_createWithArgsDiscriminator',
    );
  }

  final mode = switch (modeByte) {
    0 => CreateAssociatedTokenMode.always,
    1 => CreateAssociatedTokenMode.idempotent,
    _ => throw ArgumentError.value(
      modeByte,
      'mode',
      'CreateWithArgs mode is 0 (create) or 1 (idempotent)',
    ),
  };

  return CreateAssociatedTokenWithArgsInstructionData(
    discriminator: discriminator,
    mode: mode,
    bump: bumpByte == 0 ? null : bumpByte,
    accountLength: accountLength == 0 ? null : accountLength,
  );
}
