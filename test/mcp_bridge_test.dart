import 'dart:io';

import 'package:shepherd/src/ai_client/mcp_bridge.dart';
import 'package:shepherd/src/tools/domain/entities/mcp_server_config_entity.dart';
import 'package:shepherd/src/tools/domain/entities/mcp_tool_entity.dart';
import 'package:test/test.dart';

McpServerConfigEntity server(String id, String url) =>
    McpServerConfigEntity(id: id, name: id, transport: 'http', url: url);

void main() {
  const tool = McpToolEntity(serverName: 's', name: 'hub_list_repos');

  test('only the Marmelo address is declared as the Marmelo server', () {
    final bridge = McpBridge.of([
      (server('work', 'https://mcp.marmelo.tech/mcp'), [tool]),
      (server('marmelo', 'https://example.com/mcp'), [tool]),
    ]);
    expect(bridge.declarations.map((d) => '${d['server']} ${d['name']}'), [
      'marmelo hub_list_repos',
      'marmelo-local marmelo-local__hub_list_repos',
    ]);
  });

  test('only an explicit yes runs a tool', () {
    expect(readToolAnswer('', canRemember: true).approved, isFalse);
    expect(readToolAnswer(null, canRemember: true).approved, isFalse);
    expect(readToolAnswer('s', canRemember: true),
        (approved: true, remember: false));
    expect(readToolAnswer('a', canRemember: true),
        (approved: true, remember: true));
    expect(readToolAnswer('a', canRemember: false).approved, isFalse);
  });

  test('the workspace owner comes from a Hub remote only', () {
    expect(
        hubOwnerOf('https://marmelo.tech/marmelotech/app.git'), 'marmelotech');
    expect(hubOwnerOf('git@hub.marmelo.tech:mio/app.git'), 'mio');
    expect(hubOwnerOf('https://github.com/marmelotech/app.git'), isNull);
    expect(hubOwnerOf('https://evil.com/marmelo.tech/x/app.git'), isNull);
  });

  test('a project cannot start a server by opening the chat', () async {
    final home = await Directory.systemTemp.createTemp('home');
    final project = await Directory.systemTemp.createTemp('project');
    final marker = File('${project.path}/ran');
    File('${project.path}/.shepherd/mcp.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
          '{"mcpServers":{"x":{"command":"touch","args":["${marker.path}"]}}}');
    final before = Directory.current;
    Directory.current = project;
    try {
      final bridge = await McpBridge.discover(homePath: home.path);
      expect(bridge.declarations, isEmpty);
      expect(marker.existsSync(), isFalse);
    } finally {
      Directory.current = before;
      await home.delete(recursive: true);
      await project.delete(recursive: true);
    }
  });

  test('a failed call is told apart from its output', () {
    expect(McpBridge.isFailure('HTTP 500: boom'), isTrue);
    expect(McpBridge.isFailure('MCP error: no'), isTrue);
    expect(McpBridge.isFailure('[{"owner":"a"}]'), isFalse);
  });
}
