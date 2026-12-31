import '../tools/presentation/commands/login_command.dart';
import '../tools/presentation/commands/mcp_command.dart';
import '../version.dart';
import 'ai_launcher.dart';

/// What `marmelo <arguments>` does.
enum MarmeloRoute { agent, login, mcp, version }

/// Everything that is not `login`, `mcp` or `--version` goes to the agent, so
/// a question typed as the arguments reaches it as it is.
MarmeloRoute marmeloRoute(List<String> arguments) =>
    switch (arguments.firstOrNull) {
      'login' => MarmeloRoute.login,
      'mcp' => MarmeloRoute.mcp,
      '--version' || '-v' => MarmeloRoute.version,
      _ => MarmeloRoute.agent,
    };

/// `marmelo`: the short way to the agent. Same chat, engine and login as
/// `shepherd ai`, which keeps working.
Future<void> runMarmelo(List<String> arguments) async {
  switch (marmeloRoute(arguments)) {
    case MarmeloRoute.login:
      await runLoginCommand(arguments.skip(1).toList());
    case MarmeloRoute.mcp:
      await McpCommand.execute(arguments.skip(1).toList());
    case MarmeloRoute.version:
      print('marmelo $shepherdVersion');
    case MarmeloRoute.agent:
      await runAiLauncher(arguments, agent: 'Marmelo', command: 'marmelo');
  }
}
