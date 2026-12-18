import 'dart:convert';

import 'package:shepherd/src/tools/data/models/mcp_server_config_model.dart';
import 'package:shepherd/src/tools/presentation/commands/hub_command.dart';
import 'package:test/test.dart';

void main() {
  final fakeCfg = const McpServerConfigModel(
    id: 'marmelo',
    name: 'marmelo',
    transport: 'http',
    url: 'https://mcp.marmelo.tech/mcp',
    headers: {'Authorization': 'Bearer test'},
  );

  test('shepherd hub routes repos, prs, pr create, runs, logs, and deploy-detect via MCP', () async {
    final calls = <({String tool, Map<String, dynamic> args})>[];
    final stdoutLines = <String>[];
    final stderrLines = <String>[];

    Future<String> fakeCall(cfg, String tool, Map<String, dynamic> args) async {
      calls.add((tool: tool, args: args));
      switch (tool) {
        case 'hub_list_repos':
          return jsonEncode([
            {
              'owner': 'marmelotech',
              'name': 'marmelo_observer',
              'is_private': true,
              'default_branch': 'main',
              'description': 'Observer',
            }
          ]);
        case 'hub_list_pull_requests':
          return jsonEncode([
            {
              'number': 13,
              'status': 'open',
              'title': 'feat: observer',
              'head': 'feat/obs',
              'base': 'main',
            }
          ]);
        case 'hub_create_pull_request':
          return jsonEncode({'number': 14, 'status': 'open'});
        case 'hub_list_runs':
          return jsonEncode([
            {
              'id': 'run-99',
              'status': 'success',
              'workflow': 'ci.yml',
              'branch': 'main',
            }
          ]);
        case 'hub_get_job_logs':
          return 'PASS ok ./...';
        case 'hub_detect_deploy':
          return jsonEncode({'stack': 'go', 'preset': 'go-systemd'});
        default:
          return '{}';
      }
    }

    Future<({String owner, String repo})?> fakeRepo(String? explicit) async =>
        (owner: 'marmelotech', repo: 'marmelo_observer');

    expect(
      await HubCommand.execute(
        ['repos', '--owner', 'marmelotech'],
        configOverride: fakeCfg,
        callTool: fakeCall,
        resolveRepo: fakeRepo,
        out: stdoutLines.add,
        err: stderrLines.add,
      ),
      0,
    );
    expect(calls.last.tool, 'hub_list_repos');
    expect(calls.last.args['owner'], 'marmelotech');
    expect(stdoutLines.join('\n'), contains('marmelotech/marmelo_observer'));

    expect(
      await HubCommand.execute(
        ['prs', '--status', 'open'],
        configOverride: fakeCfg,
        callTool: fakeCall,
        resolveRepo: fakeRepo,
        out: stdoutLines.add,
        err: stderrLines.add,
      ),
      0,
    );
    expect(calls.last.tool, 'hub_list_pull_requests');
    expect(calls.last.args['status'], 'open');

    expect(
      await HubCommand.execute(
        ['pr', 'create', '--title', 'Release 1.0', '--base', 'main'],
        configOverride: fakeCfg,
        callTool: fakeCall,
        resolveRepo: fakeRepo,
        currentBranch: () async => 'feat/hub',
        out: stdoutLines.add,
        err: stderrLines.add,
      ),
      0,
    );
    expect(calls.last.tool, 'hub_create_pull_request');
    expect(calls.last.args['head'], 'feat/hub');
    expect(calls.last.args['title'], 'Release 1.0');
    expect(stdoutLines.join('\n'), contains('Pull Request #14 created'));

    expect(
      await HubCommand.execute(
        ['runs', '--limit', '5'],
        configOverride: fakeCfg,
        callTool: fakeCall,
        resolveRepo: fakeRepo,
        out: stdoutLines.add,
        err: stderrLines.add,
      ),
      0,
    );
    expect(calls.last.tool, 'hub_list_runs');
    expect(calls.last.args['limit'], 5);

    expect(
      await HubCommand.execute(
        ['logs', 'run-99', 'test'],
        configOverride: fakeCfg,
        callTool: fakeCall,
        resolveRepo: fakeRepo,
        out: stdoutLines.add,
        err: stderrLines.add,
      ),
      0,
    );
    expect(calls.last.tool, 'hub_get_job_logs');
    expect(calls.last.args['run_id'], 'run-99');
    expect(calls.last.args['job'], 'test');

    expect(
      await HubCommand.execute(
        ['deploy-detect'],
        configOverride: fakeCfg,
        callTool: fakeCall,
        resolveRepo: fakeRepo,
        out: stdoutLines.add,
        err: stderrLines.add,
      ),
      0,
    );
    expect(calls.last.tool, 'hub_detect_deploy');
    expect(stderrLines, isEmpty);
  });
}
