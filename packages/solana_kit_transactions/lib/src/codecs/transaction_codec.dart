import 'dart:typed_data';

import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_codecs_core/solana_kit_codecs_core.dart';
import 'package:solana_kit_codecs_data_structures/solana_kit_codecs_data_structures.dart';
import 'package:solana_kit_codecs_numbers/solana_kit_codecs_numbers.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_keys/solana_kit_keys.dart';
import 'package:solana_kit_transaction_messages/solana_kit_transaction_messages.dart';

import 'package:solana_kit_transactions/src/codecs/signatures_encoder.dart';
import 'package:solana_kit_transactions/src/transaction.dart';

const _legacyVersionFlagMask = 0x80;
const _versionFlagMask = 0x7f;

enum _EnvelopeShape { signaturesFirst, messageFirst }

_EnvelopeShape _getEncodeShapeForMessageBytes(Uint8List messageBytes) {
  if (messageBytes.isEmpty) {
    throw SolanaError(
      SolanaErrorCode.transactionCannotEncodeWithEmptyMessageBytes,
    );
  }

  final firstByte = messageBytes[0];

  if ((firstByte & _legacyVersionFlagMask) == 0) {
    return _EnvelopeShape.signaturesFirst;
  }

  final version = firstByte & _versionFlagMask;

  if (version == 0) {
    return _EnvelopeShape.signaturesFirst;
  }

  if (version == 1) {
    return _EnvelopeShape.messageFirst;
  }

  throw SolanaError(SolanaErrorCode.transactionVersionNumberNotSupported, {
    'unsupportedVersion': version,
  });
}

/// Returns an encoder that you can use to encode a [Transaction] to a byte
/// array in a wire format appropriate for sending to the Solana network for
/// execution.
VariableSizeEncoder<Transaction> getTransactionEncoder() {
  return getPredicateEncoder<Transaction>(
    (transaction) =>
        _getEncodeShapeForMessageBytes(transaction.messageBytes) ==
        _EnvelopeShape.signaturesFirst,
    _getTransactionEncoderWithSignaturesFirst(),
    _getTransactionEncoderWithMessageFirst(),
  ) as VariableSizeEncoder<Transaction>;
}

VariableSizeEncoder<Transaction> _getTransactionEncoderWithSignaturesFirst() {
  final signaturesEncoder = getSignaturesEncoderWithSizePrefix();
  final bytesEncoder = getBytesEncoder();

  return VariableSizeEncoder<Transaction>(
    getSizeFromValue: (transaction) {
      return getEncodedSize(transaction.signatures, signaturesEncoder) +
          getEncodedSize(transaction.messageBytes, bytesEncoder);
    },
    write: (transaction, bytes, offset) => bytesEncoder.write(
      transaction.messageBytes,
      bytes,
      signaturesEncoder.write(transaction.signatures, bytes, offset),
    ),
  );
}

int _getSignatureCountForVersionedOrThrow(Uint8List messageBytes) {
  if (messageBytes.length < 2) {
    throw SolanaError(SolanaErrorCode.transactionMalformedMessageBytes, {
      'messageBytes': messageBytes,
    });
  }

  return messageBytes[1];
}

VariableSizeEncoder<Transaction> _getTransactionEncoderWithMessageFirst() {
  final bytesEncoder = getBytesEncoder();

  return VariableSizeEncoder<Transaction>(
    getSizeFromValue: (transaction) {
      final signatureCount = _getSignatureCountForVersionedOrThrow(
        transaction.messageBytes,
      );
      return transaction.messageBytes.length + signatureCount * 64;
    },
    write: (transaction, bytes, offset) {
      final nextOffset = bytesEncoder.write(
        transaction.messageBytes,
        bytes,
        offset,
      );
      final signatureCount = _getSignatureCountForVersionedOrThrow(
        transaction.messageBytes,
      );
      final signaturesEncoder = getSignaturesEncoderWithLength(signatureCount);
      return signaturesEncoder.write(transaction.signatures, bytes, nextOffset);
    },
  );
}

