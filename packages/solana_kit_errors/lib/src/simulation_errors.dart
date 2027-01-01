import 'package:solana_kit_errors/src/codes.dart';
import 'package:solana_kit_errors/src/error.dart';

const Set<SolanaErrorCode> _simulationErrorCodes = {
  SolanaErrorCode.jsonRpcServerErrorSendTransactionPreflightFailure,
  SolanaErrorCode.transactionFailedWhenSimulatingToEstimateComputeLimit,
  SolanaErrorCode.transactionFailedWhenSimulatingToEstimateResourceLimits,
};

/// Returns `true` if [error] is a [SolanaError] thrown because a transaction
/// simulation failed.
///
/// The following error codes are considered simulation errors:
/// - [SolanaErrorCode.jsonRpcServerErrorSendTransactionPreflightFailure]
/// - [SolanaErrorCode.transactionFailedWhenSimulatingToEstimateComputeLimit]
/// - [SolanaErrorCode.transactionFailedWhenSimulatingToEstimateResourceLimits]
///
/// When this returns `true`, the error's [SolanaError.context] holds the
/// simulation result (for example `logs` and `unitsConsumed`). The underlying
/// transaction error, if any, is available as `context['cause']`.
///
/// Added in @solana/kit v8.7.0.
bool isSimulationError(Object? error) {
  return error is SolanaError && _simulationErrorCodes.contains(error.code);
}

/// Extracts the underlying cause from a simulation-related error.
///
/// When a transaction simulation fails, the error is often wrapped in a
/// simulation-specific [SolanaError]. This function unwraps such errors
/// by returning the `cause` property from the error's context, giving you
/// access to the actual error that triggered the simulation failure.
///
/// If the provided error is not a simulation-related error, it is returned
/// unchanged.
///
/// See [isSimulationError] for the list of error codes considered simulation
/// errors.
Object? unwrapSimulationError(Object? error) {
  if (error is SolanaError &&
      isSimulationError(error) &&
      error.context.containsKey('cause')) {
    return error.context['cause'];
  }

  return error;
}
