/// The set of all known Solana RPC method names.
const _solanaRpcMethods = <String>{
  'getAccountInfo',
  'getAgGenesisCert',
  'getBalance',
  'getBlock',
  'getBlockCommitment',
  'getBlockHeight',
  'getBlockProduction',
  'getBlocks',
  'getBlocksWithLimit',
  'getBlockTime',
  'getClusterNodes',
  'getEpochInfo',
  'getEpochSchedule',
  'getFeeForMessage',
  'getFirstAvailableBlock',
  'getGenesisHash',
  'getHealth',
  'getHighestSnapshotSlot',
  'getIdentity',
  'getInflationGovernor',
  'getInflationRate',
  'getInflationReward',
  'getLargestAccounts',
  'getLatestBlockhash',
  'getLeaderSchedule',
  'getMaxRetransmitSlot',
  'getMaxShredInsertSlot',
  'getMinimumBalanceForRentExemption',
  'getMultipleAccounts',
  'getProgramAccounts',
  'getRecentPerformanceSamples',
  'getRecentPrioritizationFees',
  'getSignaturesForAddress',
  'getSignatureStatuses',
  'getSlot',
  'getSlotLeader',
  'getSlotLeaders',
  'getStakeMinimumDelegation',
  'getSupply',
  'getTokenAccountBalance',
  'getTokenAccountsByDelegate',
  'getTokenAccountsByOwner',
  'getTokenLargestAccounts',
  'getTokenSupply',
  'getTransaction',
  'getTransactionCount',
  'getTransactionsForAddress',
  'getVersion',
  'getVoteAccounts',
  'index',
  'isBlockhashValid',
  'minimumLedgerSlot',
  'requestAirdrop',
  'sendTransaction',
  'simulateTransaction',
};

/// Returns `true` if the given [payload] is a JSON-RPC 2.0 request for a
/// known Solana RPC method.
///
/// This checks that:
/// 1. The payload is a JSON-RPC 2.0 request with a string `method`.
/// 2. The `method` field is one of the known Solana RPC method names.
///
/// Optional `params` may be omitted.
///
/// ```dart
/// final payload = {
///   'jsonrpc': '2.0',
///   'method': 'getBalance',
///   'params': ['1234..5678'],
/// };
/// print(isSolanaRequest(payload)); // true
/// ```
bool isSolanaRequest(Object? payload) {
  if (payload == null || payload is! Map<String, Object?>) {
    return false;
  }

  // Optional `params` may be omitted. Lossless integer parsing still applies
  // to those Solana requests. Added in @solana/kit v8.7.0.
  if (payload['jsonrpc'] != '2.0' || payload['method'] is! String) {
    return false;
  }

  return _solanaRpcMethods.contains(payload['method']);
}
