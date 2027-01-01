import 'package:solana_kit_keys/solana_kit_keys.dart';
import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';

/// Configuration for the `getSignatureStatuses` RPC method.
class GetSignatureStatusesConfig {
  /// Creates a new [GetSignatureStatusesConfig].
  const GetSignatureStatusesConfig({
    this.commitment,
    this.minContextSlot,
    this.searchTransactionHistory,
  });

  /// Look up statuses as of the highest slot that has reached this level of
  /// commitment.
  ///
  /// Unlike most methods, the server default is `"processed"`. Added in
  /// @solana/kit v8.7.0.
  final Commitment? commitment;

  /// Prevents accessing stale data by enforcing that the RPC node has
  /// processed transactions up to this slot.
  ///
  /// Added in @solana/kit v8.7.0.
  final Slot? minContextSlot;

  /// When `true`, search into local block storage then archival storage.
  final bool? searchTransactionHistory;

  /// Converts this config to a JSON-RPC params map.
  Map<String, Object?> toJson() {
    final json = <String, Object?>{};

    if (commitment != null) json['commitment'] = commitment!.name;

    if (minContextSlot != null) json['minContextSlot'] = minContextSlot;

    if (searchTransactionHistory != null) {
      json['searchTransactionHistory'] = searchTransactionHistory;
    }

    return json;
  }
}

/// Builds the JSON-RPC params list for `getSignatureStatuses`.
List<Object?> getSignatureStatusesParams(
  List<Signature> signatures, [
  GetSignatureStatusesConfig? config,
]) {
  return [
    [for (final sig in signatures) sig.value],
    if (config != null) config.toJson(),
  ];
}
