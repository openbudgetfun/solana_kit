import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:solana_kit_rpc_subscriptions/solana_kit_rpc_subscriptions.dart';
import 'package:solana_kit_rpc_subscriptions_channel_websocket/solana_kit_rpc_subscriptions_channel_websocket.dart';
import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';
import 'package:solana_kit_test_matchers/solana_kit_test_matchers.dart';
import 'package:test/test.dart';

const _key = 'mock-credential';
final _one = Lamports(BigInt.one);

void main() {
  test('keyless Sender clients reject both helpers before I/O', () async {
    var calls = 0;
    final missingKey = throwsSolanaErrorWithCode(
      SolanaErrorCode.heliusApiKeyRequired,
    );
    for (final cluster in HeliusCluster.values) {
      final client = createHelius(
        HeliusConfig(
          cluster: cluster,
          senderUrl: 'https://proxy.example.com/fast',
          subscriptionsFactory: (_) {
            calls++;
            fail('Unexpected subscription initialization');
          },
        ),
        client: MockClient((_) async {
          calls++;
          fail('Unexpected HTTP request');
        }),
      );
      expect(client.getKitRpcSubscriptions, missingKey);
      await expectLater(client.airdrop(testAccountAddressA, _one), missingKey);
    }
    expect(calls, 0);
  });

  group('getKitRpcSubscriptions', () {
    test('initializes once per client on its authenticated WS URL', () {
      final urls = <String>[];
      HeliusClient create(HeliusCluster cluster) => createHelius(
        HeliusConfig(
          apiKey: 'mock&key=value',
          cluster: cluster,
          mevProtect: true,
          subscriptionsFactory: (url) {
            urls.add(url);
            return createSolanaRpcSubscriptions(url);
          },
        ),
      );

      final devnet = create(HeliusCluster.devnet);
      final mainnet = create(HeliusCluster.mainnet);
      expect(urls, isEmpty);
      final subscriptions = devnet.getKitRpcSubscriptions();
      expect(devnet.getKitRpcSubscriptions(), same(subscriptions));
      expect(mainnet.getKitRpcSubscriptions(), isNot(same(subscriptions)));
      expect(urls, [devnet.config.wsUrl, mainnet.config.wsUrl]);
      for (final url in urls) {
        expect(Uri.parse(url).scheme, 'wss');
        expect(Uri.parse(url).queryParameters, {'api-key': 'mock&key=value'});
      }
      expect(
        subscriptions.slotNotifications(),
        isA<PendingRpcSubscriptionsRequest<Object?>>(),
      );
    });

    test('protects credentials in handshake and stream errors', () async {
      final transport = CapturingSubscriptionsTransport();
      var attempts = 0;
      final client = createHelius(
        HeliusConfig(
          apiKey: _key,
          subscriptionsFactory: (url) =>
              createSolanaRpcSubscriptionsFromTransport((config) async {
                if (++attempts == 1) throw StateError(url);
                return transport.transport(config);
              }),
        ),
      );
      final source = CancellationTokenSource();
      addTearDown(source.cancel);
      final options = RpcSubscribeOptions(abortSignal: source.token);
      final pending = client.getKitRpcSubscriptions().slotNotifications();
      await expectLater(pending.subscribe(options), _privateFailure);
      final stream = await pending.subscribe(options);
      final failure = expectLater(stream.first, _privateFailure);
      transport.publishError(StateError(client.config.wsUrl));
      await failure;
    });

    test('a failed factory keeps the URL private and can retry', () {
      var attempts = 0;
      final client = createHelius(
        HeliusConfig(
          apiKey: _key,
          subscriptionsFactory: (url) {
            if (++attempts == 1) throw StateError(url);
            return createSolanaRpcSubscriptions(url);
          },
        ),
      );
      expect(client.getKitRpcSubscriptions, _privateFailure);
      expect(
        client.getKitRpcSubscriptions(),
        same(client.getKitRpcSubscriptions()),
      );
      expect(attempts, 2);
    });
  });

  group('airdrop', () {
    test(
      'rejects mainnet, invalid inputs and prior cancellation before I/O',
      () async {
        final mainnet = _Faucet(cluster: HeliusCluster.mainnet);
        await expectLater(
          mainnet.client.airdrop(testAccountAddressA, _one),
          throwsStateError,
        );
        expect(mainnet.urls, isEmpty);
        expect(mainnet.requests, isEmpty);

        final faucet = _Faucet();
        final client = faucet.client;
        await expectLater(
          client.airdrop(const Address('not-an-address'), _one),
          throwsSolanaErrorWithCode(
            SolanaErrorCode.addressesStringLengthOutOfRange,
          ),
        );
        await expectLater(
          client.airdrop(testAccountAddressA, Lamports(BigInt.zero)),
          throwsArgumentError,
        );
        for (final amount in [-BigInt.one, BigInt.one << 64]) {
          await expectLater(
            client.airdrop(testAccountAddressA, Lamports(amount)),
            throwsSolanaErrorWithCode(SolanaErrorCode.lamportsOutOfRange),
          );
        }
        await expectLater(
          client.airdrop(testAccountAddressA, Lamports(BigInt.one << 53)),
          throwsSolanaErrorWithCode(SolanaErrorCode.rpcIntegerOverflow),
        );
        final source = CancellationTokenSource()..cancel();
        await expectLater(
          client.airdrop(testAccountAddressA, _one, abortSignal: source.token),
          throwsA(isA<AbortError>()),
        );
        expect(faucet.requests, isEmpty);
        expect(faucet.urls, isEmpty);
      },
    );

    test(
      'shares subscriptions and confirms an already landed airdrop',
      () async {
        final faucet = _Faucet(
          status: {'confirmationStatus': 'finalized', 'err': null},
        );
        final subscriptions = faucet.client.getKitRpcSubscriptions();
        final maxSafe = (BigInt.one << 53) - BigInt.one;
        final signature = await faucet.client.airdrop(
          testAccountAddressA,
          Lamports(maxSafe),
        );
        expect(signature, testSignatureValue);
        expect(faucet.requests, [
          [
            'requestAirdrop',
            [
              testAccountAddressA.value,
              maxSafe.toInt(),
              {'commitment': 'confirmed'},
            ],
          ],
          [
            'getSignatureStatuses',
            [
              [testSignatureValue.value],
            ],
          ],
        ]);
        expect(faucet.urls, [faucet.client.config.wsUrl]);
        expect(faucet.client.getKitRpcSubscriptions(), same(subscriptions));
        expect(
          faucet.transport.lastConfig.request.methodName,
          'signatureNotifications',
        );
        expect(faucet.transport.lastConfig.request.params, [
          testSignatureValue.value,
          {'commitment': 'confirmed'},
        ]);
        await faucet.transport.lastConfig.signal.future;
      },
    );

    test('checks for an airdrop that landed during the handshake', () async {
      final handshake = Completer<void>();
      final faucet = _Faucet(handshake: handshake.future);
      final result = faucet.client.airdrop(testAccountAddressA, _one);
      await faucet.ready;
      expect(faucet.requests, hasLength(1));

      // The server won't replay a notification for an earlier confirmation.
      faucet.status = {'confirmationStatus': 'confirmed', 'err': null};
      handshake.complete();
      expect(await result, testSignatureValue);
      expect(faucet.requests.map((request) => request.first), [
        'requestAirdrop',
        'getSignatureStatuses',
      ]);
      await faucet.transport.lastConfig.signal.future;
    });

    test('listens for notifications when the status lookup starts', () async {
      late final _Faucet faucet;
      faucet = _Faucet(
        onStatusLookup: () => faucet.transport.publishNotification({
          'value': {'err': null},
        }),
      );
      final result = await faucet.client.airdrop(testAccountAddressA, _one);
      expect(result, testSignatureValue);
      await faucet.transport.lastConfig.signal.future;
    });

    test('cancelling a pending handshake skips the status lookup', () async {
      final handshake = Completer<void>();
      final faucet = _Faucet(handshake: handshake.future);
      final source = CancellationTokenSource();
      final result = faucet.client.airdrop(
        testAccountAddressA,
        _one,
        abortSignal: source.token,
      );
      await faucet.ready;
      source.cancel();
      await expectLater(result, throwsA(isA<AbortError>()));
      await faucet.transport.lastConfig.signal.future;
      handshake.complete();
      await pumpEventQueue();
      expect(faucet.requests, hasLength(1));
    });

    test('a failed handshake skips the status lookup', () async {
      final handshake = Completer<void>();
      final faucet = _Faucet(handshake: handshake.future);
      final result = faucet.client.airdrop(testAccountAddressA, _one);
      await faucet.ready;
      final failure = StateError('Subscription rejected');
      final rejected = expectLater(result, throwsA(same(failure)));
      handshake.completeError(failure);
      await rejected;
      await faucet.transport.lastConfig.signal.future;
      await pumpEventQueue();
      expect(faucet.requests, hasLength(1));
    });

    test(
      'waits past confirmed and a receipt for a finalized notification',
      () async {
        final faucet = _Faucet(
          status: {'confirmationStatus': 'confirmed', 'err': null},
        );
        var done = false;
        final result = faucet.client
            .airdrop(
              testAccountAddressA,
              _one,
              commitment: Commitment.finalized,
            )
            .whenComplete(() => done = true);
        await faucet.ready;
        expect(faucet.transport.lastConfig.request.params, [
          testSignatureValue.value,
          {'commitment': 'finalized'},
        ]);
        faucet.transport.publishNotification({'value': 'receivedSignature'});
        await pumpEventQueue();
        expect(done, isFalse);
        faucet.transport.publishNotification({
          'value': {'err': null},
        });
        expect(await result, testSignatureValue);
        await faucet.transport.lastConfig.signal.future;
      },
    );

    test(
      'stops waiting even if the HTTP client ignores cancellation',
      () async {
        final response = Completer<http.Response>();
        final started = Completer<void>();
        final client = createHelius(
          HeliusConfig(
            apiKey: _key,
            cluster: HeliusCluster.devnet,
            subscriptionsFactory: (_) =>
                createSolanaRpcSubscriptionsFromTransport(
                  (_) async => fail('Unexpected subscription'),
                ),
          ),
          client: MockClient((_) {
            started.complete();
            return response.future;
          }),
        );
        final source = CancellationTokenSource();
        final result = client.airdrop(
          testAccountAddressA,
          _one,
          abortSignal: source.token,
        );
        await started.future;
        source.cancel();
        await expectLater(result, throwsA(isA<AbortError>()));
        response.complete(http.Response('unavailable', 503));
      },
    );

    test('concurrent requests are independent on a shared client', () async {
      final faucet = _Faucet();
      final source = CancellationTokenSource();
      final first = faucet.client.airdrop(
        testAccountAddressA,
        _one,
        abortSignal: source.token,
      );
      final second = faucet.client.airdrop(testAccountAddressA, _one);
      await pumpEventQueue();
      expect(faucet.urls, hasLength(1));
      expect(faucet.transport.configs, hasLength(2));
      source.cancel();
      await expectLater(first, throwsA(isA<AbortError>()));
      expect(faucet.transport.lastConfig.signal.isCancelled, isFalse);
      faucet.transport.publishNotification({
        'value': {'err': null},
      });
      expect(await second, testSignatureValue);
    });

    test('cancels confirmation and releases the subscription', () async {
      final faucet = _Faucet();
      final source = CancellationTokenSource();
      final result = faucet.client.airdrop(
        testAccountAddressA,
        _one,
        abortSignal: source.token,
      );
      await faucet.ready;
      source.cancel();
      await expectLater(result, throwsA(isA<AbortError>()));
      await faucet.transport.lastConfig.signal.future;
    });

    test(
      'rejects faucet errors and invalid signatures before subscribing',
      () async {
        final denied = _Faucet(
          error: {'code': -32602, 'message': 'faucet empty'},
        );
        await expectLater(
          denied.client.airdrop(testAccountAddressA, _one),
          throwsSolanaErrorWithCode(SolanaErrorCode.jsonRpcInvalidParams),
        );
        expect(denied.transport.configs, isEmpty);
        final invalid = _Faucet(signature: 'invalid');
        await expectLater(
          invalid.client.airdrop(testAccountAddressA, _one),
          throwsSolanaErrorWithCode(
            SolanaErrorCode.keysSignatureStringLengthOutOfRange,
          ),
        );
        expect(invalid.transport.configs, isEmpty);
      },
    );

    test('rejects execution errors from status and notifications', () async {
      final failed = _Faucet(
        status: {'confirmationStatus': 'processed', 'err': 'AccountInUse'},
      );
      final failure = throwsSolanaErrorWithCode(
        SolanaErrorCode.transactionErrorAccountInUse,
      );
      await expectLater(
        failed.client.airdrop(testAccountAddressA, _one),
        failure,
      );
      final faucet = _Faucet();
      final result = faucet.client.airdrop(testAccountAddressA, _one);
      await faucet.ready;
      faucet.transport.publishNotification({
        'value': {'err': 'AccountInUse'},
      });
      await expectLater(result, failure);
      await faucet.transport.lastConfig.signal.future;
    });

    test('malformed payloads cannot confirm a signature', () async {
      final invalid = _Faucet(status: {'confirmationStatus': 'confirmed'});
      await expectLater(
        invalid.client.airdrop(testAccountAddressA, _one),
        throwsFormatException,
      );
      final faucet = _Faucet();
      final result = faucet.client.airdrop(testAccountAddressA, _one);
      await faucet.ready;
      faucet.transport.publishNotification({'value': <String, Object?>{}});
      await expectLater(result, throwsFormatException);
    });

    test('keeps credentials out of RPC and WebSocket errors', () async {
      final failed = _Faucet(
        error: {'code': -32602, 'message': 'failed ?api-key=$_key'},
      );
      await expectLater(
        failed.client.airdrop(testAccountAddressA, _one),
        _privateFailure,
      );
      final faucet = _Faucet();
      final result = faucet.client.airdrop(testAccountAddressA, _one);
      await faucet.ready;
      faucet.transport.publishError(StateError(faucet.client.config.wsUrl));
      await expectLater(result, _privateFailure);
    });
  });
}

