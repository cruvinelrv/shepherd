import '../commands/lang_command.dart';
import 'dart:io';
import '../../domain/services/changelog_service.dart';
import '../../../menu/presentation/cli/direct_commands.dart';
import '../../../utils/cli_parser.dart';
import '../commands/git_recover_command.dart';
import '../commands/auto_update_command.dart';
import '../commands/update_command.dart';
import '../../../ai_client/ai_launcher.dart';
import '../commands/deploy_command.dart';
import '../commands/init_command.dart';
import '../commands/login_command.dart';
import '../commands/clean_command.dart';
import '../commands/tag_command.dart';
import '../commands/test_command.dart';
import '../commands/flow_command.dart';
import '../../../domains/presentation/commands/story_commands.dart';
import '../../../sync/presentation/commands/pull_command.dart';
import '../commands/mcp_command.dart';
import '../commands/hub_command.dart';
import 'package:shepherd/src/version.dart';
import 'package:yaml/yaml.dart';
import '../../domain/services/workspace_manifest_service.dart';
import '../../domain/services/workspace_scaffold_service.dart';
import 'shepherd_shell.dart';

/// Commands that only print or reach the network. They must not create `.shepherd/`
/// in whatever folder they happen to be run from.
const _commandsWithoutWorkspace = {'version', 'help', 'update', '--help', '-h'};

/// Whether running [arguments] should first make sure `.shepherd/` exists here.
/// No arguments starts the shell, which does need it.
bool shouldScaffoldWorkspace(List<String> arguments) =>
    arguments.isEmpty ||
    !_commandsWithoutWorkspace.contains(arguments.first.toLowerCase());

/// Only a folder that already is a workspace gets its missing files filled in;
/// a folder without one is never turned into a workspace named after it.
bool _shouldScaffoldHere(List<String> arguments) =>
    shouldScaffoldWorkspace(arguments) && WorkspaceManifest.tryLoad() != null;

/// Main Shepherd CLI runner
Future<void> runShepherd(List<String> arguments) async {
  // Ensure standard workspace and project YAML files are present
  if (_shouldScaffoldHere(arguments)) {
    WorkspaceScaffoldService.ensureShepherdFiles();
  }

  if (arguments.isEmpty) {
    // No arguments: launch modern Shepherd Interactive Shell (REPL) directly
    await ShepherdShell.start();
    return;
  }

  await executeShepherdCommand(arguments);
}

