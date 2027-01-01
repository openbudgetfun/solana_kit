import 'package:solana_kit_addresses/solana_kit_addresses.dart';

import 'package:solana_kit_rpc_types/src/encoded_bytes.dart';
import 'package:solana_kit_rpc_types/src/lamports.dart';
import 'package:solana_kit_rpc_types/src/token_balance.dart';
import 'package:solana_kit_rpc_types/src/transaction_error.dart';
import 'package:solana_kit_rpc_types/src/typed_numbers.dart';

// ---------------------------------------------------------------------------
// Transaction Version
// ---------------------------------------------------------------------------
/// The version of a transaction.
///
/// Either [TransactionVersionLegacy] or [TransactionVersionV0].
sealed class TransactionVersion {
  const TransactionVersion();
}

/// Legacy transaction version.
class TransactionVersionLegacy extends TransactionVersion {
  /// Creates a legacy transaction version marker.
  const TransactionVersionLegacy();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is TransactionVersionLegacy;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'legacy';
}

/// Version 0 transaction.
class TransactionVersionV0 extends TransactionVersion {
  /// Creates a version 0 transaction version marker.
  const TransactionVersionV0();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is TransactionVersionV0;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => '0';
}

// ---------------------------------------------------------------------------
// Address Table Lookup
// ---------------------------------------------------------------------------
/// An address lookup table reference within a versioned transaction.
class AddressTableLookup {
  /// Creates an address table lookup reference.
  const AddressTableLookup({
    required this.accountKey,
    required this.readonlyIndexes,
    required this.writableIndexes,
  });

  /// Address of the address lookup table account.
  final Address accountKey;

  /// Indexes of accounts in a lookup table to load as read-only.
  final List<int> readonlyIndexes;

  /// Indexes of accounts in a lookup table to load as writable.
  final List<int> writableIndexes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AddressTableLookup &&
          runtimeType == other.runtimeType &&
          accountKey == other.accountKey &&
          _listEquals(readonlyIndexes, other.readonlyIndexes) &&
          _listEquals(writableIndexes, other.writableIndexes);

  @override
  int get hashCode => Object.hash(
    runtimeType,
    accountKey,
    Object.hashAll(readonlyIndexes),
    Object.hashAll(writableIndexes),
  );

  @override
  String toString() =>
      'AddressTableLookup(accountKey: $accountKey, '
      'readonlyIndexes: $readonlyIndexes, writableIndexes: $writableIndexes)';
}

// ---------------------------------------------------------------------------
// Reward
// ---------------------------------------------------------------------------
/// Serde names for `solana_reward_info::RewardType`.
///
/// Agave writes the variant name (`Fee`, `BlockRevenueSharing`). The Display
/// text (`fee`, `block-revenue-sharing`) is not the JSON value. The enum is
/// `non_exhaustive` upstream, so `parseReward` keeps unrecognized names.
enum RewardType {
  /// Transaction fee reward.
  fee('Fee'),

  /// Rent reward.
  rent('Rent'),

  /// Inflation paid to a stake account.
  staking('Staking'),

  /// Inflation paid to a vote account.
  voting('Voting'),

  /// Inflation paid to a stake account that was deactivated this epoch.
  deactivatedStake('DeactivatedStake'),

  /// Validator admission ticket burn. Lamports are negative.
  vatDebit('VATDebit'),

  /// Block rewards shared with a stake account (SIMD-0123).
  ///
  /// Reported only while `block_revenue_sharing`
  /// (`Crbnc267wkJvFhYakqwWWX57sx5bkrftJLekzy6yWKLT`) is active.
  blockRevenueSharing('BlockRevenueSharing');

  const RewardType(this.jsonValue);

  /// The string Agave writes in `rewardType`.
  final String jsonValue;
}

/// A reward entry from `getBlock` or transaction metadata.
///
/// When block revenue sharing is active, one stake account can appear twice:
/// once as [RewardType.staking] and once as [RewardType.blockRevenueSharing].
/// `parseRewards` keeps both entries.
sealed class Reward {
  const Reward();

  /// The number of reward lamports credited or debited to the account.
  SignedLamports get rewardLamports;

  /// The account balance in lamports after the reward was applied.
  Lamports get postBalance;

  /// The address of the account that received the reward.
  Address get pubkey;

