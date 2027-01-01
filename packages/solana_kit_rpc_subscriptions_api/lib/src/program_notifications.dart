import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';

/// Configuration for the `programSubscribe` RPC subscription method.
///
/// Subscribe for notifications when there is a change in the lamports or data
/// of any account owned by the program at the given address.
class ProgramNotificationsConfig {
  /// Creates a new [ProgramNotificationsConfig].
  const ProgramNotificationsConfig({
    this.commitment,
    this.dataSlice,
    this.encoding,
    this.filters,
  });

  /// Get notified when a modification to an account has reached this level
  /// of commitment.
  final Commitment? commitment;

  /// Define which slice of the account's data the notifications should contain.
  ///
  /// Available for every encoding except `'jsonParsed'`. Added in
  /// @solana/kit v8.7.0.
  final DataSlice? dataSlice;

  /// Determines how the account data should be encoded in the notification.
  final AccountEncoding? encoding;

  /// Limits results to those that match all of these filters.
  ///
  /// You can specify up to 4 filters. Use `'tokenAccountState'` to match only
  /// initialized SPL Token and Token-2022 token accounts. Added in
  /// @solana/kit v8.7.0.
  final List<Object>? filters;

  /// Converts this config to a JSON-RPC params map.
  Map<String, Object?> toJson() {
    final json = <String, Object?>{};

    if (commitment != null) json['commitment'] = commitment!.name;

    if (dataSlice != null) {
      json['dataSlice'] = {
        'offset': dataSlice!.offset,
        'length': dataSlice!.length,
      };
    }

    if (encoding != null) json['encoding'] = encoding!.toJson();

    if (filters != null) {
      json['filters'] = [
        for (final filter in filters!) serializeProgramAccountFilter(filter),
      ];
    }

    return json;
  }
}

/// Builds the JSON-RPC params list for `programSubscribe`.
List<Object?> programNotificationsParams(
  Address programId, [
  ProgramNotificationsConfig? config,
]) {
  return [programId.value, if (config != null) config.toJson()];
}