/// Executes a single Shepherd command line invocation.
Future<void> executeShepherdCommand(List<String> arguments,
    {bool inShell = false}) async {
  if (arguments.isEmpty) return;

  final firstArg = arguments.first.toLowerCase();
  if (firstArg == 'shell') {
    await ShepherdShell.start();
    return;
  }

  // Commands that parse their own flags (so subcommand flags like --token,
  // --owner, --json are never rejected by the root ArgParser).
  if (firstArg == 'ai') {
    await runAiLauncher(arguments.skip(1).toList());
    return;
  }
  if (firstArg == 'mcp') {
    await McpCommand.execute(arguments.skip(1).toList());
    return;
  }
  if (firstArg == 'hub') {
    final code = await HubCommand.execute(arguments.skip(1).toList());
    if (code != 0) exitCode = code;
    return;
  }

  // `shepherd <command> --help` / `-h`; `flow` has its own help flag.
  if (arguments.length > 1 &&
      firstArg != 'flow' &&
      arguments.skip(1).any((a) => a == '--help' || a == '-h') &&
      DirectCommandsMenu.printCommandHelp(firstArg)) {
    return;
  }

  final parser = buildShepherdArgParser();

  try {
    final results = parser.parse(arguments);
    final command = results.command?.name;

    switch (command) {
      case 'shell':
        await ShepherdShell.start();
        break;
      case 'changelog':
        await _handleChangelogCommand();
        break;
      case 'flow':
        await runFlowCommand(arguments.skip(1).toList());
        break;
      case 'clean':
        await runCleanCommand(arguments.skip(1).toList());
        break;
      case 'deploy':
        await runDeployCommand(arguments.skip(1).toList());
        break;
      case 'init':
        await runInitCommand(arguments.skip(1).toList());
        break;
      case 'login':
        await runLoginCommand(arguments.skip(1).toList());
        break;
      case 'gitrecover':
        await runGitRecoverStepByStep();
        break;
      case 'auto-update':
        await runAutoUpdateCommand(arguments.skip(1).toList());
        break;
      case 'update':
        exitCode = await runUpdateCommand(arguments.skip(1).toList());
        break;
      case 'ai':
        await runAiLauncher(arguments.skip(1).toList());
        break;
      case 'lang':
        exitCode = runLangCommand(arguments.skip(1).toList());
        break;
      case 'pull':
        await runPullCommand(arguments.skip(1).toList());
        break;
      case 'mcp':
        await McpCommand.execute(arguments.skip(1).toList());
        break;
      case 'test':
        await _handleTestCommand(arguments.skip(1).toList());
        break;
      case 'version':
        print('Shepherd version: \u001b[32m$shepherdVersion\u001b[0m');
        break;
      case 'tag':
        await runTagCommand(arguments.skip(1).toList());
        break;
      case 'element':
        await _handleElementCommand(arguments.skip(1).toList());
        break;
      case 'story':
        await _handleStoryCommand(arguments.skip(1).toList());
        break;
      case 'task':
        await _handleTaskCommand(arguments.skip(1).toList());
        break;
      case 'help':
        _printAppropriateHelp();
        break;
      case 'about':
        DirectCommandsMenu.printShepherdAbout();
        break;
      default:
        if (arguments.isNotEmpty) {
          print('Unknown command: ${arguments.first}');
          print('');
        }
        _printAppropriateHelp();
    }
  } catch (e) {
    print('Error parsing arguments: $e');
    _printAppropriateHelp();
  }
}

/// Handle test command
Future<void> _handleTestCommand(List<String> arguments) async {
  await runTestCommand(arguments);
}

/// Handle changelog command
Future<void> _handleChangelogCommand() async {
  try {
    final service = ChangelogService();
    final cli = service.cli;

    // Prompt for base branch
    final baseBranch = await cli.promptBaseBranch();

    // Prompt for changelog type (update or change)
    final changelogType = await cli.promptChangelogType();

    final updatedPaths = await service.updateChangelog(
      baseBranch: baseBranch,
      changelogType: changelogType,
    );

    if (updatedPaths.isNotEmpty) {
      print('CHANGELOG.md successfully updated for:');
      for (final path in updatedPaths) {
        print('  - $path');
      }
    } else {
      print('No changes detected.');
    }
  } catch (e) {
    print('Error updating changelog: $e');
    exit(1);
  }
}