  /// The type of reward.
  String get rewardType;
}

/// A reward that did not include a commission integer.
///
/// This covers fee, rent, deactivated-stake, and validator-admission-ticket
/// rewards, plus staking or voting rewards whose `commission` was null.
/// Unrecognized future `rewardType` strings are preserved here as well.
class RewardFeeOrRent extends Reward {
  /// Creates a fee or rent reward.
  const RewardFeeOrRent({
    required this.rewardLamports,
    required this.postBalance,
    required this.pubkey,
    required this.rewardType,
  });

  @override
  final SignedLamports rewardLamports;

  @override
  final Lamports postBalance;

  @override
  final Address pubkey;

  @override
  final String rewardType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RewardFeeOrRent &&
          runtimeType == other.runtimeType &&
          rewardLamports == other.rewardLamports &&
          postBalance == other.postBalance &&
          pubkey == other.pubkey &&
          rewardType == other.rewardType;

  @override
  int get hashCode =>
      Object.hash(runtimeType, rewardLamports, postBalance, pubkey, rewardType);

  @override
  String toString() =>
      'RewardFeeOrRent(rewardLamports: $rewardLamports, '
      'postBalance: $postBalance, pubkey: $pubkey, rewardType: $rewardType)';
}

/// A voting or staking reward that included a commission integer.
class RewardVotingOrStaking extends Reward {
  /// Creates a voting or staking reward.
  const RewardVotingOrStaking({
    required this.rewardLamports,
    required this.postBalance,
    required this.pubkey,
    required this.rewardType,
    required this.commission,
    this.commissionBps,
  });

  @override
  final SignedLamports rewardLamports;

  @override
  final Lamports postBalance;

  @override
  final Address pubkey;

  @override
  final String rewardType;

  /// The vote account commission, in percent, when the reward was credited.
  final int commission;

  /// Vote-account commission in basis points (SIMD-0291), when reported.
  ///
  /// Null when the node omitted `commissionBps`. This is distinct from zero.
  final int? commissionBps;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RewardVotingOrStaking &&
          runtimeType == other.runtimeType &&
          rewardLamports == other.rewardLamports &&
          postBalance == other.postBalance &&
          pubkey == other.pubkey &&
          rewardType == other.rewardType &&
          commission == other.commission &&
          commissionBps == other.commissionBps;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    rewardLamports,
    postBalance,
    pubkey,
    rewardType,
    commission,
    commissionBps,
  );

  @override
  String toString() =>
      'RewardVotingOrStaking(rewardLamports: $rewardLamports, '
      'postBalance: $postBalance, pubkey: $pubkey, rewardType: $rewardType, '
      'commission: $commission, commissionBps: $commissionBps)';
}

/// Block-revenue lamports shared with a stake account (SIMD-0123).
///
/// Agave emits this separately from the account's staking reward, so one
/// pubkey can appear twice in a block's reward list. The feature gate is
/// `block_revenue_sharing` (`Crbnc267wkJvFhYakqwWWX57sx5bkrftJLekzy6yWKLT`).
class RewardBlockRevenueSharing extends Reward {
  /// Creates a block-revenue-sharing reward.
  const RewardBlockRevenueSharing({
    required this.rewardLamports,
    required this.postBalance,
    required this.pubkey,
    this.rewardType = 'BlockRevenueSharing',
  });

  @override
  final SignedLamports rewardLamports;

  @override
  final Lamports postBalance;

  @override
  final Address pubkey;

  @override
  final String rewardType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RewardBlockRevenueSharing &&
          runtimeType == other.runtimeType &&
          rewardLamports == other.rewardLamports &&
          postBalance == other.postBalance &&
          pubkey == other.pubkey &&
          rewardType == other.rewardType;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    rewardLamports,
    postBalance,
    pubkey,
    rewardType,
  );

  @override
  String toString() =>
      'RewardBlockRevenueSharing(rewardLamports: $rewardLamports, '
      'postBalance: $postBalance, pubkey: $pubkey, rewardType: $rewardType)';
}

