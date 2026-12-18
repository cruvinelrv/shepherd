import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../data/models/mcp_oauth_credentials_model.dart';
import '../entities/mcp_oauth_credentials_entity.dart';

/// Authorization server endpoints discovered via RFC 8414.
class McpOAuthMetadataEntity {
  final String issuer;
  final String registrationEndpoint;
  final String authorizationEndpoint;
  final String tokenEndpoint;

  const McpOAuthMetadataEntity({
    required this.issuer,
    required this.registrationEndpoint,
    required this.authorizationEndpoint,
    required this.tokenEndpoint,
  });
}

/// Implements OAuth 2.1 (Dynamic Client Registration + PKCE S256 + refresh tokens)
/// for remote MCP gateways such as Marmelo MCP (`https://mcp.marmelo.tech/mcp`).
class McpOAuthService {
  static String randomBase64Url(int byteLength) {
    final rng = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static String pkceChallenge(String verifier) {
    final digest = sha256.convert(utf8.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  static Uri issuerFromMcpUri(Uri mcpUri) {
    return Uri(
      scheme: mcpUri.scheme,
      host: mcpUri.host,
      port: mcpUri.hasPort ? mcpUri.port : null,
    );
  }

  static Future<McpOAuthMetadataEntity> discoverMetadata(
    Uri mcpUri, {
    http.Client? client,
  }) async {
    final issuerUri = issuerFromMcpUri(mcpUri);
    final issuer = issuerUri.toString().replaceAll(RegExp(r'/+$'), '');
    final httpClient = client ?? http.Client();
    final ownClient = client == null;
    try {
      final metaUri =
          Uri.parse('$issuer/.well-known/oauth-authorization-server');
      final res =
          await httpClient.get(metaUri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          return McpOAuthMetadataEntity(
            issuer: decoded['issuer']?.toString() ?? issuer,
            registrationEndpoint:
                decoded['registration_endpoint']?.toString() ??
                    '$issuer/oauth/register',
            authorizationEndpoint:
                decoded['authorization_endpoint']?.toString() ??
                    '$issuer/oauth/authorize',
            tokenEndpoint: decoded['token_endpoint']?.toString() ??
                '$issuer/oauth/token',
          );
        }
      }
    } catch (_) {
      // Fallback to standard Marmelo MCP OAuth endpoints.
    } finally {
      if (ownClient) httpClient.close();
    }
    return McpOAuthMetadataEntity(
      issuer: issuer,
      registrationEndpoint: '$issuer/oauth/register',
      authorizationEndpoint: '$issuer/oauth/authorize',
      tokenEndpoint: '$issuer/oauth/token',
    );
  }

  /// Runs a full loopback OAuth 2.1 PKCE login in the user's browser.
  static Future<McpOAuthCredentialsModel> authorizeInBrowser({
    required String serverId,
    required Uri mcpUri,
    String clientName = 'Shepherd CLI',
    String scope = 'hub drive',
    Duration timeout = const Duration(minutes: 3),
    http.Client? client,
    Future<void> Function(Uri authUrl)? openBrowser,
    void Function(String line)? log,
  }) async {
    final httpClient = client ?? http.Client();
    final ownClient = client == null;
    final callbackServer =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      final meta = await discoverMetadata(mcpUri, client: httpClient);
      final redirectUri = 'http://127.0.0.1:${callbackServer.port}/callback';

      // 1. Dynamic Client Registration (RFC 7591)
      final regRes = await httpClient
          .post(
            Uri.parse(meta.registrationEndpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'client_name': clientName,
              'redirect_uris': [redirectUri],
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (regRes.statusCode < 200 || regRes.statusCode >= 300) {
        throw HttpException(
          'OAuth register falhou (HTTP ${regRes.statusCode}): ${regRes.body}',
          uri: Uri.parse(meta.registrationEndpoint),
        );
      }
      final regJson = jsonDecode(regRes.body) as Map;
      final clientId = regJson['client_id']?.toString() ?? '';
      if (clientId.isEmpty) {
        throw StateError('OAuth register did not return client_id');
      }

      // 2. PKCE + state + authorization URL
      final verifier = randomBase64Url(48);
      final challenge = pkceChallenge(verifier);
      final state = randomBase64Url(24);

      final authUri = Uri.parse(meta.authorizationEndpoint).replace(
        queryParameters: {
          'response_type': 'code',
          'client_id': clientId,
          'redirect_uri': redirectUri,
          'state': state,
          'code_challenge': challenge,
          'code_challenge_method': 'S256',
          if (scope.trim().isNotEmpty) 'scope': scope.trim(),
        },
      );

      final codeCompleter = Completer<String>();
      callbackServer.listen((HttpRequest req) async {
        if (req.uri.path != '/callback') {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        final q = req.uri.queryParameters;
        final err = q['error'];
        final gotState = q['state'];
        final code = q['code'];

        req.response.headers.contentType = ContentType.html;
        if (err != null && err.isNotEmpty) {
          final desc = q['error_description'] ?? err;
          req.response.statusCode = HttpStatus.badRequest;
          req.response.write(
            '<!doctype html><meta charset="utf-8"><body style="font-family:system-ui;padding:32px">'
            '<h2>Login cancelado</h2><p>$desc</p></body>',
          );
          await req.response.close();
          if (!codeCompleter.isCompleted) {
            codeCompleter.completeError(StateError('OAuth erro: $desc'));
          }
          return;
        }
        if (gotState != state || code == null || code.isEmpty) {
          req.response.statusCode = HttpStatus.badRequest;
          req.response.write(
            '<!doctype html><meta charset="utf-8"><body style="font-family:system-ui;padding:32px">'
            '<h2>Invalid OAuth state</h2><p>Return to the terminal and try again.</p></body>',
          );
          await req.response.close();
          if (!codeCompleter.isCompleted) {
            codeCompleter.completeError(StateError('Invalid OAuth state'));
          }
          return;
        }

        req.response.statusCode = HttpStatus.ok;
        req.response.write(
          '<!doctype html><meta charset="utf-8"><body style="font-family:system-ui;padding:32px;background:#0b0c0f;color:#e6e8ee">'
          '<h2 style="color:#4ade80">Shepherd CLI connected to Marmelo MCP!</h2>'
          '<p>You can close this tab and return to the terminal.</p></body>',
        );
        await req.response.close();
        if (!codeCompleter.isCompleted) {
          codeCompleter.complete(code);
        }
      });

      final opener = openBrowser ?? _openSystemBrowser;
      log?.call('Opening browser for Marmelo SSO login...');
      log?.call('If it does not open automatically, visit:\n  $authUri');
      try {
        await opener(authUri);
      } catch (_) {
        // URL already printed for manual open.
      }

      final code = await codeCompleter.future.timeout(
        timeout,
        onTimeout: () => throw TimeoutException(
          'Tempo esgotado aguardando login no navegador.',
          timeout,
        ),
      );

      // 3. Exchange authorization code for access + refresh tokens
      final tokRes = await httpClient
          .post(
            Uri.parse(meta.tokenEndpoint),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'grant_type': 'authorization_code',
              'client_id': clientId,
              'code': code,
              'redirect_uri': redirectUri,
              'code_verifier': verifier,
            },
          )
          .timeout(const Duration(seconds: 15));

      if (tokRes.statusCode < 200 || tokRes.statusCode >= 300) {
        throw HttpException(
          'OAuth token falhou (HTTP ${tokRes.statusCode}): ${tokRes.body}',
          uri: Uri.parse(meta.tokenEndpoint),
        );
      }

      return _parseTokenResponse(
        serverId: serverId,
        issuer: meta.issuer,
        tokenEndpoint: meta.tokenEndpoint,
        clientId: clientId,
        rawBody: tokRes.body,
      );
    } finally {
      await callbackServer.close(force: true);
      if (ownClient) httpClient.close();
    }
  }

  /// Refreshes an expired access token using its stored refresh token.
  static Future<McpOAuthCredentialsModel> refresh(
    McpOAuthCredentialsEntity creds, {
    http.Client? client,
  }) async {
    if (creds.refreshToken.isEmpty || creds.tokenEndpoint.isEmpty) {
      throw StateError('Credenciais OAuth sem refresh_token');
    }
    final httpClient = client ?? http.Client();
    final ownClient = client == null;
    try {
      final res = await httpClient
          .post(
            Uri.parse(creds.tokenEndpoint),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'grant_type': 'refresh_token',
              'client_id': creds.clientId,
              'refresh_token': creds.refreshToken,
            },
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException(
          'OAuth refresh falhou (HTTP ${res.statusCode}): ${res.body}',
          uri: Uri.parse(creds.tokenEndpoint),
        );
      }
      return _parseTokenResponse(
        serverId: creds.serverId,
        issuer: creds.issuer,
        tokenEndpoint: creds.tokenEndpoint,
        clientId: creds.clientId,
        rawBody: res.body,
        fallbackRefresh: creds.refreshToken,
      );
    } finally {
      if (ownClient) httpClient.close();
    }
  }

  static McpOAuthCredentialsModel _parseTokenResponse({
    required String serverId,
    required String issuer,
    required String tokenEndpoint,
    required String clientId,
    required String rawBody,
    String fallbackRefresh = '',
  }) {
    final decoded = jsonDecode(rawBody) as Map;
    final accessToken = decoded['access_token']?.toString() ?? '';
    if (accessToken.isEmpty) {
      throw StateError('OAuth token response missing access_token');
    }
    final refreshToken = decoded['refresh_token']?.toString() ?? fallbackRefresh;
    final expiresIn = (decoded['expires_in'] is num)
        ? (decoded['expires_in'] as num).toInt()
        : 3600;
    return McpOAuthCredentialsModel(
      serverId: serverId,
      issuer: issuer,
      tokenEndpoint: tokenEndpoint,
      clientId: clientId,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
    );
  }

  static File _storeFile({String? homePath}) {
    final home = homePath ??
        Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'];
    if (home == null || home.isEmpty) {
      throw StateError('HOME is not defined');
    }
    return File(p.join(home, '.shepherd', 'mcp_oauth.json'));
  }

  static void save(McpOAuthCredentialsModel creds, {String? homePath}) {
    final file = _storeFile(homePath: homePath);
    file.parent.createSync(recursive: true);
    Map<String, dynamic> root = {};
    if (file.existsSync()) {
      try {
        final decoded = jsonDecode(file.readAsStringSync());
        if (decoded is Map) root = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    root[creds.serverId] = creds.toJson();
    file.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(root)}\n');
    _chmod600(file);
  }

  static McpOAuthCredentialsModel? load(String serverId, {String? homePath}) {
    try {
      final file = _storeFile(homePath: homePath);
      if (!file.existsSync()) return null;
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is Map && decoded[serverId] is Map) {
        return McpOAuthCredentialsModel.fromJson(
          serverId,
          Map<String, dynamic>.from(decoded[serverId] as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  static void delete(String serverId, {String? homePath}) {
    try {
      final file = _storeFile(homePath: homePath);
      if (!file.existsSync()) return;
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is Map) {
        final root = Map<String, dynamic>.from(decoded);
        root.remove(serverId);
        file.writeAsStringSync(
          '${const JsonEncoder.withIndent('  ').convert(root)}\n',
        );
        _chmod600(file);
      }
    } catch (_) {}
  }

  static void _chmod600(File file) {
    if (!Platform.isWindows) {
      try {
        Process.runSync('chmod', ['600', file.path]);
      } catch (_) {}
    }
  }

  static Future<void> _openSystemBrowser(Uri uri) async {
    if (Platform.isMacOS) {
      await Process.run('open', [uri.toString()]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [uri.toString()]);
    } else if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', uri.toString()]);
    }
  }
}