/// Step-by-step interface for gitrecover
Future<void> runGitRecoverStepByStep() async {
  print('\nShepherd GitRecover - Changelog Recovery by Date');
  String? baseBranch;
  String? sinceStr;
  String? untilStr;
  DateTime? since;
  DateTime? until;
  final dateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  while (baseBranch == null || baseBranch.trim().isEmpty) {
    stdout.write('Enter the reference branch (e.g., main, develop): ');
    baseBranch = stdin.readLineSync()?.trim();
    if (baseBranch == null || baseBranch.isEmpty) {
      print('Reference branch is required.');
    }
  }
  while (since == null) {
    stdout.write('Enter the start date (YYYY-MM-DD): ');
    sinceStr = stdin.readLineSync()?.trim();
    if (sinceStr != null && dateRegex.hasMatch(sinceStr)) {
      try {
        since = DateTime.parse(sinceStr);
      } catch (_) {
        print('Invalid date. Please try again.');
      }
    } else {
      print('Invalid format. Example: 2025-11-01');
    }
  }
  while (until == null) {
    stdout.write('Enter the end date (YYYY-MM-DD) [optional]: ');
    untilStr = stdin.readLineSync()?.trim();
    if (untilStr == null || untilStr.isEmpty) {
      break;
    }
    if (dateRegex.hasMatch(untilStr)) {
      try {
        until = DateTime.parse(untilStr);
      } catch (_) {
        print('Invalid date. Please try again.');
      }
    } else {
      print('Invalid format. Example: 2025-11-12');
    }
  }
  print('\nSummary:');
  print('  Reference branch: $baseBranch');
  print('  Start date: $sinceStr');
  print('  End date: ${untilStr ?? '-'}');

  // Fetch commits for summary
  final args = [
    'log',
    baseBranch,
    '--pretty=format:%H|%an|%aI|%s',
    '--no-merges',
    '--since=$sinceStr',
  ];
  if (untilStr != null && untilStr.isNotEmpty) {
    args.add('--until=$untilStr');
  }
  final result =
      await Process.run('git', args, workingDirectory: Directory.current.path);
  final lines = (result.stdout as String)
      .split('\n')
      .where((line) => line.trim().isNotEmpty)
      .toList();
  if (lines.isEmpty) {
    print('\nNo commits found for the specified date range.');
  } else {
    print('\nCommits found:');
    for (final line in lines) {
      final parts = line.split('|');
      if (parts.length >= 4) {
        print(
            '  - ${parts[0].substring(0, 7)} | ${parts[2].substring(0, 10)} | ${parts[1]} | ${parts[3]}');
      } else {
        print('  - $line');
      }
    }
  }
  stdout.write('\nDo you want to continue and generate the changelog? (y/n): ');
  final confirm = stdin.readLineSync()?.trim().toLowerCase();
  if (confirm != 's' &&
      confirm != 'sim' &&
      confirm != 'y' &&
      confirm != 'yes') {
    print('Operation cancelled.');
    return;
  }
  await runGitRecoverCommand(
    projectDir: Directory.current.path,
    since: since,
    until: until,
    baseBranch: baseBranch,
  );
}

/// Print help based on project's init mode
void _printAppropriateHelp() {
  final projectFile = File('.shepherd/project.yaml');
  if (projectFile.existsSync()) {
    try {
      final content = projectFile.readAsStringSync();
      final yaml = loadYaml(content);
      if (yaml is Map && yaml['init_mode'] == 'automation') {
        DirectCommandsMenu.printAutomationHelp();
        return;
      }
    } catch (e) {
      // If can't read mode, show full help
    }
  }
  DirectCommandsMenu.printShepherdHelp();
}

/// Handle story command
Future<void> _handleStoryCommand(List<String> arguments) async {
  if (arguments.isEmpty) {
    print('Usage: shepherd story <add|list> [args]');
    return;
  }
  final subCommand = arguments.first;
  final subArgs = arguments.skip(1).toList();
  switch (subCommand) {
    case 'add':
      await runAddStoryCommand(subArgs);
      break;
    case 'list':
      await runListStoriesCommand(subArgs);
      break;
    default:
      print('Unknown story subcommand: $subCommand');
  }
}

/// Handle task command
Future<void> _handleTaskCommand(List<String> arguments) async {
  if (arguments.isEmpty) {
    print('Usage: shepherd task <add|list> [args]');
    return;
  }
  final subCommand = arguments.first;
  final subArgs = arguments.skip(1).toList();
  switch (subCommand) {
    case 'add':
      await runAddTaskCommand(subArgs);
      break;
    case 'list':
      await runListTasksCommand(subArgs);
      break;
    default:
      print('Unknown task subcommand: $subCommand');
  }
}

/// Handle element command
Future<void> _handleElementCommand(List<String> arguments) async {
  if (arguments.isEmpty) {
    print('Usage: shepherd element <add|list> [args]');
    return;
  }
  final subCommand = arguments.first;
  final subArgs = arguments.skip(1).toList();
  switch (subCommand) {
    case 'add':
      await runAddElementCommand(subArgs);
      break;
    case 'list':
      await runListElementsCommand(subArgs);
      break;
    default:
      print('Unknown element subcommand: $subCommand');
  }
}
