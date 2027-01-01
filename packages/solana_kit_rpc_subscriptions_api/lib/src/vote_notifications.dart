/// Builds the JSON-RPC params list for `voteSubscribe`.
///
/// This subscription is unstable and only available if the validator was
/// started with the `--rpc-pubsub-enable-vote-subscription` flag.
///
/// This subscription takes no parameters. The notification value contains
/// the vote hash, signature, slots, timestamp, and vote pubkey.
///
/// Deprecated in @solana/kit v8.7.0. RPC nodes don't send vote notifications.
/// Agave 4.5 deprecates `voteSubscribe` and Agave 5.0 removes it.
@Deprecated(
  'RPC nodes do not send vote notifications. Agave 4.5 deprecates '
  'voteSubscribe and Agave 5.0 removes it.',
)
List<Object?> voteNotificationsParams() {
  return [];
}