/// Returns a decoder that you can use to convert a byte array in the Solana
/// transaction wire format to a [Transaction] object.
///
/// Supports signatures-first legacy/v0 envelopes and message-first v1
/// envelopes, preserving the exact message bytes that the signers approved.
VariableSizeDecoder<Transaction> getTransactionDecoder() {
  final shortU16Dec = getShortU16Decoder();
  final sigBytesDecoder = fixDecoderSize(getBytesDecoder(), 64);

  return VariableSizeDecoder<Transaction>(
    read: (bytes, offset) {
      if (offset >= bytes.length) {
        throw SolanaError(
          SolanaErrorCode.transactionCannotDecodeEmptyTransactionBytes,
        );
      }

      Uint8List? messageBytes;
      _SignerData? decoded;
      final int sigCount;
      var pos = offset;

      if (offset < bytes.length && bytes[offset] == 0x81) {
        final (message, messageEnd) = getCompiledTransactionMessageDecoder()
            .read(bytes, offset);
        sigCount = message.header.numSignerAccounts;
        messageBytes = Uint8List.sublistView(bytes, offset, messageEnd);
        decoded = _getSignerData(
          sigCount,
          message.staticAccounts,
          messageBytes,
        );
        pos = messageEnd;
      } else {
        final (count, countEnd) = shortU16Dec.read(bytes, offset);
        sigCount = count;
        pos = countEnd;
        if (pos + sigCount * 64 > bytes.length) {
          throw SolanaError(
            SolanaErrorCode.transactionSignatureCountTooHighForTransactionBytes,
            {
              'numExpectedSignatures': sigCount,
              'transactionBytesLength': bytes.length - offset,
            },
          );
        }
      }

      final signatures = <Uint8List>[];
      for (var i = 0; i < sigCount; i++) {
        final (sigBytes, newPos) = sigBytesDecoder.read(bytes, pos);
        signatures.add(sigBytes);
        pos = newPos;
      }

      final endOffset = messageBytes == null ? bytes.length : pos;
      messageBytes ??= Uint8List.sublistView(bytes, pos);

      // Decode signer addresses from message bytes.
      decoded ??= _decodeSignerAddresses(messageBytes);
      final numRequiredSignatures = decoded.numRequiredSignatures;
      final signerAddresses = decoded.signerAddresses;

      // Signer addresses and signatures must be the same length.
      if (signerAddresses.length != signatures.length) {
        throw SolanaError(
          SolanaErrorCode.transactionMessageSignaturesMismatch,
          {
            'numRequiredSignatures': numRequiredSignatures,
            'signaturesLength': signatures.length,
            'signerAddresses': signerAddresses.map((a) => a.value).toList(),
          },
        );
      }

      // Combine signer addresses + signatures into the signatures map.
      final signaturesMap = <Address, SignatureBytes?>{};
      for (var i = 0; i < signerAddresses.length; i++) {
        final signerAddress = signerAddresses[i];

        // A duplicate signer would overwrite the signature of its earlier
        // occurrence in the map. Added in @solana/kit v8.7.0.
        if (signaturesMap.containsKey(signerAddress)) {
          throw SolanaError(SolanaErrorCode.transactionMalformedMessageBytes, {
            'messageBytes': messageBytes,
          });
        }

        final sigForAddress = signatures[i];
        if (sigForAddress.every((b) => b == 0)) {
          signaturesMap[signerAddress] = null;
        } else {
          signaturesMap[signerAddress] = SignatureBytes(sigForAddress);
        }
      }

      return (
        Transaction(
          messageBytes: Uint8List.fromList(messageBytes),
          signatures: signaturesMap,
        ),
        endOffset,
      );
    },
  );
}

/// Returns a codec that you can use to encode from or decode to a
/// [Transaction].
VariableSizeCodec<Transaction, Transaction> getTransactionCodec() {
  final encoder = getTransactionEncoder();
  final decoder = getTransactionDecoder();
  return VariableSizeCodec<Transaction, Transaction>(
    getSizeFromValue: encoder.getSizeFromValue,
    write: encoder.write,
    read: decoder.read,
  );
}

/// Helper record for decoded signer data.
class _SignerData {
  const _SignerData({
    required this.numRequiredSignatures,
    required this.signerAddresses,
  });
  final int numRequiredSignatures;
  final List<Address> signerAddresses;
}

/// Decodes signer addresses from compiled transaction message bytes.
_SignerData _decodeSignerAddresses(Uint8List messageBytes) {
  final versionDec = getTransactionVersionDecoder();
  final u8Dec = getU8Decoder();
  final shortU16Dec = getShortU16Decoder();
  final addrDec = getAddressDecoder();

  var pos = 0;

  // Read transaction version.
  final (_, versionEnd) = versionDec.read(messageBytes, pos);
  pos = versionEnd;

  // Read first byte of header: numSignerAccounts.
  final (numRequiredSignatures, numSigEnd) = u8Dec.read(messageBytes, pos);
  pos = numSigEnd;

  // Skip next 2 bytes (numReadOnlySignedAccounts, numReadOnlyUnsignedAccounts).
  pos += 2;

  // Read static addresses array.
  final (accountCount, countEnd) = shortU16Dec.read(messageBytes, pos);
  pos = countEnd;

  final staticAddresses = <Address>[];

  for (var i = 0; i < accountCount; i++) {
    final (addr, addrEnd) = addrDec.read(messageBytes, pos);
    staticAddresses.add(addr);
    pos = addrEnd;
  }

  return _getSignerData(
    numRequiredSignatures,
    staticAddresses,
    messageBytes,
  );
}

_SignerData _getSignerData(
  int numRequiredSignatures,
  List<Address> staticAddresses,
  Uint8List messageBytes,
) {
  // The header cannot require more signatures than there are static
  // addresses. Without this check, `sublist` would silently return fewer
  // signer addresses than `numRequiredSignatures`. Added in @solana/kit
  // v8.7.0.
  if (numRequiredSignatures > staticAddresses.length) {
    throw SolanaError(SolanaErrorCode.transactionMalformedMessageBytes, {
      'messageBytes': messageBytes,
    });
  }

  final signerAddresses = staticAddresses.sublist(0, numRequiredSignatures);

  return _SignerData(
    numRequiredSignatures: numRequiredSignatures,
    signerAddresses: signerAddresses,
  );
}
