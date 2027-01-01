import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';

/// Configuration for the `getLeaderSchedule` RPC method.
class GetLeaderScheduleConfig {
  /// Creates a new [GetLeaderScheduleConfig].
  const GetLeaderScheduleConfig({
    this.commitment,
    this.identity,
    this.keyByVoteAccount,
  });

  /// Fetch the leader schedule as of the highest slot that has reached this
  /// level of commitment.
  final Commitment? commitment;

  /// Only return results for this validator identity.
  final Address? identity;

  /// Use vote account addresses as the dictionary keys instead of validator
  /// identities. The `identity` filter still takes a validator identity when
  /// this is `true`.
  ///
  /// Added in @solana/kit v8.7.0.
  final bool? keyByVoteAccount;

  /// Converts this config to a JSON-RPC params map.
  Map<String, Object?> toJson() {
    final json = <String, Object?>{};

    if (commitment != null) json['commitment'] = commitment!.name;

    if (identity != null) json['identity'] = identity!.value;

    if (keyByVoteAccount != null) json['keyByVoteAccount'] = keyByVoteAccount;

    return json;
  }
}

/// Builds the JSON-RPC params list for `getLeaderSchedule`.
List<Object?> getLeaderScheduleParams([
  Slot? slot,
  GetLeaderScheduleConfig? config,
]) {
  return [slot, if (config != null) config.toJson()];
}
