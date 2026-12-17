import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:solana_kit_accounts/solana_kit_accounts.dart';
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_associated_token_account/solana_kit_associated_token_account.dart'
    hide associatedTokenProgramAddress;
import 'package:solana_kit_rpc_spec/solana_kit_rpc_spec.dart';
import 'package:solana_kit_token/src/generated/accounts/multisig.dart';
import 'package:solana_kit_token/src/generated/accounts/token.dart';
import 'package:solana_kit_token/src/generated/types/account_state.dart';

/// The Token-2022 `AccountType` byte, stored right after the base layout, that
/// marks a token account rather than a mint or multisig.
const int _token2022AccountType = 2;

/// Byte offset of `AccountState` within the base 165-byte SPL Token account
/// layout (`mint` 32 + `owner` 32 + `amount` 8 + `delegate` 36 = 108).
const int _tokenAccountStateOffset = 108;

/// Distinguishes why a destination was rejected by
/// [assertValidTokenTransferDestination].
enum InvalidTokenTransferDestinationReason {
  /// The recipient account exists but is not owned by the expected program.
  unexpectedOwner,

  /// The recipient has no account on-chain yet.
  unfundedRecipient,

  /// The recipient is an off-curve (program-derived) address.
  offCurve,

  /// The destination is not the recipient's associated token account.
  ataMismatch,

  /// The destination has no account on-chain.
  missingTokenAccount,

  /// The destination is not an initialized token account.
  notTokenAccount,

  /// The destination token account holds a different mint.
  mintMismatch,

  /// The destination token account is not owned by the recipient.
  tokenOwnerMismatch,

  /// The destination token account is frozen.
  frozen,
}

/// Why a destination was rejected by [assertValidTokenTransferDestination],
/// carrying any reason-specific fields.
@immutable
sealed class InvalidTokenTransferDestinationDetails {
  /// Creates an [InvalidTokenTransferDestinationDetails].
  const InvalidTokenTransferDestinationDetails();

  /// The rejection reason category.
  InvalidTokenTransferDestinationReason get reason;
}

/// The recipient account exists but is owned by [owner] instead of the
/// expected program.
@immutable
final class UnexpectedOwnerDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [UnexpectedOwnerDestinationDetails].
  const UnexpectedOwnerDestinationDetails({required this.owner});

  /// The program that owns the recipient account.
  final Address owner;

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.unexpectedOwner;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnexpectedOwnerDestinationDetails && other.owner == owner;

  @override
  int get hashCode => owner.hashCode;

  @override
  String toString() => 'UnexpectedOwnerDestinationDetails(owner: $owner)';
}

/// The recipient has no account on-chain yet.
@immutable
final class UnfundedRecipientDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [UnfundedRecipientDestinationDetails].
  const UnfundedRecipientDestinationDetails();

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.unfundedRecipient;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is UnfundedRecipientDestinationDetails;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'UnfundedRecipientDestinationDetails()';
}

/// The recipient is an off-curve (program-derived) address.
@immutable
final class OffCurveDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [OffCurveDestinationDetails].
  const OffCurveDestinationDetails();

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.offCurve;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is OffCurveDestinationDetails;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'OffCurveDestinationDetails()';
}

/// The destination is not the recipient's associated token account for the
/// mint.
@immutable
final class AtaMismatchDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [AtaMismatchDestinationDetails].
  const AtaMismatchDestinationDetails();

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.ataMismatch;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is AtaMismatchDestinationDetails;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'AtaMismatchDestinationDetails()';
}

/// The destination has no account on-chain.
@immutable
final class MissingTokenAccountDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [MissingTokenAccountDestinationDetails].
  const MissingTokenAccountDestinationDetails();

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.missingTokenAccount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MissingTokenAccountDestinationDetails;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'MissingTokenAccountDestinationDetails()';
}

/// The destination is not an initialized token account.
@immutable
final class NotTokenAccountDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [NotTokenAccountDestinationDetails].
  const NotTokenAccountDestinationDetails();

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.notTokenAccount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is NotTokenAccountDestinationDetails;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'NotTokenAccountDestinationDetails()';
}

