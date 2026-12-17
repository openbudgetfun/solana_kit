import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_codecs_strings/solana_kit_codecs_strings.dart';
import 'package:solana_kit_helius/src/auth/build_token_transfer.dart';
import 'package:solana_kit_helius/src/auth/constants.dart';
import 'package:solana_kit_helius/src/internal/json_rpc_client.dart';
import 'package:solana_kit_helius/src/transactions/sender.dart';
import 'package:solana_kit_helius/src/types/auth_types.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:solana_kit_keys/solana_kit_keys.dart';

/// Sends 1 USDC (6 decimals) to the Helius treasury, returning the
/// transaction signature.
Future<String> payUSDC(
  Uint8List secretKey, {
  JsonRpcClient? rpcClient,
  http.Client? client,
  String? apiKey,
  String? senderUrl,
  SenderAccess? senderAccess,
}) {
  return buildAndSendTokenTransfer(
    TokenTransferParams(
      secretKey: secretKey,
      recipientAddress: treasury,
      mintAddress: usdcMint,
      amount: paymentAmount,
      apiKey: apiKey,
      senderUrl: senderUrl,
    ),
    rpcClient: rpcClient,
    client: client,
    senderAccess: senderAccess,
  );
}

/// Sends [amount] USDC to [treasuryAddress] with an optional [memo],
/// returning the transaction signature.
Future<String> payWithMemo(
  Uint8List secretKey,
  String treasuryAddress,
  BigInt amount,
  String memo, {
  JsonRpcClient? rpcClient,
  http.Client? client,
  String? apiKey,
  String? senderUrl,
  SenderAccess? senderAccess,
}) {
  _assertValidTransferAmount(amount);
  // Validate Sender access before loading the secret key or signing.
  final resolvedAccess =
      senderAccess ??
      resolveSenderAccess(
        apiKey: apiKey,
        isDevnet: isDevnetRpcUrl(rpcClient?.url),
        senderUrl: senderUrl,
      );
  requireSenderTarget(resolvedAccess);

  final keyPair = createKeyPairFromBytes(secretKey);
  late final Address signerAddress;
  try {
    signerAddress = Address(getBase58Decoder().decode(keyPair.publicKey));
  } finally {
    keyPair.dispose();
  }
  final memoInstruction = Instruction(
    programAddress: const Address(memoProgramId),
    accounts: [
      AccountMeta(address: signerAddress, role: AccountRole.readonlySigner),
    ],
    data: utf8.encode(memo),
  );
  return buildAndSendTokenTransfer(
    TokenTransferParams(
      secretKey: secretKey,
      recipientAddress: treasuryAddress,
      mintAddress: usdcMint,
      amount: amount,
      additionalInstructions: [memoInstruction],
      apiKey: apiKey,
      senderUrl: senderUrl,
    ),
    rpcClient: rpcClient,
    client: client,
    senderAccess: resolvedAccess,
  );
}

final _centsToUsdcRaw = BigInt.from(10000);

/// Pays a hosted-checkout [paymentLink], returning the transaction signature.
Future<String> payPaymentLink(
  Uint8List secretKey,
  PaymentLink paymentLink, {
  JsonRpcClient? rpcClient,
  http.Client? client,
  String? apiKey,
  String? senderUrl,
  SenderAccess? senderAccess,
}) {
  if (paymentLink.kind != 'payment_required') {
    throw ArgumentError.value(
      paymentLink.kind,
      'paymentLink.kind',
      'must be payment_required',
    );
  }
  if (paymentLink.memo != paymentLink.paymentIntentId) {
    throw ArgumentError(
      'paymentLink.memo must match paymentLink.paymentIntentId',
    );
  }
  if (paymentLink.amountCents <= 0) {
    throw ArgumentError.value(
      paymentLink.amountCents,
      'paymentLink.amountCents',
      'must be positive',
    );
  }

  final rawAmount = BigInt.from(paymentLink.amountCents) * _centsToUsdcRaw;
  return payWithMemo(
    secretKey,
    paymentLink.destinationWallet,
    rawAmount,
    paymentLink.paymentIntentId,
    rpcClient: rpcClient,
    client: client,
    apiKey: apiKey,
    senderUrl: senderUrl,
    senderAccess: senderAccess,
  );
}

void _assertValidTransferAmount(BigInt amount) {
  if (amount <= BigInt.zero || amount.bitLength > 64) {
    throw ArgumentError.value(
      amount,
      'amount',
      'must be a positive unsigned 64-bit integer',
    );
  }
}
