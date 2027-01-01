import 'dart:typed_data';

import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_instructions/solana_kit_instructions.dart';
import 'package:solana_kit_keys/solana_kit_keys.dart';
import 'package:solana_kit_transaction_messages/solana_kit_transaction_messages.dart';
import 'package:solana_kit_transactions/solana_kit_transactions.dart';
import 'package:test/test.dart';

void main() {
  group('getTransactionEncoder', () {
    test('refuses to encode empty message bytes', () {
      final transaction = Transaction(
        messageBytes: Uint8List(0),
        signatures: const {Address('11111111111111111111111111111111'): null},
      );
      expect(
        () => getTransactionEncoder().encode(transaction),
        throwsA(
          isA<SolanaError>().having(
            (e) => e.code,
            'code',
            SolanaErrorCode.transactionCannotEncodeWithEmptyMessageBytes,
          ),
        ),
      );
    });

    test('encodes a transaction with null signatures to bytes', () {
      final transaction = Transaction(
        messageBytes: Uint8List.fromList([1, 2, 3]),
        signatures: const {Address('11111111111111111111111111111111'): null},
      );
      final encoder = getTransactionEncoder();
      final encoded = encoder.encode(transaction);
      expect(encoded, isA<Uint8List>());
      // 1 (shortU16 count) + 64 (signature) + 3 (message) = 68.
      expect(encoded.length, 68);
    });

    test('encodes a transaction with a real signature', () {
      final sigBytes = SignatureBytes(
        Uint8List.fromList(List<int>.filled(64, 0xab)),
      );
      final transaction = Transaction(
        messageBytes: Uint8List.fromList([1, 2, 3]),
        signatures: {
          const Address('11111111111111111111111111111111'): sigBytes,
        },
      );
      final encoder = getTransactionEncoder();
      final encoded = encoder.encode(transaction);
      expect(encoded.length, 68);
      // Verify signature bytes are in the encoded output.
      for (var i = 1; i < 65; i++) {
        expect(encoded[i], 0xab);
      }
    });

    test('getSizeFromValue returns correct size', () {
      final transaction = Transaction(
        messageBytes: Uint8List.fromList([1, 2, 3, 4, 5]),
        signatures: const {Address('11111111111111111111111111111111'): null},
      );
      final encoder = getTransactionEncoder();
      final size = encoder.getSizeFromValue(transaction);
      // 1 (shortU16 count) + 64 (signature) + 5 (message) = 70.
      expect(size, 70);
    });

    test('encodes v1 transactions as message-first', () {
      final transaction = Transaction(
        messageBytes: Uint8List.fromList([129, 1, 5, 6]),
        signatures: const {Address('11111111111111111111111111111111'): null},
      );

      final encoder = getTransactionEncoder();
      final encoded = encoder.encode(transaction);

      expect(encoded.length, 68);
      expect(encoded.sublist(0, 4), [129, 1, 5, 6]);
      for (var i = 4; i < encoded.length; i++) {
        expect(encoded[i], 0);
      }
    });

    test('throws for unsupported versioned message bytes', () {
      final transaction = Transaction(
        messageBytes: Uint8List.fromList([130, 1, 2, 3]),
        signatures: const {Address('11111111111111111111111111111111'): null},
      );

      final encoder = getTransactionEncoder();
      expect(
        () => encoder.encode(transaction),
        throwsA(
          isA<SolanaError>().having(
            (e) => e.code,
            'code',
            SolanaErrorCode.transactionVersionNumberNotSupported,
          ),
        ),
      );
    });

    test('throws when v1 message bytes are malformed', () {
      final transaction = Transaction(
        messageBytes: Uint8List.fromList([129]),
        signatures: const {Address('11111111111111111111111111111111'): null},
      );

      final encoder = getTransactionEncoder();
      expect(
        () => encoder.encode(transaction),
        throwsA(
          isA<SolanaError>().having(
            (e) => e.code,
            'code',
            SolanaErrorCode.transactionMalformedMessageBytes,
          ),
        ),
      );
    });
  });

  group('getTransactionDecoder', () {
    for (final withSignature in [false, true]) {
      test('round-trips v1 message-first (signed: $withSignature)', () {
        final message = const TransactionMessage(version: TransactionVersion.v1)
            .copyWith(
              feePayer: const Address('11111111111111111111111111111111'),
              lifetimeConstraint: BlockhashLifetimeConstraint(
                blockhash: '11111111111111111111111111111111',
                lastValidBlockHeight: BigInt.one,
              ),
              instructions: [
                Instruction(
                  programAddress: const Address(
                    'ComputeBudget111111111111111111111111111111',
                  ),
                  data: Uint8List.fromList([1, 2, 3]),
                ),
              ],
            );
        final compiled = compileTransaction(message);
        final feePayer = compiled.signatures.keys.single;
        final transaction = Transaction(
          messageBytes: compiled.messageBytes,
          signatures: {
            feePayer: withSignature
                ? SignatureBytes(Uint8List(64)..[0] = 1)
                : null,
          },
        );
        final wireBytes = getTransactionEncoder().encode(transaction);
        final prefixedBytes = Uint8List.fromList([42, ...wireBytes]);

        final (decoded, endOffset) = getTransactionDecoder().read(
          prefixedBytes,
          1,
        );

        expect(endOffset, prefixedBytes.length);
        expect(decoded.messageBytes, transaction.messageBytes);
        expect(decoded.signatures.keys, [feePayer]);
        expect(decoded.signatures[feePayer], transaction.signatures[feePayer]);
        expect(getTransactionEncoder().encode(decoded), wireBytes);
      });
    }

    test('decodes a round-tripped transaction', () {
      // Create and compile a transaction message.
      final message = const TransactionMessage(version: TransactionVersion.v0)
          .copyWith(
            feePayer: const Address(
              '22222222222222222222222222222222222222222222',
            ),
            lifetimeConstraint: BlockhashLifetimeConstraint(
              blockhash: '11111111111111111111111111111111',
              lastValidBlockHeight: BigInt.zero,
            ),
          );

      final compiled = compileTransaction(message);
      final encoder = getTransactionEncoder();
      final encoded = encoder.encode(compiled);

      final decoder = getTransactionDecoder();
      final decoded = decoder.decode(encoded);

      expect(decoded.messageBytes, compiled.messageBytes);
      expect(decoded.signatures.length, compiled.signatures.length);
      // All signatures should be null since the original was unsigned.
      for (final sig in decoded.signatures.values) {
        expect(sig, isNull);
      }
    });

    test('decodes a transaction with a real signature', () {
      final sigBytes = SignatureBytes(
        Uint8List.fromList(List<int>.filled(64, 0xab)),
      );

      final message = const TransactionMessage(version: TransactionVersion.v0)
          .copyWith(
            feePayer: const Address(
              '22222222222222222222222222222222222222222222',
            ),
            lifetimeConstraint: BlockhashLifetimeConstraint(
              blockhash: '11111111111111111111111111111111',
              lastValidBlockHeight: BigInt.zero,
            ),
          );

      final compiled = compileTransaction(message);

      // Replace the null signature with a real one.
      final feePayer = compiled.signatures.keys.first;
      final transaction = Transaction(
        messageBytes: compiled.messageBytes,
        signatures: {feePayer: sigBytes},
      );

      final encoder = getTransactionEncoder();
      final encoded = encoder.encode(transaction);

      final decoder = getTransactionDecoder();
      final decoded = decoder.decode(encoded);

      expect(decoded.signatures[feePayer], isNotNull);
      expect(decoded.signatures[feePayer]!.value, sigBytes.value);
    });
  });

  group('getTransactionDecoder security', () {
    test('throws when the transaction bytes are empty', () {
      expect(
        () => getTransactionDecoder().read(Uint8List(0), 0),
        throwsA(
          isA<SolanaError>().having(
            (e) => e.code,
            'code',
            SolanaErrorCode.transactionCannotDecodeEmptyTransactionBytes,
          ),
        ),
      );
    });

    test(
      'throws when the signature count exceeds the byte length',
      () {
        // A shortU16 signature count of 5 followed by far fewer than
        // 5 * 64 signature bytes.
        final bytes = Uint8List.fromList([5, 1, 2, 3]);
        expect(
          () => getTransactionDecoder().read(bytes, 0),
          throwsA(
            isA<SolanaError>().having(
              (e) => e.code,
              'code',
              SolanaErrorCode
                  .transactionSignatureCountTooHighForTransactionBytes,
            ),
          ),
        );
      },
    );

    test('throws when signer addresses are duplicated', () {
      // Legacy message with two required signatures that both name the same
      // static address. Decoding would otherwise overwrite the first
      // signature in the map.
      final messageBytes = Uint8List.fromList([
        2, // numRequiredSignatures
        0, // numReadOnlySignedAccounts
        0, // numReadOnlyUnsignedAccounts
        2, // accountCount
        ...List<int>.filled(32, 1), // duplicated signer address
        ...List<int>.filled(32, 1),
        ...List<int>.filled(32, 0), // blockhash
        0, // instruction count
      ]);
      final txBytes = Uint8List.fromList([
        2,
        ...List<int>.filled(64, 1),
        ...List<int>.filled(64, 2),
        ...messageBytes,
      ]);

      expect(
        () => getTransactionDecoder().decode(txBytes),
        throwsA(
          isA<SolanaError>().having(
            (error) => error.code,
            'code',
            SolanaErrorCode.transactionMalformedMessageBytes,
          ),
        ),
      );
    });

    test('throws when signer count exceeds static addresses', () {
      // Craft a malformed transaction where the message header claims
      // 5 required signatures but only 2 static addresses exist.
      //
      // Wire format:
      //   [sigCount=0] (shortU16: 0x00 means 0 signatures)
      //   [messageBytes...]:
      //     version prefix: 0x80 (versioned, v0)
      //     numRequiredSignatures: 5
      //     numReadOnlySignedAccounts: 0
      //     numReadOnlyUnsignedAccounts: 0
      //     accountCount: 2 (shortU16)
      //     addr1: 32 zero bytes
      //     addr2: 32 zero bytes
      //     ...remaining message bytes (blockhash etc)
      final messageBytes = Uint8List.fromList([
        0x80, // version flag: v0
        5, // numRequiredSignatures = 5
        0, // numReadOnlySignedAccounts
        0, // numReadOnlyUnsignedAccounts
        2, // accountCount shortU16 = 2
        ...List<int>.filled(32, 0), // address 1
        ...List<int>.filled(32, 0), // address 2
        ...List<int>.filled(32, 0), // blockhash (32 bytes)
        0, // instruction count (shortU16) = 0
        0, // address table lookups count (shortU16) = 0
      ]);

      // Transaction wire format: [sigCount] [messageBytes]
      // sigCount = 0 (shortU16 encoded as single 0x00 byte)
      final txBytes = Uint8List.fromList([0x00, ...messageBytes]);

      final decoder = getTransactionDecoder();
      expect(() => decoder.decode(txBytes), throwsA(isA<SolanaError>()));
    });
  });

  group('getTransactionCodec', () {
    test('round-trips a compiled transaction', () {
      final message = const TransactionMessage(version: TransactionVersion.v0)
          .copyWith(
            feePayer: const Address(
              '22222222222222222222222222222222222222222222',
            ),
            lifetimeConstraint: BlockhashLifetimeConstraint(
              blockhash: '11111111111111111111111111111111',
              lastValidBlockHeight: BigInt.zero,
            ),
            instructions: [
              const Instruction(
                programAddress: Address(
                  '33333333333333333333333333333333333333333333',
                ),
              ),
            ],
          );

      final compiled = compileTransaction(message);
      final codec = getTransactionCodec();
      final encoded = codec.encode(compiled);
      final decoded = codec.decode(encoded);

      expect(decoded.messageBytes, compiled.messageBytes);
      expect(decoded.signatures.length, compiled.signatures.length);
      expect(
        decoded.signatures.keys.toList(),
        compiled.signatures.keys.toList(),
      );
    });
  });
}
