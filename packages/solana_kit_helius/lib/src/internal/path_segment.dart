/// Encodes [value] as one URL path segment.
///
/// `/`, `?`, `#`, and `%` cannot change the request path or query. Empty
/// strings, `.`, and `..` are rejected because encoding leaves them as dot
/// segments that a URL parser would still resolve.
String encodeHeliusPathSegment(String value, String name) {
  final segment = Uri.encodeComponent(value);

  if (RegExp(r'^\.{0,2}$').hasMatch(segment)) {
    throw ArgumentError.value(value, name, 'Invalid $name');
  }

  return segment;
}
