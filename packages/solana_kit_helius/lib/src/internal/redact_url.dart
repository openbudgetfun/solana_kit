import 'dart:convert';

/// Lowercase query parameter names recognized as carrying credentials or
/// secrets across Helius and custom proxy URLs.
const _sensitiveQueryKeys = <String>{
  'api-key',
  'api_key',
  'apikey',
  'access-key',
  'access_key',
  'accesskey',
  'key',
  'secret',
  'token',
  'password',
};

/// Returns [url] without user credentials and with sensitive queries redacted.
///
/// Redacts all recognized sensitive query parameter names (`api-key`,
/// `api_key`, `apikey`, `access-key`, `access_key`, `accesskey`, `key`,
/// `secret`, `token`, `password`) and user-info credentials. Malformed URLs or
/// malformed percent-encoded query values are redacted directly without
/// throwing a [FormatException] that leaks the raw input.
String redactUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return redactUrlCredentials(url);
  if (!uri.hasQuery && uri.userInfo.isEmpty) return url;
  if (!uri.hasQuery) return uri.replace(userInfo: '').toString();

  try {
    final query = <String, Object?>{};
    for (final entry in uri.queryParametersAll.entries) {
      query[entry.key] = _sensitiveQueryKeys.contains(entry.key.toLowerCase())
          ? List<String>.filled(entry.value.length, '[REDACTED]')
          : entry.value;
    }

    return uri
        .replace(userInfo: '', queryParameters: query.isEmpty ? null : query)
        .toString();
  } on FormatException {
    // Malformed percent-encoding in the query causes `uri.queryParametersAll`
    // to throw with the raw query as `source`. Redact raw segments instead.
    final redactedQuery = _redactRawQuery(uri.query);
    try {
      return uri.replace(userInfo: '', query: redactedQuery).toString();
    } on FormatException {
      return redactUrlCredentials(url);
    }
  }
}

String _redactRawQuery(String rawQuery) {
  if (rawQuery.isEmpty) return rawQuery;
  return rawQuery
      .split('&')
      .map((part) {
        final eq = part.indexOf('=');
        if (eq < 0) return part;
        final rawKey = part.substring(0, eq);
        String normalizedKey;
        try {
          normalizedKey = Uri.decodeQueryComponent(rawKey).toLowerCase();
        } on FormatException {
          normalizedKey = rawKey.toLowerCase();
        }
        if (_sensitiveQueryKeys.contains(normalizedKey)) {
          return '$rawKey=%5BREDACTED%5D';
        }
        return part;
      })
      .join('&');
}

/// Matches the query component of a URL carrying a credential, e.g.
/// `?api-key=SECRET` or `&secret=SECRET`, covering every key in
/// [_sensitiveQueryKeys].
final RegExp _sensitiveQueryPattern = RegExp(
  r'([?&](?:api[-_]?key|apikey|access[-_]?key|accesskey|key|secret|token|password)=)[^&\s'
  '"\'#]+',
  caseSensitive: false,
);

/// Matches the user-info component of a URL, e.g. `https://user:pass@host/`.
final RegExp _userInfoPattern = RegExp(
  r'([a-z][a-z0-9+.-]*://)([^\s/'
  '"\'@]*@)',
);

/// Returns [text] with credentials embedded anywhere in the text replaced
/// by `[REDACTED]`.
///
/// Error responses can echo the request URL back inside the body; running
/// the body through this redaction keeps credentials out of error context
/// that callers may log.
String redactUrlCredentials(String text) => text
    .replaceAllMapped(
      _userInfoPattern,
      (match) => '${match.group(1)}[REDACTED]@',
    )
    .replaceAllMapped(
      _sensitiveQueryPattern,
      (match) => '${match.group(1)}[REDACTED]',
    );

/// Decodes a JSON response [body] without propagating the raw body or embedded
/// credentials in [FormatException.source] or [FormatException.toString].
Object? decodeJsonRedacted(String body) {
  try {
    return jsonDecode(body);
  } on FormatException catch (error) {
    throw FormatException(
      'Invalid JSON response: ${redactUrlCredentials(error.message)}',
    );
  }
}
