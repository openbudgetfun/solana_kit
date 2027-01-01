import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';

/// Configuration for the `getBlocks` RPC method.
class GetBlocksConfig {
  /// Creates a new [GetBlocksConfig].
  const GetBlocksConfig({this.commitment, this.minContextSlot});

  /// Include only blocks at slots that have reached at least this level of
  /// commitment. Note: `processed` is not supported.
  final Commitment? commitment;

  /// Prevents accessing stale data by enforcing that the RPC node has
  /// processed transactions up to this slot.
  ///
  /// Added in @solana/kit v8.7.0.
  final Slot? minContextSlot;

  /// Converts this config to a JSON-RPC params map.
  Map<String, Object?> toJson() {
    final json = <String, Object?>{};

    if (commitment != null) json['commitment'] = commitment!.name;

    if (minContextSlot != null) json['minContextSlot'] = minContextSlot;

    return json;
  }
}

/// Builds the JSON-RPC params list for `getBlocks`.
List<Object?> getBlocksParams(
  Slot startSlotInclusive, [
  Slot? endSlotInclusive,
  GetBlocksConfig? config,
]) {
  return [
    startSlotInclusive,
    ?endSlotInclusive,
    if (config != null) config.toJson(),
  ];
}
