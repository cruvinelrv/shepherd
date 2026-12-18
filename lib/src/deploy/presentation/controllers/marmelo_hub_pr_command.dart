import 'dart:convert';
import 'dart:io';

import '../../../tools/domain/services/mcp_client_service.dart';
import '../../../utils/git_remote_utils.dart';

/// Opens a Pull Request on Marmelo Hub via Marmelo MCP (`hub_create_pull_request`).
/// Args: `<owner/repo | remote-url> <source-branch> <target-branch> <title> [description]`
Future<bool> runMarmeloHubOpenPrCommand(
  List<String> args, {
  String? basePath,
}) async {
  if (args.length < 4) {
    stderr.writeln(
      'Uso: shepherd hub pr create <owner/repo> <source-branch> <target-branch> <title> [description]',
    );
    return false;
  }

  final rawRepo = args[0].trim();
  final sourceBranch = args[1].trim();
  final targetBranch = args[2].trim();
  final title = args[3].trim();
  final description = args.length > 4 ? args[4].trim() : '';

  final parsed = _parseOwnerRepo(rawRepo);
  if (parsed == null) {
    stderr.writeln(
      '\x1B[31mInvalid Marmelo Hub repository: "$rawRepo" (use owner/repo or a Hub URL).\x1B[0m',
    );
    return false;
  }

  final marmeloMcp =
      McpClientService.findMarmeloConfig(basePath: basePath ?? Directory.current.path);
  if (marmeloMcp == null) {
    print(
      '\x1B[33mMarmelo MCP is not configured. Run `shepherd hub connect` to open PRs on Marmelo Hub.\x1B[0m',
    );
    print(
      'Manual review: https://hub.marmelo.tech/#/r/${parsed.owner}/${parsed.repo}/reviews',
    );
    return false;
  }

  print(
    'Creating Pull Request in ${parsed.owner}/${parsed.repo} ($sourceBranch -> $targetBranch) via Marmelo MCP...',
  );
  final res = await McpClientService.callTool(
    marmeloMcp,
    'hub_create_pull_request',
    {
      'owner': parsed.owner,
      'repo': parsed.repo,
      'title': title,
      'head': sourceBranch,
      'base': targetBranch,
      'description': description.isNotEmpty
          ? description
          : 'Created via Shepherd CLI',
    },
  );

  try {
    final decoded = jsonDecode(res);
    if (decoded is Map && decoded['number'] != null) {
      final num = decoded['number'];
      print('\x1B[32mPull Request #$num created on Marmelo Hub!\x1B[0m');
      print(
        'PR URL: https://hub.marmelo.tech/#/r/${parsed.owner}/${parsed.repo}/pulls/$num',
      );
      return true;
    }
  } catch (_) {}

  print('Marmelo Hub PR: $res');
  return !res.startsWith('Falha') &&
      !res.startsWith('MCP error') &&
      !res.startsWith('HTTP ');
}

({String owner, String repo})? _parseOwnerRepo(String raw) {
  final hubParsed = GitRemoteHelper.parseHubRepo(raw);
  if (hubParsed != null) return hubParsed;
  final parts = raw.split('/').where((s) => s.isNotEmpty).toList();
  if (parts.length == 2 && !raw.contains('://')) {
    return (owner: parts[0], repo: parts[1]);
  }
  return null;
}
