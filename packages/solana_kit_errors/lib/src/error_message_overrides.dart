import 'package:solana_kit_errors/src/codes.dart';

/// Test-only override for the error-message table.
///
/// Production callers leave this unset. Tests assign a map to cover the
/// unknown-code fallback that no defined [SolanaErrorCode] currently reaches.
Map<SolanaErrorCode, String>? debugSolanaErrorMessages;
