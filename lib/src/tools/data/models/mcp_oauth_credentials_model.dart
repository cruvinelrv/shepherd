import '../../domain/entities/mcp_oauth_credentials_entity.dart';

/// JSON serialization model for [McpOAuthCredentialsEntity].
class McpOAuthCredentialsModel extends McpOAuthCredentialsEntity {
  const McpOAuthCredentialsModel({
    required super.serverId,
    required super.issuer,
    required super.tokenEndpoint,
    required super.clientId,
    required super.accessToken,
    required super.refreshToken,
    required super.expiresAt,
  });

  factory McpOAuthCredentialsModel.fromJson(
    String serverId,
    Map<String, dynamic> json,
  ) {
    final expRaw = json['expiresAt']?.toString() ?? '';
    final exp = DateTime.tryParse(expRaw)?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return McpOAuthCredentialsModel(
      serverId: json['serverId']?.toString() ?? serverId,
      issuer: json['issuer']?.toString() ?? '',
      tokenEndpoint: json['tokenEndpoint']?.toString() ?? '',
      clientId: json['clientId']?.toString() ?? '',
      accessToken: json['accessToken']?.toString() ?? '',
      refreshToken: json['refreshToken']?.toString() ?? '',
      expiresAt: exp,
    );
  }

  Map<String, dynamic> toJson() => {
        'serverId': serverId,
        'issuer': issuer,
        'tokenEndpoint': tokenEndpoint,
        'clientId': clientId,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };
}