/// The destination token account holds [mint] instead of the expected mint.
@immutable
final class MintMismatchDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [MintMismatchDestinationDetails].
  const MintMismatchDestinationDetails({required this.mint});

  /// The mint the destination token account holds.
  final Address mint;

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.mintMismatch;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MintMismatchDestinationDetails && other.mint == mint;

  @override
  int get hashCode => mint.hashCode;

  @override
  String toString() => 'MintMismatchDestinationDetails(mint: $mint)';
}

/// The destination token account is owned by [tokenOwner] instead of the
/// recipient.
@immutable
final class TokenOwnerMismatchDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [TokenOwnerMismatchDestinationDetails].
  const TokenOwnerMismatchDestinationDetails({required this.tokenOwner});

  /// The current owner of the destination token account.
  final Address tokenOwner;

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.tokenOwnerMismatch;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TokenOwnerMismatchDestinationDetails &&
          other.tokenOwner == tokenOwner;

  @override
  int get hashCode => tokenOwner.hashCode;

  @override
  String toString() =>
      'TokenOwnerMismatchDestinationDetails(tokenOwner: $tokenOwner)';
}

/// The destination token account is frozen.
@immutable
final class FrozenDestinationDetails
    extends InvalidTokenTransferDestinationDetails {
  /// Creates [FrozenDestinationDetails].
  const FrozenDestinationDetails();

  @override
  InvalidTokenTransferDestinationReason get reason =>
      InvalidTokenTransferDestinationReason.frozen;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is FrozenDestinationDetails;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'FrozenDestinationDetails()';
}

/// Thrown by [assertValidTokenTransferDestination] when a destination is
/// rejected.
@immutable
class InvalidTokenTransferDestinationError implements Exception {
  /// Creates an [InvalidTokenTransferDestinationError].
  const InvalidTokenTransferDestinationError({
    required this.message,
    required this.destination,
    required this.recipient,
    required this.details,
  });

  /// Human-readable description of why the destination was rejected.
  final String message;

  /// The rejected destination token account address.
  final Address destination;

  /// The recipient wallet address.
  final Address recipient;

  /// Structured details describing the rejection reason.
  final InvalidTokenTransferDestinationDetails details;

  /// Convenience getter for [details]'s [InvalidTokenTransferDestinationReason].
  InvalidTokenTransferDestinationReason get reason => details.reason;

  @override
  String toString() => 'InvalidTokenTransferDestinationError: $message';
}

/// Input for [assertValidTokenTransferDestination].
@immutable
class AssertValidTokenTransferDestinationInput {
  /// Creates an [AssertValidTokenTransferDestinationInput].
  const AssertValidTokenTransferDestinationInput({
    required this.mint,
    required this.destination,
    required this.recipient,
  });

  /// The token mint to transfer.
  final Address mint;

  /// Associated token account address to transfer to, which may not exist yet.
  ///
  /// With `allowNonAssociatedTokenAccount: true`, any existing token account
  /// owned by [recipient] is accepted.
  final Address destination;

  /// Wallet address for the destination.
  final Address recipient;
}

/// Options for [assertValidTokenTransferDestination].
@immutable
class AssertValidTokenTransferDestinationConfig {
  /// Creates an [AssertValidTokenTransferDestinationConfig].
  const AssertValidTokenTransferDestinationConfig({
    this.allowUnfundedRecipient = false,
    this.allowOffCurve = true,
    this.programOwner,
    this.allowNonAssociatedTokenAccount = false,
    this.allowMissingAssociatedTokenAccount = true,
    this.tokenProgram,
    this.associatedTokenProgram,
    this.fetchConfig,
  });

  /// Allow a recipient that has no account on-chain yet.
  ///
  /// Defaults to `false`, since an unfunded recipient is often a mistyped
  /// address.
  final bool allowUnfundedRecipient;

  /// Allow an off-curve (program-derived) recipient, existing or not.
  ///
  /// Defaults to `true`, since program-controlled wallets such as multisigs
  /// are common, legitimate recipients; set to `false` to reject off-curve
  /// recipients.
  final bool allowOffCurve;

  /// The program an existing recipient account must be owned by.
  ///
  /// Defaults to [systemProgramAddress].
  final Address? programOwner;

