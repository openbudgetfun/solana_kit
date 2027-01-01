import 'package:solana_kit_errors/src/codes.dart';
import 'package:solana_kit_errors/src/error.dart';
import 'package:solana_kit_errors/src/transaction_error.dart';

/// Converts a JSON-RPC error response into a [SolanaError].
///
/// [putativeErrorResponse] should be a map with `code`, `message`, and
/// optional `data` fields (standard JSON-RPC error format).
SolanaError getSolanaErrorFromJsonRpcError(Object? putativeErrorResponse) {
  if (_isRpcErrorResponse(putativeErrorResponse)) {
    final response = putativeErrorResponse! as Map<String, Object?>;
    final rawCode = response['code']!;
    final codeInt = rawCode is BigInt
        ? rawCode.toInt()
        : (rawCode as num).toInt();
    final message = response['message']! as String;
    final data = response['data'];

    final code = SolanaErrorCode.fromValue(codeInt);

    if (code == null) {
      return SolanaError(SolanaErrorCode.malformedJsonRpcError, {
        'error': putativeErrorResponse,
        'message': message,
      });
    }

    if (code ==
        SolanaErrorCode.jsonRpcServerErrorSendTransactionPreflightFailure) {
      if (data is Map<String, Object?>) {
        final err = data['err'];
        final preflightContext = Map<String, Object?>.from(data)..remove('err');
        _addSendTransactionPreflightDefaults(preflightContext);

        if (err != null) {
          final cause = getSolanaErrorFromTransactionError(err);
          preflightContext['cause'] = cause;
        }

        return SolanaError(
          SolanaErrorCode.jsonRpcServerErrorSendTransactionPreflightFailure,
          preflightContext,
        );
      }

      // Some RPC servers send this code without the simulation result. Report
      // every simulation field as unavailable, and keep the server message so
      // it's not lost.
      final preflightContext = <String, Object?>{'__serverMessage': message};
      _addSendTransactionPreflightDefaults(preflightContext);

      return SolanaError(
        SolanaErrorCode.jsonRpcServerErrorSendTransactionPreflightFailure,
        preflightContext,
      );
    }

    Map<String, Object?>? errorContext;

    switch (code) {
      case SolanaErrorCode.jsonRpcInternalError:
      case SolanaErrorCode.jsonRpcInvalidParams:
      case SolanaErrorCode.jsonRpcInvalidRequest:
      case SolanaErrorCode.jsonRpcMethodNotFound:
      case SolanaErrorCode.jsonRpcParseError:
      case SolanaErrorCode.jsonRpcScanError:
      case SolanaErrorCode.jsonRpcServerErrorBlockCleanedUp:
      case SolanaErrorCode.jsonRpcServerErrorBlockNotAvailable:
      case SolanaErrorCode.jsonRpcServerErrorBlockStatusNotAvailableYet:
      case SolanaErrorCode.jsonRpcServerErrorFilterTransactionNotFound:
      case SolanaErrorCode.jsonRpcServerErrorKeyExcludedFromSecondaryIndex:
      case SolanaErrorCode.jsonRpcServerErrorLeaderScheduleIdentityNotFound:
      case SolanaErrorCode.jsonRpcServerErrorLongTermStorageSlotSkipped:
      case SolanaErrorCode.jsonRpcServerErrorSlotSkipped:
      case SolanaErrorCode
          .jsonRpcServerErrorTransactionPrecompileVerificationFailure:
      case SolanaErrorCode.jsonRpcServerErrorUnsupportedTransactionVersion:
        errorContext = {'__serverMessage': message};
      case _:
        if (data is Map<String, Object?>) {
          errorContext = data;
        } else {
          // No structured data. Keep the server message so it's not lost.
          errorContext = {'__serverMessage': message};
        }
    }

    return SolanaError(code, errorContext);
  }

  // Malformed JSON-RPC error.
  final message =
      putativeErrorResponse is Map<String, Object?> &&
          putativeErrorResponse['message'] is String
      ? putativeErrorResponse['message']! as String
      : 'Malformed JSON-RPC error with no message attribute';
  return SolanaError(SolanaErrorCode.malformedJsonRpcError, {
    'error': putativeErrorResponse,
    'message': message,
  });
}

void _addSendTransactionPreflightDefaults(Map<String, Object?> context) {
  for (final key in _sendTransactionPreflightResultKeys) {
    context.putIfAbsent(key, () => null);
  }
}

const _sendTransactionPreflightResultKeys = [
  'accounts',
  'fee',
  'innerInstructions',
  'loadedAccountsDataSize',
  'loadedAddresses',
  'logs',
  'postBalances',
  'postTokenBalances',
  'preBalances',
  'preTokenBalances',
  'replacementBlockhash',
  'returnData',
  'unitsConsumed',
];

bool _isRpcErrorResponse(Object? value) {
  if (value is! Map<String, Object?>) return false;
  final code = value['code'];
  final message = value['message'];

  return (code is num || code is BigInt) && message is String;
}
