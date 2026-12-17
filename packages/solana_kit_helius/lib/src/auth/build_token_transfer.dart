import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_codecs_strings/solana_kit_codecs_strings.dart';
import 'package:solana_kit_helius/src/internal/json_rpc_client.dart';
import 'package:solana_kit_helius/src/transactions/send_via_sender.dart';
import 'package:solana_kit_helius/src/transactions/sender.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:solana_kit_keys/solana_kit_keys.dart';
import 'package:solana_kit_token/solana_kit_token.dart';
import 'package:solana_kit_transaction_messages/solana_kit_transaction_messages.dart';
import 'package:solana_kit_transactions/solana_kit_transactions.dart';

/// Parameters for building and sending a USDC token transfer.
class TokenTransferParams {
  /// Creates token transfer parameters.
  const TokenTransferParams({
    required this.secretKey,
    required this.recipientAddress,
    required this.mintAddress,
    required this.amount,
    this.apiKey,
    this.senderUrl,
    this.additionalInstructions = const [],
  });

  /// The 64-byte secret key of the sender.
  final Uint8List secretKey;

  /// Helius API key for the Sender submission, or null when a [senderUrl]
  /// proxy adds it (upstream v5.0.0 #421).
  final String? apiKey;

  /// Sender endpoint override (a proxy that adds `api-key`).
  final String? senderUrl;

  /// The recipient wallet address.
  final String recipientAddress;

  /// The USDC mint address.
  final String mintAddress;

  /// The raw transfer amount.
  final BigInt amount;

  /// Additional instructions to append (e.g. a memo).
  final List<Instruction> additionalInstructions;
}

/// Returns true when [url] points at a known Solana or Helius devnet RPC host.
bool isDevnetRpcUrl(String? url) {
  if (url == null) return false;
  final host = Uri.tryParse(url)?.host.toLowerCase();
  return host == 'devnet.helius-rpc.com' || host == 'api.devnet.solana.com';
}

/// Builds and sends a USDC token transfer, returning the transaction
/// signature.
///
/// Mirrors upstream helius-sdk v3.0.0 `buildAndSendTokenTransfer`: validates
/// Sender access via [resolveSenderAccess] and [requireSenderTarget] before
/// touching [TokenTransferParams.secretKey] or making any network call, derives
/// the sender and recipient associated token accounts, builds a transfer
/// instruction (plus any [TokenTransferParams.additionalInstructions]),
/// fetches a recent blockhash, signs with the sender keypair, and submits
/// the transaction via the Helius Sender endpoint.
Future<String> buildAndSendTokenTransfer(
  TokenTransferParams params, {
  JsonRpcClient? rpcClient,
  http.Client? client,
  SenderAccess? senderAccess,
}) async {
  if (params.amount <= BigInt.zero || params.amount.bitLength > 64) {
    throw ArgumentError.value(
      params.amount,
      'params.amount',
      'must be a positive unsigned 64-bit integer',
    );
  }

  // Validate Sender access before loading the secret key, contacting RPC, or
  // signing (upstream v5.0.0 #421).
  final target = requireSenderTarget(
    senderAccess ??
        resolveSenderAccess(
          apiKey: params.apiKey,
          isDevnet: isDevnetRpcUrl(rpcClient?.url),
          senderUrl: params.senderUrl,
        ),
  );

  final effectiveRpc = rpcClient;
  if (effectiveRpc == null) {
    throw StateError('An RPC client is required to fetch a recent blockhash.');
  }
  effectiveRpc.assertApiKey();

  final keyPair = createKeyPairFromBytes(params.secretKey);
  try {
    final signerAddress = Address(getBase58Decoder().decode(keyPair.publicKey));
    final recipient = Address(params.recipientAddress);
    final mint = Address(params.mintAddress);

    final (senderAta, _) = await findAssociatedTokenPda(
      seeds: AssociatedTokenSeeds(
        owner: signerAddress,
        tokenProgram: tokenProgramAddress,
        mint: mint,
      ),
    );
    final (receiverAta, _) = await findAssociatedTokenPda(
      seeds: AssociatedTokenSeeds(
        owner: recipient,
        tokenProgram: tokenProgramAddress,
        mint: mint,
      ),
    );

    final transferInstruction = getTransferInstruction(
      programAddress: tokenProgramAddress,
      source: senderAta,
      destination: receiverAta,
      authority: signerAddress,
      amount: params.amount,
    );

    final blockhashResult = await effectiveRpc.call('getLatestBlockhash');
    final blockhashValue =
        (blockhashResult! as Map<String, Object?>)['value']!
            as Map<String, Object?>;
    final blockhash = blockhashValue['blockhash']! as String;
    final lastValidBlockHeight =
        switch (blockhashValue['lastValidBlockHeight']) {
          final BigInt value => value,
          final int value => BigInt.from(value),
          final Object? value => throw FormatException(
            'Invalid lastValidBlockHeight: $value',
          ),
        };

    var message = createTransactionMessage(version: TransactionVersion.v0);
    message = setTransactionMessageFeePayer(signerAddress, message);
    message = setTransactionMessageLifetimeUsingBlockhash(
      BlockhashLifetimeConstraint(
        blockhash: blockhash,
        lastValidBlockHeight: lastValidBlockHeight,
      ),
      message,
    );
    message = appendTransactionMessageInstructions([
      transferInstruction,
      ...params.additionalInstructions,
    ], message);

    final transaction = compileTransaction(message);
    final signed = await signTransaction([keyPair], transaction);
    final encoded = getTransactionEncoder().encode(signed);
    final base64Tx = base64Encode(encoded);

    // Await inside the try so the keypair outlives the sender service call
    // instead of being disposed as soon as the Future is returned.
    return await sendViaSender(base64Tx, target: target, client: client);
  } finally {
    keyPair.dispose();
  }
}
