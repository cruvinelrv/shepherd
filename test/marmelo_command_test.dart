import 'package:shepherd/src/ai_client/marmelo_runner.dart';
import 'package:shepherd/src/ai_client/terminal_chat.dart';
import 'package:test/test.dart';

void main() {
  test('marmelo goes to the agent unless asked for login, mcp or version', () {
    expect(marmeloRoute([]), MarmeloRoute.agent);
    expect(marmeloRoute(['how do I login?']), MarmeloRoute.agent);
    expect(marmeloRoute(['--plan', 'add a page']), MarmeloRoute.agent);
    expect(marmeloRoute(['config']), MarmeloRoute.agent);
    expect(marmeloRoute(['login']), MarmeloRoute.login);
    expect(marmeloRoute(['mcp', 'connect']), MarmeloRoute.mcp);
    expect(marmeloRoute(['--version']), MarmeloRoute.version);
  });

  test('the chat leaves with the word or the /command', () {
    for (final line in ['exit', '/exit', '/quit', '/SAIR', 'salir', ':q']) {
      expect(TerminalChat.isExit(line), isTrue, reason: line);
    }
    expect(TerminalChat.isExit('/model'), isFalse);
    expect(TerminalChat.isExit('how to exit vim'), isFalse);
  });
}