  /// Allow a destination that is not the recipient's associated token account,
  /// as long as it is an existing token account for `mint` owned by
  /// `recipient`.
  ///
  /// Defaults to `false`.
  final bool allowNonAssociatedTokenAccount;

  /// Allow an associated token account destination that does not exist yet,
  /// creating it as part of the transfer.
  ///
  /// Defaults to `true`.
  final bool allowMissingAssociatedTokenAccount;

  /// The token program that owns `mint` and `destination`.
  ///
  /// Defaults to [tokenProgramAddress]; pass the Token-2022 program address
  /// for Token-2022 mints.
  final Address? tokenProgram;

  /// The program that derives associated token accounts.
  ///
  /// Defaults to [associatedTokenProgramAddress].
  final Address? associatedTokenProgram;

  /// Optional RPC fetch options forwarded to `fetchEncodedAccount`.
  final FetchAccountConfig? fetchConfig;
}

/// Whether [data] has the layout of a token account for [tokenProgram]:
/// exactly the base token account size, or, outside the Token program, longer
/// and marked as an account (Token-2022 extensions) rather than a mint or
/// multisig.
bool _isTokenAccountData(Uint8List data, Address tokenProgram) {
  if (data.length == tokenSize) {
    return true;
  }
  if (tokenProgram == tokenProgramAddress) {
    return false;
  }
  return data.length > tokenSize &&
      data.length != multisigSize &&
      data[tokenSize] == _token2022AccountType;
}