final Matcher _privateFailure = throwsA(
  isA<SolanaError>().having(
    (error) => '$error ${error.context}',
    'details',
    isNot(contains(_key)),
  ),
);

class _Faucet {
  _Faucet({
    HeliusCluster cluster = HeliusCluster.devnet,
    this.status,
    Future<void>? handshake,
    void Function()? onStatusLookup,
    String? signature,
    Map<String, Object?>? error,
  }) {
    client = createHelius(
      HeliusConfig(
        apiKey: _key,
        cluster: cluster,
        mevProtect: true,
        subscriptionsFactory: (url) {
          urls.add(url);
          return createSolanaRpcSubscriptionsFromTransport((config) async {
            final streams = await transport.transport(config);
            if (handshake != null) await handshake;
            return streams;
          });
        },
      ),
      client: MockClient((request) async {
        expect(request.url.toString(), client.config.rpcUrl);
        final body = jsonDecode(request.body) as Map<String, Object?>;
        final method = body['method']! as String;
        requests.add([method, body['params']]);
        if (method == 'getSignatureStatuses') onStatusLookup?.call();
        final result = switch (method) {
          'requestAirdrop' => signature ?? testSignatureValue.value,
          'getSignatureStatuses' => {
            'value': [status],
          },
          _ => fail('Unexpected method $method'),
        };
        return http.Response(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': body['id'],
            if (error != null) 'error': error else 'result': result,
          }),
          200,
        );
      }),
    );
  }

  late final HeliusClient client;
  Object? status;
  final requests = <List<Object?>>[];
  final urls = <String>[];
  final transport = CapturingSubscriptionsTransport();

  Future<void> get ready async {
    await pumpEventQueue();
    expect(transport.configs, hasLength(1));
  }
}
