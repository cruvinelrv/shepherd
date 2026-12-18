import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shepherd/src/ai_client/session_reader.dart';
import 'package:shepherd/src/utils/ansi_colors.dart';
import '../../../i18n/i18n.dart';
import '../../data/models/mcp_server_config_model.dart';
import '../../domain/services/mcp_client_service.dart';
import '../../domain/services/mcp_oauth_service.dart';

/// Handler for `shepherd mcp` command and Shell REPL `mcp` commands.
class McpCommand {
  static Future<void> execute(List<String> args) async {
    final sub = args.isNotEmpty ? args.first.toLowerCase() : 'list';

    switch (sub) {
      case 'list':
        await _handleList();
        break;
      case 'status':
        await _handleStatus();
        break;
      case 'call':
        await _handleCall(args.skip(1).toList());
        break;
      case 'connect':
        await _handleConnect(args.skip(1).toList());
        break;
      case 'disconnect':
      case 'logout':
        await _handleDisconnect(args.skip(1).toList());
        break;
      case 'help':
      default:
        _printHelp();
        break;
    }
  }

  static Future<void> _handleList() async {
    final configs = McpClientService.loadConfigs();
    if (configs.isEmpty) {
      print(
          '\n${AnsiColors.brightYellow}${t('mcp.none_global')}${AnsiColors.reset}');
      print(t('mcp.edit', {
        'file': '${AnsiColors.brightCyan}.shepherd/mcp.json${AnsiColors.reset}'
      }));
      print(t('mcp.example'));
      print('''{
  "mcpServers": {
    "git": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-git", "."]
    }
  }
}''');
      return;
    }

    print('\n${AnsiColors.bold}${AnsiColors.brightCyan}${t('mcp.configured', {
          'n': configs.length
        })}${AnsiColors.reset}');
    for (final cfg in configs) {
      final desc = cfg.isHttp
          ? 'HTTP: ${cfg.url}'
          : '${t('mcp.command_label')}: ${cfg.command} ${cfg.args.join(' ')}';
      print('\n  ${AnsiColors.bold}• ${cfg.name}${AnsiColors.reset} [$desc]');
      stdoutWrite(t('mcp.connecting'));
      final stopwatch = Stopwatch()..start();
      try {
        final tools = await McpClientService.listToolsForServer(cfg);
        stopwatch.stop();
        print(
            '${AnsiColors.brightGreen}OK${AnsiColors.reset} ${t('mcp.ok_tools', {
              'ms': stopwatch.elapsedMilliseconds,
              'n': tools.length
            })}');
        for (final tool in tools) {
          final desc = tool.description != null ? ' - ${tool.description}' : '';
          print(
              '      ⚡ ${AnsiColors.brightYellow}${tool.name}${AnsiColors.reset}$desc');
        }
      } catch (e) {
        stopwatch.stop();
        print(
            '${AnsiColors.brightRed}${t('mcp.failed')}${AnsiColors.reset} ($e)');
      }
    }
    print('');
  }

  static Future<void> _handleStatus() async {
    final configs = McpClientService.loadConfigs();
    if (configs.isEmpty) {
      print(
          '\n${AnsiColors.brightYellow}${t('mcp.none_file')}${AnsiColors.reset}\n');
      return;
    }

    print(
        '\n${AnsiColors.bold}${AnsiColors.brightCyan}${t('mcp.check_title')}${AnsiColors.reset}');
    for (final cfg in configs) {
      stdoutWrite(t('mcp.handshake', {'name': cfg.name}));
      final sw = Stopwatch()..start();
      try {
        final tools = await McpClientService.listToolsForServer(cfg);
        sw.stop();
        print(
            '${AnsiColors.brightGreen}ONLINE${AnsiColors.reset} ${t('mcp.online', {
              'ms': sw.elapsedMilliseconds,
              'n': tools.length
            })}');
      } catch (e) {
        sw.stop();
        print(
            '${AnsiColors.brightRed}${t('mcp.offline')}${AnsiColors.reset} ($e)');
      }
    }
    print('');
  }

  static Future<void> _handleCall(List<String> args) async {
    if (args.length < 2) {
      print(
          '${AnsiColors.brightRed}${t('mcp.usage')}${AnsiColors.reset} ${t('mcp.usage_call')}');
      print(t('mcp.example_call'));
      return;
    }

    final serverName = args[0];
    final toolName = args[1];
    Map<String, dynamic> toolArgs = {};

    if (args.length > 2) {
      try {
        final rawJson = args.sublist(2).join(' ');
        final parsed = jsonDecode(rawJson);
        if (parsed is Map) {
          toolArgs = Map<String, dynamic>.from(parsed);
        }
      } catch (e) {
        print(
            '${AnsiColors.brightRed}${t('mcp.bad_json')}${AnsiColors.reset} $e');
        return;
      }
    }

    final configs = McpClientService.loadConfigs();
    final config = configs
        .where((c) => c.name.toLowerCase() == serverName.toLowerCase())
        .firstOrNull;

    if (config == null) {
      print('${AnsiColors.brightRed}${t('mcp.not_found', {
            'name': serverName
          })}${AnsiColors.reset}');
      return;
    }

    print(
        '${t('mcp.running')} ${AnsiColors.brightCyan}$serverName::$toolName${AnsiColors.reset}...');
    final result = await McpClientService.callTool(config, toolName, toolArgs);
    print('\n${AnsiColors.bold}${t('mcp.result')}${AnsiColors.reset}');
    print(result);
    print('');
  }

  static Future<void> _handleConnect(List<String> args) async {
    String serverId = 'marmelo';
    String url = 'https://mcp.marmelo.tech/mcp';
    String hubUrl = 'https://hub.marmelo.tech';
    String scope = 'hub drive';
    String? token;
    bool forceOAuth = false;
    bool useSession = false;

    for (var i = 0; i < args.length; i++) {
      final a = args[i];
      if (a == '--token' && i + 1 < args.length) {
        token = args[++i].trim();
      } else if (a.startsWith('--token=')) {
        token = a.substring('--token='.length).trim();
      } else if (a == '--url' && i + 1 < args.length) {
        url = args[++i].trim();
      } else if (a.startsWith('--url=')) {
        url = a.substring('--url='.length).trim();
      } else if (a == '--hub-url' && i + 1 < args.length) {
        hubUrl = args[++i].trim();
      } else if (a == '--scope' && i + 1 < args.length) {
        scope = args[++i].trim();
      } else if (a == '--oauth' || a == '--browser') {
        forceOAuth = true;
      } else if (a == '--use-session') {
        useSession = true;
      } else if (!a.startsWith('-') && a.trim().isNotEmpty) {
        serverId = a.trim().toLowerCase();
      }
    }

    if (token == null || token.isEmpty) {
      final envToken = Platform.environment['MARMELO_MCP_TOKEN']?.trim() ?? '';
      if (!forceOAuth && !useSession && envToken.isNotEmpty) {
        token = envToken;
      } else if (useSession) {
        final session = LoginSession.read();
        if (session == null || session.token.isEmpty) {
          print(
            '${AnsiColors.brightRed}Run `shepherd login` first (or use OAuth via `shepherd mcp connect` / `--token mhub_...`).${AnsiColors.reset}',
          );
          return;
        }
        token = await _mintHubAIToken(hubUrl, session.token) ?? session.token;
      } else {
        // Default: OAuth 2.1 PKCE login via Marmelo SSO in browser (with automatic refresh).
        try {
          final creds = await McpOAuthService.authorizeInBrowser(
            serverId: serverId,
            mcpUri: Uri.parse(url),
            scope: scope,
            log: print,
          );
          McpOAuthService.save(creds);
          token = creds.accessToken;
          print(
            '${AnsiColors.brightGreen}✓ Authenticated via OAuth 2.1 with Marmelo SSO!${AnsiColors.reset}',
          );
        } catch (e) {
          print(
            '${AnsiColors.brightRed}OAuth login failed:${AnsiColors.reset} $e',
          );
          print(
            'Tip: you can also connect with a Marmelo Hub token: shepherd mcp connect --token mhub_...',
          );
          return;
        }
      }
    } else {
      // Explicit static token replaces any old OAuth state for this server.
      McpOAuthService.delete(serverId);
    }

    final cfg = McpServerConfigModel(
      id: serverId,
      name: serverId,
      transport: 'http',
      url: url,
      headers: {'Authorization': 'Bearer $token'},
    );
    McpClientService.saveGlobalServer(cfg);
    stdoutWrite('Connecting to $url...');
    try {
      final tools = await McpClientService.listToolsForServer(cfg);
      print(
        '${AnsiColors.brightGreen}OK${AnsiColors.reset} (${tools.length} tools available on Marmelo MCP)',
      );
      for (final tl in tools) {
        print('  ⚡ ${AnsiColors.brightYellow}${tl.name}${AnsiColors.reset}');
      }
    } catch (e) {
      print(
        '${AnsiColors.brightYellow}Saved to ~/.shepherd/mcp.json (0600), but handshake failed:${AnsiColors.reset} $e',
      );
    }
  }

  static Future<void> _handleDisconnect(List<String> args) async {
    final serverId = args.isNotEmpty ? args.first.trim().toLowerCase() : 'marmelo';
    final removed = McpClientService.removeGlobalServer(serverId);
    if (removed) {
      print(
        '${AnsiColors.brightGreen}✓ Removed MCP server "$serverId" and saved OAuth credentials.${AnsiColors.reset}',
      );
    } else {
      print(
        '${AnsiColors.brightYellow}MCP server "$serverId" was not saved in ~/.shepherd/mcp.json.${AnsiColors.reset}',
      );
    }
  }

  static Future<String?> _mintHubAIToken(String hubUrl, String sessionToken) async {
    try {
      final res = await http
          .post(
            Uri.parse('${hubUrl.replaceAll(RegExp(r'/+$'), '')}/api/v1/tokens'),
            headers: {
              'Authorization': 'Bearer $sessionToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'name': 'Shepherd CLI (MCP)',
              'scope': 'ai',
              'hours': 7 * 24,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 201) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['token'] is String && (decoded['token'] as String).isNotEmpty) {
          return decoded['token'] as String;
        }
      }
    } catch (_) {}
    return null;
  }

  static void _printHelp() {
    final g = AnsiColors.brightGreen, x = AnsiColors.reset;
    print('''
${AnsiColors.bold}${AnsiColors.brightCyan}${t('mcp.help_title')}$x

  ${g}shepherd mcp$x ${t('mcp.help_list')} ${g}mcp list$x        ${t('mcp.help_list_desc')}
  ${g}shepherd mcp status$x               ${t('mcp.help_status_desc')}
  ${g}shepherd mcp connect [marmelo]$x       Connect to Marmelo MCP via OAuth 2.1 (or --token mhub_...)
  ${g}shepherd mcp disconnect [marmelo]$x    Remove saved MCP server and OAuth credentials
  ${g}shepherd mcp call <srv> <tool> [args]$x ${t('mcp.help_call_desc')}
''');
  }

  static void stdoutWrite(String msg) {
    // helper wrapper
    print(msg);
  }
}