/// Asserts that [AssertValidTokenTransferDestinationInput.recipient] can
/// safely receive a transfer of [AssertValidTokenTransferDestinationInput.mint]
/// at [AssertValidTokenTransferDestinationInput.destination] by fetching both
/// accounts.
///
/// By default, `destination` must be the recipient's associated token account
/// for `mint`, matching the inputs of `getTransferToAtaInstructionPlan`.
/// Otherwise throws an [InvalidTokenTransferDestinationError] with one of
/// these reasons, checked in order so a destination that fails several reports
/// the first:
///
/// - [InvalidTokenTransferDestinationReason.unexpectedOwner]
/// - [InvalidTokenTransferDestinationReason.unfundedRecipient]
/// - [InvalidTokenTransferDestinationReason.offCurve]
/// - [InvalidTokenTransferDestinationReason.ataMismatch]
/// - [InvalidTokenTransferDestinationReason.missingTokenAccount]
/// - [InvalidTokenTransferDestinationReason.notTokenAccount]
/// - [InvalidTokenTransferDestinationReason.mintMismatch]
/// - [InvalidTokenTransferDestinationReason.tokenOwnerMismatch]
/// - [InvalidTokenTransferDestinationReason.frozen]
Future<void> assertValidTokenTransferDestination(
  Rpc rpc,
  AssertValidTokenTransferDestinationInput input, [
  AssertValidTokenTransferDestinationConfig config =
      const AssertValidTokenTransferDestinationConfig(),
]) async {
  final mint = input.mint;
  final destination = input.destination;
  final recipient = input.recipient;
  final programOwner = config.programOwner ?? systemProgramAddress;
  final tokenProgram = config.tokenProgram ?? tokenProgramAddress;
  final associatedTokenProgram =
      config.associatedTokenProgram ?? associatedTokenProgramAddress;

  final (recipientAccount, destinationAccount, (ata, _)) = await (
    fetchEncodedAccount(rpc, recipient, config: config.fetchConfig),
    fetchEncodedAccount(rpc, destination, config: config.fetchConfig),
    findAssociatedTokenPda(
      seeds: AssociatedTokenSeeds(
        owner: recipient,
        tokenProgram: tokenProgram,
        mint: mint,
      ),
      programAddress: associatedTokenProgram,
    ),
  ).wait;

  switch (recipientAccount) {
    case ExistingAccount<Uint8List>(:final account):
      if (account.programAddress != programOwner) {
        throw InvalidTokenTransferDestinationError(
          message:
              'Refusing to transfer tokens to $recipient: it is owned by '
              'program ${account.programAddress}, not the expected program '
              '($programOwner).',
          destination: destination,
          recipient: recipient,
          details: UnexpectedOwnerDestinationDetails(
            owner: account.programAddress,
          ),
        );
      }
    case NonExistingAccount<Uint8List>():
      if (!config.allowUnfundedRecipient) {
        throw InvalidTokenTransferDestinationError(
          message:
              'Refusing to transfer tokens to $recipient: it has no account '
              'on-chain yet, which often means the address is mistyped. If you '
              'intend to send to a new wallet, pass '
              'allowUnfundedRecipient: true.',
          destination: destination,
          recipient: recipient,
          details: const UnfundedRecipientDestinationDetails(),
        );
      }
  }

  if (!config.allowOffCurve && isOffCurveAddress(recipient)) {
    throw InvalidTokenTransferDestinationError(
      message:
          'Refusing to transfer tokens to $recipient: it is an off-curve '
          '(program-derived) address, which no keypair controls. It may be a '
          'program-controlled account such as a multisig or smart wallet; to '
          'allow it, pass allowOffCurve: true.',
      destination: destination,
      recipient: recipient,
      details: const OffCurveDestinationDetails(),
    );
  }

  final isAssociatedTokenAccount = destination == ata;
  if (!isAssociatedTokenAccount && !config.allowNonAssociatedTokenAccount) {
    throw InvalidTokenTransferDestinationError(
      message:
          'Refusing to transfer tokens to $destination: it is not the '
          'associated token account of $recipient for mint $mint (ATA is: '
          '$ata). To send to another token account owned by the recipient, '
          'pass allowNonAssociatedTokenAccount: true.',
      destination: destination,
      recipient: recipient,
      details: const AtaMismatchDestinationDetails(),
    );
  }

  final EncodedAccount existingDestination;
  switch (destinationAccount) {
    case ExistingAccount<Uint8List>(:final account):
      existingDestination = account;
    case NonExistingAccount<Uint8List>():
      if (isAssociatedTokenAccount &&
          config.allowMissingAssociatedTokenAccount) {
        return;
      }
      throw InvalidTokenTransferDestinationError(
        message: isAssociatedTokenAccount
            ? 'Refusing to transfer tokens to $destination: the associated '
                  'token account has no account on-chain yet. To create it as '
                  'part of the transfer, pass '
                  'allowMissingAssociatedTokenAccount: true.'
            : 'Refusing to transfer tokens to $destination: it has no account '
                  'on-chain, and only an associated token account can be '
                  'created as part of the transfer.',
        destination: destination,
        recipient: recipient,
        details: const MissingTokenAccountDestinationDetails(),
      );
  }

  final token =
      existingDestination.programAddress == tokenProgram &&
          _isTokenAccountData(existingDestination.data, tokenProgram) &&
          existingDestination.data[_tokenAccountStateOffset] <
              AccountState.values.length
      ? getTokenDecoder().decode(
          Uint8List.sublistView(existingDestination.data, 0, tokenSize),
        )
      : null;

  if (token == null || token.state == AccountState.uninitialized) {
    throw InvalidTokenTransferDestinationError(
      message:
          'Refusing to transfer tokens to $destination: it is not an '
          'initialized token account.',
      destination: destination,
      recipient: recipient,
      details: const NotTokenAccountDestinationDetails(),
    );
  }
  if (token.mint != mint) {
    throw InvalidTokenTransferDestinationError(
      message:
          'Refusing to transfer tokens to $destination: it holds mint '
          '${token.mint}, not the expected mint ($mint).',
      destination: destination,
      recipient: recipient,
      details: MintMismatchDestinationDetails(mint: token.mint),
    );
  }
  if (token.owner != recipient) {
    throw InvalidTokenTransferDestinationError(
      message:
          'Refusing to transfer tokens to $destination: it is owned by '
          '${token.owner}, not the recipient $recipient.',
      destination: destination,
      recipient: recipient,
      details: TokenOwnerMismatchDestinationDetails(tokenOwner: token.owner),
    );
  }
  if (token.state == AccountState.frozen) {
    throw InvalidTokenTransferDestinationError(
      message:
          'Refusing to transfer tokens to $destination: the token account is '
          'frozen, so the transfer would fail.',
      destination: destination,
      recipient: recipient,
      details: const FrozenDestinationDetails(),
    );
  }
}
