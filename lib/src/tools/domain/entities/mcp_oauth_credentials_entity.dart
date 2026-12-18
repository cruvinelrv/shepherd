/// Persisted OAuth 2.1 credentials for a remote MCP server (e.g. Marmelo MCP).
class McpOAuthCredentialsEntity {
  final String serverId;
  final String issuer;
  final String tokenEndpoint;
  final String clientId;
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  const McpOAuthCredentialsEntity({
    required this.serverId,
    required this.issuer,
    required this.tokenEndpoint,
    required this.clientId,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  bool isExpired({DateTime? now, Duration skew = const Duration(seconds: 60)}) {
    final ref = (now ?? DateTime.now().toUtc()).add(skew);
    return !expiresAt.isAfter(ref);
  }
}
