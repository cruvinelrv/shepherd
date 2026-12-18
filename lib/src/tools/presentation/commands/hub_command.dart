import 'dart:convert';
import 'dart:io';

import 'package:shepherd/src/utils/ansi_colors.dart';
import 'package:shepherd/src/utils/git_remote_utils.dart';

import '../../data/models/mcp_server_config_model.dart';
import '../../domain/entities/mcp_server_config_entity.dart';
import '../../domain/services/mcp_client_service.dart';
import 'mcp_command.dart';

typedef HubToolCaller = Future<String> Function(
  McpServerConfigEntity config,
  String toolName,
  Map<String, dynamic> arguments,
);

typedef HubRepoResolver = Future<({String owner, String repo})?> Function(
  String? explicit,
);

typedef HubBranchResolver = Future<String> Function();

/// First-class `shepherd hub` command backed by Marmelo MCP (`hub_*` tools).
class HubCommand {
  static Future<int> execute(
    List<String> args, {
    McpServerConfigModel? configOverride,
    HubToolCaller? callTool,
    HubRepoResolver? resolveRepo,
    HubBranchResolver? currentBranch,
    void Function(String)? out,
    void Function(String)? err,
  }) async {
    final writeOut = out ?? print;
    final writeErr = err ?? (m) => stderr.writeln(m);
    final caller = callTool ??
        (cfg, name, a) => McpClientService.callTool(cfg, name, a);
    final repoResolver = resolveRepo ?? _defaultResolveRepo;
    final branchResolver = currentBranch ?? _defaultCurrentBranch;

    if (args.isEmpty ||
        args.first == 'help' ||
        args.first == '--help' ||
        args.first == '-h') {
      _printHelp(writeOut);
      return 0;
    }

    final sub = args.first.toLowerCase();
    final rest = args.skip(1).toList();

    if (sub == 'connect' || sub == 'login') {
      await McpCommand.execute(['connect', 'marmelo', ...rest]);
      return 0;
    }
    if (sub == 'disconnect' || sub == 'logout') {
      await McpCommand.execute(['disconnect', 'marmelo']);
      return 0;
    }

    final cfg = configOverride ?? McpClientService.findMarmeloConfig();
    if (cfg == null) {
      writeErr(
        '${AnsiColors.brightRed}Marmelo MCP is not connected.${AnsiColors.reset} '
        'Run `shepherd hub connect` (OAuth in browser) or `shepherd mcp connect --token mhub_...`.',
      );
      return 1;
    }

    final wantJson = rest.contains('--json');

    switch (sub) {
      case 'whoami':
        final raw = await caller(cfg, 'whoami', {});
        writeOut(_prettyJson(raw));
        return _isToolError(raw) ? 1 : 0;

      case 'repos':
        return _handleRepos(cfg, rest, wantJson, caller, writeOut, writeErr);

      case 'info':
        return _handleInfo(
          cfg,
          rest,
          wantJson,
          caller,
          repoResolver,
          writeOut,
          writeErr,
        );

      case 'create':
        return _handleCreate(cfg, rest, wantJson, caller, writeOut, writeErr);

      case 'prs':
        return _handleListPrs(
          cfg,
          rest,
          wantJson,
          caller,
          repoResolver,
          writeOut,
          writeErr,
        );

      case 'pr':
        return _handlePr(
          cfg,
          rest,
          wantJson,
          caller,
          repoResolver,
          branchResolver,
          writeOut,
          writeErr,
        );

      case 'runs':
        return _handleRuns(
          cfg,
          rest,
          wantJson,
          caller,
          repoResolver,
          writeOut,
          writeErr,
        );

      case 'run':
        return _handleGetRun(
          cfg,
          rest,
          wantJson,
          caller,
          repoResolver,
          writeOut,
          writeErr,
        );

      case 'logs':
        return _handleJobLogs(
          cfg,
          rest,
          caller,
          repoResolver,
          writeOut,
          writeErr,
        );

      case 'checks':
        return _handleChecks(
          cfg,
          rest,
          wantJson,
          caller,
          repoResolver,
          branchResolver,
          writeOut,
          writeErr,
        );

      case 'workflows':
        return _handleWorkflows(
          cfg,
          rest,
          wantJson,
          caller,
          repoResolver,
          writeOut,
          writeErr,
        );

      case 'deploy-detect':
      case 'deploy':
        return _handleDeployDetect(
          cfg,
          rest,
          wantJson,
          caller,
          repoResolver,
          writeOut,
          writeErr,
        );

      default:
        writeErr(
          '${AnsiColors.brightRed}Unknown subcommand: shepherd hub $sub${AnsiColors.reset}',
        );
        _printHelp(writeOut);
        return 64;
    }
  }

