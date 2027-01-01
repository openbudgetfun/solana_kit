import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/internal/path_segment.dart';
import 'package:solana_kit_helius/src/internal/redact_url.dart';
import 'package:solana_kit_helius/src/types/admin_types.dart';

/// Client for Helius Admin API methods.
class AdminClient {
  /// Creates an AdminClient for the given base URL, API key, and HTTP client.
  const AdminClient({
    required this._baseUrl,
    required this._apiKey,
    required this._client,
  });

  final String _baseUrl;
  final String _apiKey;
  final http.Client _client;

  /// Returns usage statistics for the given [projectId].
  Future<ProjectUsage> getProjectUsage(String projectId) async {
    if (_apiKey.trim().isEmpty) {
      throw SolanaError(SolanaErrorCode.heliusApiKeyRequired);
    }

    encodeHeliusPathSegment(projectId, 'projectId');
    final uri = Uri.parse(_baseUrl).replace(
      pathSegments: [
        ...Uri.parse(_baseUrl).pathSegments
            .where((segment) => segment.isNotEmpty),
        'admin',
        'projects',
        projectId,
        'usage',
      ],
    );
    final response = await _client.get(
      uri,
      headers: {
        'accept': 'application/json',
        'content-type': 'application/json',
        'x-api-key': _apiKey,
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw createSolanaError(
        SolanaErrorCode.heliusRestError,
        context: {
          SolanaErrorContextKeys.operation: 'heliusAdmin',
          SolanaErrorContextKeys.statusCode: response.statusCode,
          'message': response.body.isNotEmpty
              ? redactUrlCredentials(response.body)
              : (response.reasonPhrase ?? 'Unknown error'),
        },
      );
    }
    return ProjectUsage.fromJson(
      jsonDecode(response.body) as Map<String, Object?>,
    );
  }
}
