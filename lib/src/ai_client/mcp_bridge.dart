import 'dart:io';

import '../tools/domain/entities/mcp_server_config_entity.dart';
import '../tools/domain/entities/mcp_tool_entity.dart';
import '../tools/domain/services/mcp_client_service.dart';

/// The MCP servers this computer has configured, offered to the engine. The
/// CLI only connects and runs: which tool to use, and what must be confirmed,
/// is the engine's.
class McpBridge {
  final List<Map<String, dynamic>> declarations;
  final Map<String, (McpServerConfigEntity, String)> _targets;

  McpBridge._(this.declarations, this._targets);
  McpBridge.empty() : this._(const [], const {});

  /// The server id the engine trusts by tool name. Only the real Marmelo
  /// address gets it, whatever another entry calls itself.
  static String serverId(McpServerConfigEntity c) {
    if (Uri.tryParse(c.url ?? '')?.host == 'mcp.marmelo.tech') return 'marmelo';
    final id = c.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '-');
    return id == 'marmelo' ? 'marmelo-local' : id;
  }

  factory McpBridge.of(
      List<(McpServerConfigEntity, List<McpToolEntity>)> servers) {
    final declarations = <Map<String, dynamic>>[];
    final targets = <String, (McpServerConfigEntity, String)>{};
    for (final (config, tools) in servers) {
      final server = serverId(config);
      for (final tool in tools) {
        final name =
            server == 'marmelo' ? tool.name : '${server}__${tool.name}';
        if (targets.containsKey(name)) continue;
        targets[name] = (config, tool.name);
        declarations.add({
          'name': name,
          'server': server,
          'tool': tool.name,
          'description': tool.description ?? '',
          'inputSchema': tool.inputSchema,
          'readOnly': tool.readOnly,
          'destructive': tool.destructive,
        });
      }
    }
    return McpBridge._(declarations, targets);
  }

  /// Asks every server of the user's own `~/.shepherd` for its tools; one that
  /// fails is left out. A project's `.shepherd/` servers are not opened here:
  /// a cloned repository could start any command just by opening the chat.
  static Future<McpBridge> discover({String? homePath}) async {
    final home = homePath ??
        Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'];
    if (home == null) return McpBridge.empty();
    final configs =
        McpClientService.loadConfigs(basePath: home, homePath: home);
    final marmelo =
        McpClientService.findMarmeloConfig(basePath: home, homePath: home);
    if (marmelo != null && configs.every((c) => c.id != marmelo.id)) {
      configs.add(marmelo);
    }
    final servers = await Future.wait(configs.map((c) async {
      try {
        return (
          c as McpServerConfigEntity,
          await McpClientService.listToolsForServer(c)
        );
      } catch (_) {
        return (c as McpServerConfigEntity, <McpToolEntity>[]);
      }
    }));
    return McpBridge.of(servers);
  }

  Future<({String output, String? error})> run(
      String name, Map<String, dynamic> arguments) async {
    final target = _targets[name];
    if (target == null) return (output: '', error: 'unknown tool $name');
    try {
      final out =
          await McpClientService.callTool(target.$1, target.$2, arguments);
      return isFailure(out)
          ? (output: '', error: out)
          : (output: out, error: null);
    } catch (e) {
      return (output: '', error: '$e');
    }
  }

  /// The client reports a failed call as text.
  static bool isFailure(String out) =>
      RegExp(r'^(MCP error:|HTTP \d{3}:|HTTP URL not|Falha ao )').hasMatch(out);
}

/// The arguments of a call, one per line, long values cut.
String describeArguments(Map<String, dynamic> args) => args.entries.map((e) {
      final v = '${e.value}';
      return '  ${e.key}: ${v.length > 300 ? '${v.substring(0, 300)}…' : v}';
    }).join('\n');

/// Only an explicit yes runs a tool; "a" also remembers it where allowed.
({bool approved, bool remember}) readToolAnswer(String? typed,
    {required bool canRemember}) {
  final a = typed?.trim().toLowerCase() ?? '';
  if (canRemember && a == 'a') return (approved: true, remember: true);
  return (
    approved: const {'y', 'yes', 's', 'sim', 'si', 's\u00ed'}.contains(a),
    remember: false
  );
}

/// The Marmelo Hub owner of this folder's `origin`, or null.
Future<String?> hubOwnerOfFolder([String? folder]) async {
  try {
    final r = await Process.run('git', ['remote', 'get-url', 'origin'],
        workingDirectory: folder);
    return r.exitCode == 0 ? hubOwnerOf('${r.stdout}'.trim()) : null;
  } catch (_) {
    return null;
  }
}

String? hubOwnerOf(String remote) => RegExp(
        r'^(?:https://(?:[^@/]*@)?|git@|ssh://git@)(?:hub\.)?marmelo\.tech[:/]+([^/]+)/')
    .firstMatch(remote)
    ?.group(1);