// ---------------------------------------------------------------------------
// Transaction Meta
// ---------------------------------------------------------------------------
/// Base transaction metadata shared by all transaction detail levels.
class TransactionForAccountsMetaBase {
  /// Creates the shared transaction metadata.
  const TransactionForAccountsMetaBase({
    required this.err,
    required this.fee,
    required this.postBalances,
    required this.preBalances,
    this.postTokenBalances,
    this.preTokenBalances,
    this.costUnits,
    this.loadedAccountsDataSize,
  });

  /// Error if transaction failed, `null` if transaction succeeded.
  final TransactionError? err;

  /// The fee this transaction was charged, in lamports.
  final Lamports fee;

  /// Account balances after the transaction was processed.
  final List<Lamports> postBalances;

  /// List of token balances from after the transaction was processed.
  final List<TokenBalance>? postTokenBalances;

  /// Account balances from before the transaction was processed.
  final List<Lamports> preBalances;

  /// List of token balances from before the transaction was processed.
  final List<TokenBalance>? preTokenBalances;

  /// The number of compute units consumed by the transaction, if reported.
  final int? costUnits;

  /// The number of bytes of all accounts loaded by this transaction, when
  /// reported by the validator.
  ///
  /// Added in @solana/kit v8.7.0.
  final int? loadedAccountsDataSize;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionForAccountsMetaBase &&
          runtimeType == other.runtimeType &&
          err == other.err &&
          fee == other.fee &&
          _listEquals(postBalances, other.postBalances) &&
          _nullableListEquals(postTokenBalances, other.postTokenBalances) &&
          _listEquals(preBalances, other.preBalances) &&
          _nullableListEquals(preTokenBalances, other.preTokenBalances) &&
          costUnits == other.costUnits &&
          loadedAccountsDataSize == other.loadedAccountsDataSize;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    err,
    fee,
    Object.hashAll(postBalances),
    postTokenBalances == null ? null : Object.hashAll(postTokenBalances!),
    Object.hashAll(preBalances),
    preTokenBalances == null ? null : Object.hashAll(preTokenBalances!),
    costUnits,
    loadedAccountsDataSize,
  );

  @override
  String toString() =>
      'TransactionForAccountsMetaBase(err: $err, fee: $fee, '
      'postBalances: $postBalances, postTokenBalances: $postTokenBalances, '
      'preBalances: $preBalances, preTokenBalances: $preTokenBalances, '
      'costUnits: $costUnits, loadedAccountsDataSize: $loadedAccountsDataSize)';
}

// ---------------------------------------------------------------------------
// Return Data
// ---------------------------------------------------------------------------
/// Return data from a transaction.
class ReturnData {
  /// Creates the return data from a transaction.
  const ReturnData({required this.data, required this.programId});

  /// The return data as a base64-encoded response.
  final Base64EncodedDataResponse data;

  /// The address of the program that generated the return data.
  final Address programId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReturnData &&
          runtimeType == other.runtimeType &&
          data == other.data &&
          programId == other.programId;

  @override
  int get hashCode => Object.hash(runtimeType, data, programId);

  @override
  String toString() => 'ReturnData(data: $data, programId: $programId)';
}

// ---------------------------------------------------------------------------
// Parsed Account
// ---------------------------------------------------------------------------
/// A parsed account key in a transaction.
class TransactionParsedAccount {
  /// Creates a parsed account entry in a transaction.
  const TransactionParsedAccount({
    required this.pubkey,
    required this.signer,
    required this.writable,
    required this.source,
  });

  /// The address of the account.
  final Address pubkey;

  /// Whether this account is required to sign the transaction.
  final bool signer;

  /// Whether this account must be loaded with a write-lock.
  final bool writable;

  /// Indicates whether the account was statically declared in the transaction
  /// message or loaded from an address lookup table.
  final String source;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionParsedAccount &&
          runtimeType == other.runtimeType &&
          pubkey == other.pubkey &&
          signer == other.signer &&
          writable == other.writable &&
          source == other.source;

  @override
  int get hashCode =>
      Object.hash(runtimeType, pubkey, signer, writable, source);

  @override
  String toString() =>
      'TransactionParsedAccount(pubkey: $pubkey, signer: $signer, '
      'writable: $writable, source: $source)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;

  if (a.length != b.length) return false;

  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }

  return true;
}

bool _nullableListEquals<T>(List<T>? a, List<T>? b) {
  if (identical(a, b)) return true;

  if (a == null || b == null) return false;
  return _listEquals(a, b);
}