  static Future<int> _handleRepos(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final owner = _flagValue(args, '--owner');
    final raw = await caller(cfg, 'hub_list_repos', {
      if (owner != null && owner.isNotEmpty) 'owner': owner,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    if (wantJson) {
      out(_prettyJson(raw));
      return 0;
    }
    final decoded = _tryJson(raw);
    if (decoded is List) {
      if (decoded.isEmpty) {
        out('No repositories found on Marmelo Hub.');
        return 0;
      }
      out(
        '\n${AnsiColors.bold}${AnsiColors.brightCyan}Marmelo Hub repositories (${decoded.length}):${AnsiColors.reset}',
      );
      for (final item in decoded) {
        if (item is Map) {
          final slug = '${item['owner']}/${item['name']}';
          final priv = item['is_private'] == true ? 'private' : 'public';
          final branch = item['default_branch'] ?? 'main';
          final desc = (item['description']?.toString() ?? '').trim();
          out(
            '  • ${AnsiColors.bold}$slug${AnsiColors.reset} [$priv · $branch]'
            '${desc.isNotEmpty ? ' — $desc' : ''}',
          );
        }
      }
      out('');
      return 0;
    }
    out(raw);
    return 0;
  }

  static Future<int> _handleInfo(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final repo = await repoResolver(_firstPositional(args));
    if (repo == null) {
      err('Provide owner/repo or run inside a Marmelo Hub git repository.');
      return 64;
    }
    final infoRaw = await caller(cfg, 'hub_get_repo', {
      'owner': repo.owner,
      'repo': repo.repo,
    });
    if (_isToolError(infoRaw)) {
      err(infoRaw);
      return 1;
    }
    final branchesRaw = await caller(cfg, 'hub_list_branches', {
      'owner': repo.owner,
      'repo': repo.repo,
    });
    final tagsRaw = await caller(cfg, 'hub_list_tags', {
      'owner': repo.owner,
      'repo': repo.repo,
    });
    if (wantJson) {
      out(
        const JsonEncoder.withIndent('  ').convert({
          'repo': _tryJson(infoRaw) ?? infoRaw,
          'branches': _tryJson(branchesRaw) ?? branchesRaw,
          'tags': _tryJson(tagsRaw) ?? tagsRaw,
        }),
      );
      return 0;
    }
    out(
      '\n${AnsiColors.bold}${AnsiColors.brightCyan}${repo.owner}/${repo.repo}${AnsiColors.reset}',
    );
    out(_prettyJson(infoRaw));
    out('${AnsiColors.bold}Branches:${AnsiColors.reset} $branchesRaw');
    out('${AnsiColors.bold}Tags:${AnsiColors.reset} $tagsRaw\n');
    return 0;
  }

  static Future<int> _handleCreate(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final name = _firstPositional(args);
    if (name == null || name.isEmpty) {
      err(
        'Usage: shepherd hub create <name> [--owner marmelotech] [--public] [--description "..."] [--init-remote]',
      );
      return 64;
    }
    final owner = _flagValue(args, '--owner') ?? 'marmelotech';
    final isPrivate = !args.contains('--public');
    final description = _flagValue(args, '--description') ?? '';
    final initRemote = args.contains('--init-remote');

    final raw = await caller(cfg, 'hub_create_repo', {
      'owner': owner,
      'name': name,
      'is_private': isPrivate,
      if (description.isNotEmpty) 'description': description,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    if (wantJson) {
      out(_prettyJson(raw));
    } else {
      out(
        '${AnsiColors.brightGreen}✓ Repository created on Marmelo Hub:${AnsiColors.reset} https://hub.marmelo.tech/$owner/$name.git',
      );
    }
    if (initRemote) {
      final res = await Process.run(
        'git',
        ['remote', 'add', 'origin', 'https://hub.marmelo.tech/$owner/$name.git'],
      );
      if (res.exitCode == 0) {
        out('Configured git remote origin -> https://hub.marmelo.tech/$owner/$name.git');
      } else {
        err('Warning: could not set origin remote: ${res.stderr}');
      }
    }
    return 0;
  }

  static Future<int> _handleListPrs(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final repo = await repoResolver(_firstPositional(args));
    if (repo == null) {
      err('Provide owner/repo or run inside a Marmelo Hub git repository.');
      return 64;
    }
    final status =
        _flagValue(args, '--status') ?? _flagValue(args, '--state') ?? 'open';
    final raw = await caller(cfg, 'hub_list_pull_requests', {
      'owner': repo.owner,
      'repo': repo.repo,
      'status': status,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    if (wantJson) {
      out(_prettyJson(raw));
      return 0;
    }
    final decoded = _tryJson(raw);
    if (decoded is List) {
      if (decoded.isEmpty) {
        out('No Pull Requests ($status) in ${repo.owner}/${repo.repo}.');
        return 0;
      }
      out(
        '\n${AnsiColors.bold}${AnsiColors.brightCyan}Pull Requests (${repo.owner}/${repo.repo} · $status):${AnsiColors.reset}',
      );
      for (final pr in decoded) {
        if (pr is Map) {
          out(
            '  #${pr['number']} [${pr['status'] ?? status}] ${pr['title']} '
            '(${pr['head'] ?? '?'} -> ${pr['base'] ?? '?'})',
          );
        }
      }
      out('');
      return 0;
    }
    out(raw);
    return 0;
  }

  static Future<int> _handlePr(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    HubBranchResolver branchResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    if (args.isEmpty) {
      err('Usage: shepherd hub pr <create|view> ...');
      return 64;
    }
    final action = args.first.toLowerCase();
    final rest = args.skip(1).toList();
    if (action == 'view') {
      final positionals = _allPositionals(rest);
      if (positionals.isEmpty) {
        err('Usage: shepherd hub pr view <number> [owner/repo]');
        return 64;
      }
      final numPr = int.tryParse(positionals.first.replaceFirst('#', ''));
      if (numPr == null) {
        err('Invalid PR number: ${positionals.first}');
        return 64;
      }
      final explicitRepo = positionals.length > 1 ? positionals[1] : null;
      final repo = await repoResolver(explicitRepo);
      if (repo == null) {
        err('Provide owner/repo or run inside a Marmelo Hub git repository.');
        return 64;
      }
      final raw = await caller(cfg, 'hub_get_pull_request', {
        'owner': repo.owner,
        'repo': repo.repo,
        'number': numPr,
      });
      if (_isToolError(raw)) {
        err(raw);
        return 1;
      }
      out(_prettyJson(raw));
      return 0;
    }

    if (action == 'create') {
      final repo = await repoResolver(_firstPositional(rest));
      if (repo == null) {
        err('Provide owner/repo or run inside a Marmelo Hub git repository.');
        return 64;
      }
      final head = _flagValue(rest, '--head') ?? await branchResolver();
      final base = _flagValue(rest, '--base') ?? 'main';
      final title = _flagValue(rest, '--title') ?? 'Merge $head into $base';
      final desc = _flagValue(rest, '--description') ??
          _flagValue(rest, '--body') ??
          'Created via Shepherd CLI';

      final raw = await caller(cfg, 'hub_create_pull_request', {
        'owner': repo.owner,
        'repo': repo.repo,
        'title': title,
        'head': head,
        'base': base,
        'description': desc,
      });
      if (_isToolError(raw)) {
        err(raw);
        return 1;
      }
      if (wantJson) {
        out(_prettyJson(raw));
        return 0;
      }
      final decoded = _tryJson(raw);
      if (decoded is Map && decoded['number'] != null) {
        final n = decoded['number'];
        out(
          '${AnsiColors.brightGreen}✓ Pull Request #$n created in ${repo.owner}/${repo.repo}!${AnsiColors.reset}',
        );
        out('URL: https://hub.marmelo.tech/#/r/${repo.owner}/${repo.repo}/pulls/$n');
        return 0;
      }
      out(raw);
      return 0;
    }

    err('Invalid PR action: $action (use create or view)');
    return 64;
  }

  static Future<int> _handleRuns(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final repo = await repoResolver(_firstPositional(args));
    if (repo == null) {
      err('Provide owner/repo or run inside a Marmelo Hub git repository.');
      return 64;
    }
    final branch = _flagValue(args, '--branch');
    final status = _flagValue(args, '--status');
    final limit = int.tryParse(_flagValue(args, '--limit') ?? '') ?? 10;

    final raw = await caller(cfg, 'hub_list_runs', {
      'owner': repo.owner,
      'repo': repo.repo,
      'limit': limit,
      if (branch != null && branch.isNotEmpty) 'branch': branch,
      if (status != null && status.isNotEmpty) 'status': status,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    if (wantJson) {
      out(_prettyJson(raw));
      return 0;
    }
    final decoded = _tryJson(raw);
    if (decoded is List) {
      if (decoded.isEmpty) {
        out('No Marmelo Actions runs in ${repo.owner}/${repo.repo}.');
        return 0;
      }
      out(
        '\n${AnsiColors.bold}${AnsiColors.brightCyan}Marmelo Actions (${repo.owner}/${repo.repo}):${AnsiColors.reset}',
      );
      for (final run in decoded) {
        if (run is Map) {
          out(
            '  • ${run['id']} [${run['status']}] ${run['workflow'] ?? run['name'] ?? ''} '
            '(${run['branch'] ?? ''})',
          );
        }
      }
      out('');
      return 0;
    }
    out(raw);
    return 0;
  }

  static Future<int> _handleGetRun(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final positionals = _allPositionals(args);
    if (positionals.isEmpty) {
      err('Usage: shepherd hub run <run_id> [owner/repo]');
      return 64;
    }
    final runId = positionals.first;
    final repo = await repoResolver(positionals.length > 1 ? positionals[1] : null);
    if (repo == null) {
      err('Provide owner/repo or run inside a Marmelo Hub git repository.');
      return 64;
    }
    final raw = await caller(cfg, 'hub_get_run', {
      'owner': repo.owner,
      'repo': repo.repo,
      'run_id': runId,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    out(_prettyJson(raw));
    return 0;
  }

  static Future<int> _handleJobLogs(
    McpServerConfigEntity cfg,
    List<String> args,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final positionals = _allPositionals(args);
    if (positionals.length < 2) {
      err('Usage: shepherd hub logs <run_id> <job_name> [owner/repo]');
      return 64;
    }
    final runId = positionals[0];
    final job = positionals[1];
    final repo = await repoResolver(positionals.length > 2 ? positionals[2] : null);
    if (repo == null) {
      err('Provide owner/repo or run inside a Marmelo Hub git repository.');
      return 64;
    }
    final raw = await caller(cfg, 'hub_get_job_logs', {
      'owner': repo.owner,
      'repo': repo.repo,
      'run_id': runId,
      'job': job,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    out(raw);
    return 0;
  }

  static Future<int> _handleChecks(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    HubBranchResolver branchResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final repo = await repoResolver(_firstPositional(args));
    if (repo == null) {
      err('Provide owner/repo or run inside a Marmelo Hub git repository.');
      return 64;
    }
    final sha = _flagValue(args, '--sha');
    final branch = sha == null
        ? (_flagValue(args, '--branch') ?? await branchResolver())
        : null;
    final raw = await caller(cfg, 'hub_get_checks', {
      'owner': repo.owner,
      'repo': repo.repo,
      if (sha != null && sha.isNotEmpty) 'sha': sha,
      if (branch != null && branch.isNotEmpty) 'branch': branch,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    out(_prettyJson(raw));
    return 0;
  }

  static Future<int> _handleWorkflows(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final repo = await repoResolver(_firstPositional(args));
    if (repo == null) {
      err('Provide owner/repo or run inside a Marmelo Hub git repository.');
      return 64;
    }
    final branch = _flagValue(args, '--branch');
    final raw = await caller(cfg, 'hub_list_workflows', {
      'owner': repo.owner,
      'repo': repo.repo,
      if (branch != null && branch.isNotEmpty) 'branch': branch,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    out(_prettyJson(raw));
    return 0;
  }

  static Future<int> _handleDeployDetect(
    McpServerConfigEntity cfg,
    List<String> args,
    bool wantJson,
    HubToolCaller caller,
    HubRepoResolver repoResolver,
    void Function(String) out,
    void Function(String) err,
  ) async {
    final repo = await repoResolver(_firstPositional(args));
    if (repo == null) {
      err('Provide owner/repo or run inside a Marmelo Hub git repository.');
      return 64;
    }
    final branch = _flagValue(args, '--branch');
    final raw = await caller(cfg, 'hub_detect_deploy', {
      'owner': repo.owner,
      'repo': repo.repo,
      if (branch != null && branch.isNotEmpty) 'branch': branch,
    });
    if (_isToolError(raw)) {
      err(raw);
      return 1;
    }
    out(_prettyJson(raw));
    return 0;
  }

  static Future<({String owner, String repo})?> _defaultResolveRepo(
    String? explicit,
  ) async {
    if (explicit != null && explicit.trim().isNotEmpty) {
      final raw = explicit.trim();
      final fromUrl = GitRemoteHelper.parseHubRepo(raw);
      if (fromUrl != null) return fromUrl;
      final parts = raw.split('/').where((s) => s.isNotEmpty).toList();
      if (parts.length == 2) return (owner: parts[0], repo: parts[1]);
      return null;
    }
    try {
      final r = await Process.run('git', ['remote', 'get-url', 'origin']);
      if (r.exitCode == 0) {
        return GitRemoteHelper.parseHubRepo('${r.stdout}'.trim());
      }
    } catch (_) {}
    return null;
  }

  static Future<String> _defaultCurrentBranch() async {
    try {
      final r =
          await Process.run('git', ['rev-parse', '--abbrev-ref', 'HEAD']);
      if (r.exitCode == 0) {
        final b = '${r.stdout}'.trim();
        if (b.isNotEmpty) return b;
      }
    } catch (_) {}
    return 'main';
  }

  static String? _flagValue(List<String> args, String name) {
    for (var i = 0; i < args.length; i++) {
      final a = args[i];
      if (a == name && i + 1 < args.length) return args[i + 1];
      if (a.startsWith('$name=')) return a.substring(name.length + 1);
    }
    return null;
  }

  static List<String> _allPositionals(List<String> args) {
    final out = <String>[];
    const valueFlags = {
      '--owner',
      '--status',
      '--state',
      '--branch',
      '--sha',
      '--limit',
      '--head',
      '--base',
      '--title',
      '--description',
      '--body',
    };
    for (var i = 0; i < args.length; i++) {
      final a = args[i];
      if (valueFlags.contains(a)) {
        i++;
        continue;
      }
      if (a.startsWith('-')) continue;
      out.add(a);
    }
    return out;
  }

  static String? _firstPositional(List<String> args) {
    final all = _allPositionals(args);
    return all.isNotEmpty ? all.first : null;
  }

  static dynamic _tryJson(String raw) {
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  static String _prettyJson(String raw) {
    final parsed = _tryJson(raw);
    if (parsed == null) return raw;
    return const JsonEncoder.withIndent('  ').convert(parsed);
  }

  static bool _isToolError(String raw) =>
      raw.startsWith('Falha ao executar') ||
      raw.startsWith('MCP error:') ||
      raw.startsWith('HTTP ');

  static void _printHelp(void Function(String) out) {
    final g = AnsiColors.brightGreen, x = AnsiColors.reset;
    out('''
${AnsiColors.bold}${AnsiColors.brightCyan}Marmelo Hub via Marmelo MCP (shepherd hub)$x

  ${g}shepherd hub connect$x [--token mhub_...]           Connect to Marmelo MCP (OAuth 2.1 in browser)
  ${g}shepherd hub disconnect$x                            Disconnect and remove saved credentials
  ${g}shepherd hub whoami$x                                Show authenticated Marmelo MCP account
  ${g}shepherd hub repos$x [--owner <owner>] [--json]      List repositories on Marmelo Hub
  ${g}shepherd hub info$x [owner/repo]                     Repository details, branches, and tags
  ${g}shepherd hub create$x <name> [--owner marmelotech]   Create repository (--public, --description, --init-remote)
  ${g}shepherd hub prs$x [owner/repo] [--status open|all]  List Pull Requests
  ${g}shepherd hub pr create$x [--title ...] [--base main] Open PR from current branch on Marmelo Hub
  ${g}shepherd hub pr view$x <number> [owner/repo]         Inspect a PR and its diff
  ${g}shepherd hub runs$x [owner/repo] [--limit 10]        List Marmelo Actions runs
  ${g}shepherd hub run$x <run_id> [owner/repo]             Inspect a run and its jobs
  ${g}shepherd hub logs$x <run_id> <job> [owner/repo]      Read logs for an Actions job
  ${g}shepherd hub checks$x [owner/repo] [--branch ...]    Check merge-blocking Actions checks
  ${g}shepherd hub workflows$x [owner/repo]                List repository workflows
  ${g}shepherd hub deploy-detect$x [owner/repo]            Detect stack, deploy presets, and environments
''');
  }
}
