import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shepherd/src/tools/domain/services/mcp_oauth_service.dart';
import 'package:test/test.dart';

void main() {
  test('McpOAuthService completes DCR + PKCE S256 + token exchange + refresh', () async {
    String? expectedChallenge;
    String? registeredRedirect;

    final fakeAuthServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => fakeAuthServer.close(force: true));

    final baseUrl = 'http://127.0.0.1:${fakeAuthServer.port}';
    fakeAuthServer.listen((HttpRequest req) async {
      if (req.uri.path == '/.well-known/oauth-authorization-server') {
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode({
          'issuer': baseUrl,
          'registration_endpoint': '$baseUrl/oauth/register',
          'authorization_endpoint': '$baseUrl/oauth/authorize',
          'token_endpoint': '$baseUrl/oauth/token',
        }));
        await req.response.close();
        return;
      }

      if (req.uri.path == '/oauth/register' && req.method == 'POST') {
        final body = jsonDecode(await utf8.decoder.bind(req).join()) as Map;
        registeredRedirect = (body['redirect_uris'] as List).first.toString();
        req.response.statusCode = 201;
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode({'client_id': 'mmcpc_test_client'}));
        await req.response.close();
        return;
      }

      if (req.uri.path == '/oauth/token' && req.method == 'POST') {
        final raw = await utf8.decoder.bind(req).join();
        final form = Uri.splitQueryString(raw);
        if (form['grant_type'] == 'authorization_code') {
          final verifier = form['code_verifier'] ?? '';
          expect(McpOAuthService.pkceChallenge(verifier), expectedChallenge);
          expect(form['redirect_uri'], registeredRedirect);
          expect(form['code'], 'auth-code-123');
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode({
            'access_token': 'mmcp_access_1',
            'refresh_token': 'mmcpr_refresh_1',
            'expires_in': 3600,
          }));
          await req.response.close();
          return;
        }
        if (form['grant_type'] == 'refresh_token') {
          expect(form['refresh_token'], 'mmcpr_refresh_1');
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode({
            'access_token': 'mmcp_access_2',
            'refresh_token': 'mmcpr_refresh_2',
            'expires_in': 3600,
          }));
          await req.response.close();
          return;
        }
      }

      req.response.statusCode = 404;
      await req.response.close();
    });

    // Simulate browser visiting authorize URL and redirecting back to loopback callback.
    final creds = await McpOAuthService.authorizeInBrowser(
      serverId: 'marmelo',
      mcpUri: Uri.parse('$baseUrl/mcp'),
      openBrowser: (authUri) async {
        expect(authUri.queryParameters['client_id'], 'mmcpc_test_client');
        expect(authUri.queryParameters['code_challenge_method'], 'S256');
        expectedChallenge = authUri.queryParameters['code_challenge'];
        final redirect = Uri.parse(authUri.queryParameters['redirect_uri']!);
        final state = authUri.queryParameters['state']!;
        final cbUri = redirect.replace(queryParameters: {
          'code': 'auth-code-123',
          'state': state,
        });
        final cbRes = await http.get(cbUri);
        expect(cbRes.statusCode, 200);
      },
    );

    expect(creds.accessToken, 'mmcp_access_1');
    expect(creds.refreshToken, 'mmcpr_refresh_1');
    expect(creds.isExpired(), isFalse);

    // Save, load, refresh, and delete
    final tmpHome = Directory.systemTemp.createTempSync('shepherd-oauth-');
    addTearDown(() => tmpHome.deleteSync(recursive: true));
    McpOAuthService.save(creds, homePath: tmpHome.path);
    final loaded = McpOAuthService.load('marmelo', homePath: tmpHome.path);
    expect(loaded, isNotNull);
    expect(loaded!.accessToken, 'mmcp_access_1');

    final refreshed = await McpOAuthService.refresh(loaded);
    expect(refreshed.accessToken, 'mmcp_access_2');
    expect(refreshed.refreshToken, 'mmcpr_refresh_2');

    McpOAuthService.delete('marmelo', homePath: tmpHome.path);
    expect(McpOAuthService.load('marmelo', homePath: tmpHome.path), isNull);
  });
}
