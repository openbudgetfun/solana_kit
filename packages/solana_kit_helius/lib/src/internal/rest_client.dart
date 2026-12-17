import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/internal/http_request.dart';
import 'package:solana_kit_helius/src/internal/redact_url.dart';

/// Internal REST caller for Helius REST API endpoints.
///
/// Supports GET, POST, PUT, and DELETE methods. Returns decoded JSON on
/// success, or throws a [SolanaError] with [SolanaErrorCode.heliusRestError]
/// on failure.
class RestClient {
  /// Creates a RestClient for the given base URL and HTTP client.
  RestClient({
    required this.baseUrl,
    required this._client,
    this.requireApiKey = false,
  });

  /// Base URL for the REST API endpoint.
  final String baseUrl;
  final http.Client _client;

  /// When true, rejects all REST calls with
  /// [SolanaErrorCode.heliusApiKeyRequired] before any network request.
  final bool requireApiKey;

  static const _jsonHeaders = {
    'accept': 'application/json',
    'content-type': 'application/json; charset=utf-8',
  };

  void _assertApiKey() {
    if (requireApiKey) {
      throw SolanaError(SolanaErrorCode.heliusApiKeyRequired);
    }
  }

  /// Sends a GET request to [path] with optional [queryParameters].
  Future<Object?> get(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    _assertApiKey();
    final uri = _buildUri(path, queryParameters);
    final response = await sendHeliusRequest(
      uri,
      () => _client.get(uri, headers: {'accept': 'application/json'}),
    );
    return _handleResponse(response);
  }

  /// Sends a POST request to [path] with an optional JSON [body].
  Future<Object?> post(String path, {Object? body}) async {
    _assertApiKey();
    final uri = _buildUri(path);
    return postUri(uri, body: body);
  }

  /// Sends a POST request directly to [uri] with an optional JSON [body].
  Future<Object?> postUri(Uri uri, {Object? body}) async {
    _assertApiKey();
    final response = await sendHeliusRequest(
      uri,
      () => _client.post(
        uri,
        headers: _jsonHeaders,
        body: body != null ? jsonEncode(body) : null,
      ),
    );

    return _handleResponse(response);
  }

  /// Sends a PUT request to [path] with an optional JSON [body].
  Future<Object?> put(String path, {Object? body}) async {
    _assertApiKey();
    final uri = _buildUri(path);
    final response = await sendHeliusRequest(
      uri,
      () => _client.put(
        uri,
        headers: _jsonHeaders,
        body: body != null ? jsonEncode(body) : null,
      ),
    );

    return _handleResponse(response);
  }

  /// Sends a PATCH request to [path] with an optional JSON [body].
  Future<Object?> patch(String path, {Object? body}) async {
    _assertApiKey();
    final uri = _buildUri(path);
    final response = await sendHeliusRequest(
      uri,
      () => _client.patch(
        uri,
        headers: _jsonHeaders,
        body: body != null ? jsonEncode(body) : null,
      ),
    );

    return _handleResponse(response);
  }

  /// Sends a DELETE request to [path].
  Future<Object?> delete(String path) async {
    _assertApiKey();
    final uri = _buildUri(path);
    final response = await sendHeliusRequest(
      uri,
      () => _client.delete(uri, headers: {'accept': 'application/json'}),
    );

    return _handleResponse(response);
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final baseUri = Uri.parse(baseUrl);
    final pathUri = Uri.parse(path);

    final mergedPathSegments = <String>[
      ...baseUri.pathSegments.where((segment) => segment.isNotEmpty),
      ...pathUri.pathSegments.where((segment) => segment.isNotEmpty),
    ];
    final mergedQueryParameters = <String, String>{
      ...baseUri.queryParameters,
      ...pathUri.queryParameters,
      ...?queryParameters,
    };

    return baseUri.replace(
      pathSegments: mergedPathSegments,
      queryParameters: mergedQueryParameters.isEmpty
          ? null
          : mergedQueryParameters,
    );
  }

  Object? _handleResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw createSolanaError(
        SolanaErrorCode.heliusRestError,
        context: {
          SolanaErrorContextKeys.operation: 'heliusRest',
          SolanaErrorContextKeys.statusCode: response.statusCode,
          'message': response.body.isNotEmpty
              ? redactUrlCredentials(response.body)
              : (response.reasonPhrase ?? 'Unknown error'),
        },
      );
    }

    if (response.body.isEmpty) return null;
    return decodeJsonRedacted(response.body);
  }
}
