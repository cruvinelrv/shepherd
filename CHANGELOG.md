## 0.18.0 - 2026-12-31
- `shepherd ai` / `marmelo`: the AI can use the MCP servers of `~/.shepherd` (Marmelo Hub, Agenda, Drive, Observer and others). A change is confirmed first (once, always or no); cancelling, deleting, reaching other people and running commands always ask. `/permissions` lists and revokes, `--no-tools` turns it off, `--hub-owner` keeps the Hub to one workspace owner. Needs AI engine 0.4.0, which the CLI now installs by itself.
- **`marmelo` command:** a short way to the agent, the same chat as `shepherd ai` under the name Marmelo (`marmelo login` and `marmelo mcp` too). `shepherd ai` is unchanged.
- **Chat commands:** `/mcp` (list or connect MCP servers), `/exit` and `/quit`.

## 0.17.1 - 2026-12-18

### AI Config Security, Persistence & Agent Loop Reliability
- **Preserve `telemetry`, model `slots`, and `rag_max_file_kb` in `ai_config.yaml`:** Modeled `telemetry` in `AiConfigEntity` / `AiConfigModel`, switched `shepherd ai config` and `--sync` to `copyWith(...)`, and updated `AiConfigService.save()` so editing a provider or syncing models no longer wipes `telemetry: false`, profile slots, or RAG limits.
- **Global AI config & hardened key handling:** Added `--global` (`-g`) to `shepherd ai config`, enforced `chmod 600` on saved `ai_config.yaml` files (POSIX), and masked API key terminal input (`stdin.echoMode = false`) across all providers including `opencode` and `local_ai`.
- **Updated model catalog & shell `engine` accuracy:** Refreshed fallback models (`claude-sonnet-5-5`, `gemini-4-carbon`, `gpt-6.3-astra`) and updated `ShepherdShell` `engine` to display the active profile's resolved model instead of hardcoded `gemini-2.5-pro`.
- **Agent execution stability:** Partitioned mixed `before` and `after` command proposals around file confirmations in `TerminalChat`, replaced unbounded output buffering in `CommandRunner` with a bounded `TailBuffer`, enabled `Utf8Decoder(allowMalformed: true)` in `CommandRunner` and `RpcClient`, and added 15s HTTP timeouts to `TelemetrySyncService`.

## 0.17.0 - 2026-12-18

### Marmelo Hub CLI & OAuth 2.1 for Marmelo MCP
- **OAuth 2.1 (PKCE + Auto-Refresh) in `shepherd mcp connect` / `shepherd hub connect`:** Connects directly to `https://mcp.marmelo.tech/mcp` via Dynamic Client Registration (`/oauth/register`) and loopback PKCE (`S256`) browser login with Marmelo SSO, storing `~/.shepherd/mcp.json` and `~/.shepherd/mcp_oauth.json` with `0600` permissions and automatically refreshing expired tokens on `401`. Also supports `--token mhub_...`, `MARMELO_MCP_TOKEN`, and `shepherd mcp disconnect`.
- **New `shepherd hub` command (backed by Marmelo MCP):** Full Marmelo Hub workflow directly from the CLI and interactive shell: `connect`, `disconnect`, `whoami`, `repos`, `info`, `create` (`--init-remote`), `prs`, `pr create`, `pr view`, `runs`, `run`, `logs`, `checks`, `workflows`, and `deploy-detect`.
- **Marmelo Hub in `shepherd deploy`, `shepherd config`, `shepherd flow`, and `shepherd init`:** Fixed `getRepoType()` and `shepherd config` to accept `repoType: hub`, added Marmelo Hub PR creation in `shepherd deploy`, expanded `GitRemoteHelper.parseHubRepo` to support `https://hub.marmelo.tech/...`, `https://marmelo.tech/...`, and SSH `git@hub.marmelo.tech:...`, and added `image` content block handling in `McpClientService`.

## 0.16.0 - 2026-11-24

### Marmelo MCP & Marmelo Hub Integration
- **Streamable HTTP & Auth Headers in `McpClientService`:** Added full MCP `initialize` / `notifications/initialized` handshake, `Mcp-Session-Id` tracking, SSE (`text/event-stream`) and JSON decoding, and custom `headers` (`Authorization: Bearer ...`) support.
- **`shepherd mcp connect`:** Connects `marmelo` (`https://mcp.marmelo.tech/mcp`) to `~/.shepherd/mcp.json` using the `shepherd login` session (minting a scoped `ai` token when available) or `--token`.
- **Marmelo Hub in `shepherd init` & `shepherd flow`:** Added `hub` (`hub.marmelo.tech`) repository detection, `--repo hub` / `--hub-owner` in `shepherd init` (creating repositories via `hub_create_repo`), and automatic Pull Request creation in `shepherd flow` via `hub_create_pull_request`.

## 0.15.4 - 2026-10-22

### Bug Fixes & Improvements
- **Microfrontends Manifest Discovery:** Fixed manifest resolution when running inside child microfrontends/subdirectories. Empty or placeholder `.shepherd/microfrontends.yaml` files in subdirectories are now bypassed, continuing up the directory tree to find the populated parent container manifest.
- **Strict Scope Isolation in `shepherd clean`:** Microfrontends manifest discovery is now prioritized exclusively over parent workspace manifests. Cleaning inside a microfrontend container now cleans only its registered microfrontends without erroneously traversing up to clean unrelated parent workspace projects.
- **Placeholder Tolerant Scanning:** Automatically skips empty scaffolded manifests (`microfrontends: []`) to ensure child packages inside multi-repo/monorepo setups resolve the container app manifest cleanly.

## 0.15.3 - 2026-10-22

### Bug Fixes
- **`shepherd clean` supports microfrontends again:** Restored full integration with `.shepherd/microfrontends.yaml`. When cleaning a project, Shepherd now resolves and cleans all registered microfrontends (as well as host container apps and workspaces), rather than only looking at `.shepherd/workspace.yaml`.
- **Targeted microfrontend cleaning:** `shepherd clean <name>` now matches registered microfrontends by name in addition to workspace projects and directory paths.
- **Combined discovery:** If both a workspace manifest (`.shepherd/workspace.yaml`) and microfrontends (`.shepherd/microfrontends.yaml`) exist, all unique projects and microfrontends are merged and cleaned without duplicates.

## 0.15.2 - 2026-10-14

### `/run` keeps what you asked for
- **`/run` hands the AI your request and the plan in writing**, with the rule to keep every name, platform and target. Before, it only said "carry out the plan above", and a small local model forgot the project's name (it wrote `MyApp` for `MarmeloSpace`) and the platform. What you type after `/run` (`/run now I need to run it`) is passed on too; it used to be dropped.
- **Notes under a command that leaves something out:** `flutter run` without `-d` (Flutter picks any connected phone, a physical one included) and `flutter create` without `--platforms` (it makes iOS, Android, web and the rest). A command with a note is asked about even in `auto`.
- **Edit a command before it runs:** answer `e` at the question and type the command to run instead (`flutter run -d chrome`).

### With engine 0.3.2
- The AI is told to name the target explicitly (`flutter create --platforms=web`, `flutter run -d chrome`), never to use a device the user did not name, and to use the names it was given (a Dart package name is the snake_case of `MarmeloSpace`: `marmelo_space`), also inside the code.

## 0.15.1 - 2026-10-14

### `/run` finds its way
- **The CLI makes sure the AI engine is new enough.** `/run` needs engine 0.3.1; an older engine is now replaced at once, not at the next look at the feed (which happened every 6 hours). That is why `flutter create` was never proposed after updating the CLI.
- **Ctrl+C stops a command and goes back to the chat.** A command that never ends, like `flutter run -d chrome` or a dev server, no longer holds the chat for 10 minutes: run it, look at the result, press Ctrl+C. Everything the command started is stopped with it, not only the shell. The AI is told it was stopped on purpose.
- **Files are found whatever the case of the marker** (`// FILE:`, `// File:`, `# File:`, `<!-- file: -->`), which small models mix up, so a good answer is not thrown away as "not in Shepherd's format".

### With engine 0.3.1
- **The search context no longer teaches the wrong file marker.** Each snippet started with `// File: path`, and models copied it instead of `// FILE: path`; the header is kept in the index but not shown to the model.
- **A new project starts with its create command.** The AI is told to run `flutter create <name>` (or the tool's equivalent) first and write only the files it changes, instead of writing `pubspec.yaml` and the boilerplate by hand with outdated versions, and to run the result (`flutter run -d chrome`).

## 0.15.0 - 2026-10-14

### Carry out the plan
- **`/run` (`/executar`, `/ejecutar`) in the AI chat** takes the plan the AI just gave and does it: the files (shown as a diff, you confirm, as before) **and the terminal commands**. `/run auto` does it in `auto` mode. The line above the prompt shows it.
- **Terminal commands, always your call.** A ```bash block of the answer (PowerShell on Windows) becomes a proposed command: the CLI shows it with the folder it will run in and asks `[y/N]` before running it. The AI engine never runs anything itself. In `auto` mode the commands that are not risky run without asking; **risky ones** (`rm`, `sudo`, `git reset --hard`, forced pushes, `curl … | sh`…) are shown in red and always asked.
- **The result goes back to the AI**: exit code and the end of the output, so it can go on or fix what failed (up to 3 times in a row). A command gets no input (a question it asks fails instead of hanging) and is stopped after 10 minutes.
- **In `plan` mode nothing is run**, as before. Without a terminal to ask you (a pipe), commands are listed and not run.
- Needs AI engine 0.3.0 (installed by `shepherd ai` itself).

## 0.14.5 - 2026-10-14

### One login for the whole computer
- **`shepherd login` now signs you in once, for every folder.** The login is saved in `~/.shepherd/session.yaml` (readable only by you) instead of in each folder's `.shepherd/`, so a new project or an empty folder no longer asks you to sign in again. A login a folder already has of its own (from older versions) keeps working and is updated by the next `shepherd login`.
- **Signing in creates nothing in the folder.** Only if the folder is already a workspace does `login` go on to link a project to it.
- The AI still needs a login, even with a local model.

### The start menu and the shell
- **The start menu never blocks the dev tools.** In a folder without a workspace you can: sign in and use your company's workspace (the login comes first on this path), start a new workspace (it offers to sign in first, and you can skip), **go on with just the dev tools** (`clean`, `changelog`, `flow`, `deploy` need no account and no workspace) or exit.
- **`ls`, `cat`, `git`… run in the system** instead of being sent to the AI as a question; `!<command>` runs anything else (`!rm -r build`). `help` lists this.
- **`shepherd login` printed `\n` as text**; fixed.
- **The AI is told what is on disk** (engine 0.2.2): the top level of the workspace, or that it is empty. Asked to "list my files" it no longer invents names taken from its own examples.

## 0.14.4 - 2026-10-14

### `shepherd init` is simple now
- **One standard workspace, a few questions with a default (Enter):** the workspace's name (the folder's name is suggested; a different name offers to create a new folder), your name and email (taken from `git config`), and where the code will live (`github`, `azure` or `later`). A GitHub user is asked only if you pick GitHub. The old roteiro of ten prompts (modes, an environment loop, domains, owners, microfrontends) is gone.
- **Trunk based development:** one environment, `PRD`, on `main` (or the branch of the repository the folder already is). Domain and owner are created for you.
- **No git repository is created in the workspace folder:** it only holds `.shepherd/`; git belongs to each project inside it. A `github.com` or Azure DevOps remote of the folder is detected and not asked again.
- **Without questions:** `shepherd init --yes --name <name> --user "First Last" --email <email> [--repo github|azure|later] [--github <user>]`. It refuses to overwrite a workspace that already exists.

### The start menu
- **"Continue without a workspace" is now "Exit":** nothing in the CLI works without `.shepherd/`.

## 0.14.3 - 2026-10-14

### Fixes
- **The shell no longer takes an old, empty `workspace.yaml` for a workspace.** Earlier versions wrote one named after the folder just by opening the shell there, and 0.14.2 kept reading it. An empty file named after its folder is now ignored, and your home folder is never a workspace (`~/.shepherd` holds the CLI's own settings). A workspace taken from the Union is marked in its file, so it always counts.
- **Text typed in the shell and sent to the AI works again.** It failed with "Could not find an option named --tier" since 0.14.0.
- **`shepherd clean` speaks your language** (English, Portuguese or Spanish); some of its messages were always English.

## 0.14.2 - 2026-10-13

### English is the default language
The CLI was speaking only Portuguese. It now speaks **English by default** and also **Brazilian Portuguese** and **Spanish**.
- **Pick the language** with `shepherd lang pt` (or `en`, `es`); `shepherd lang` shows the current one. The choice is saved in `~/.shepherd/settings.yaml`. `SHEPHERD_LANG` overrides it for one run. Without a choice, the language of your computer is used when it is Portuguese or Spanish, English otherwise.
- **Everything you read is translated**: the AI chat, `shepherd ai config` and the model picker, `update`, `mcp`, `clean`, the feature-toggle import/export, `init`, the interactive shell and the help.
- **The AI engine speaks your language too** (engine 0.2.1): file warnings, blocked files, login messages and search notes. What is sent to the model is now English, and the model still answers in your language.

### A workspace comes from the Union, not from the folder's name
- **No more workspace named after the folder.** Opening `shepherd` in a folder without `.shepherd/workspace.yaml` used to create one called after that folder. Now nothing is created, and the shell offers: **sign in and use your company's workspace** (read from the Shepherd Union and saved as `.shepherd/workspace.yaml`), **start a new project here**, or **continue without a workspace**. The banner says "none" instead of showing the folder's name.
- A folder that already is a workspace keeps working as before (its missing files are still filled in).

### Help
- **`shepherd help` is up to date** and translated: it describes the AI as it works now (`ai model`, `ai config`, `--plan`/`--auto`, `--projects`, `-f`, `--update-engine`) and lists `login`, `mcp` and `lang`.
- **`shepherd <command> --help` (or `-h`) works** for every command, including `shepherd ai --help`.
- `shepherd about` shows the real version and the new site, https://marmelo.tech.

### The chat
- **The /commands are shown above every prompt**, highlighted and with what each one does (`/plan`, `/auto`, `/fast`, `/model`, `/projects`, `/help`), in a shorter form on a narrow terminal.

### Fixes
- **A dropped download of the AI engine is tried again** (up to 3 attempts) instead of failing at the first hiccup.
- **A wrong or expired Gemini API key** is reported as an invalid key, no longer as raw JSON (engine 0.2.1).

### Installation
- **The install scripts (`install.sh`, `install.ps1`) speak English** and point to https://marmelo.tech. When GitHub's API cannot be reached they now take the latest release instead of a fixed old version (v0.11.2).
- **README troubleshooting:** after updating Dart, `Invalid kernel binary format version` is not a Shepherd error; pub rebuilds the installed copy (or run `dart pub global activate shepherd`). Homebrew and the standalone binary do not depend on your Dart version.

## 0.14.1 - 2026-10-13

### The chat shows what the engine now reports
- **The model's reasoning is shown apart**, dimmed and marked with 💭, before the answer (models such as DeepSeek-R1 think first). Only on a real terminal: a redirected output carries just the answer.
- **Old messages left out of the prompt are announced.** When a long conversation no longer fits the model's context window, the engine drops the oldest turns and the chat says how many.
- **A one-time notice about the usage report.** The engine reports usage numbers (provider, model, token counts, duration) to your company's Shepherd account; the notice says what is and is not sent (never prompts, answers, file names or code) and how to turn it off with `telemetry: false`. It appears once per computer, and not at all when the report is off.

### With engine 0.2.0 (installed or updated by `shepherd ai` itself; `shepherd ai --update-engine` asks now)
- **Prompts are planned to the model's context window.** The system prompt and the question always go, your instructions and the retrieved snippets get a bounded share and the conversation history takes the rest, newest turns first. A local server is asked for exactly that window, never more than the model supports. Set it per provider with `context_tokens` in `.shepherd/ai_config.yaml` (default 8192 for a local model, 16384 for a paid one).
- **The model's reasoning is kept out of the history and never read as a file to write.**
- **Better search by default.** With no `embedding_model` set for Ollama, EmbeddingGemma 2 (`embeddinggemma-2:270m`) is tried first and `nomic-embed-text` is the quiet fallback. On the files of this very project, the right file showed up among the top 3 results for 12 of 12 questions, against 5 of 12 before. A model you name yourself is never replaced.

## 0.14.0 - 2026-10-13

### Breaking: the AI no longer runs inside this package
`shepherd ai` is now a thin client of the **Shepherd AI engine**, a separate program. The CLI signs you in, installs the engine on first use and talks to it; everything else in this package is unchanged.

- **The engine is installed and updated for you.** On first use `shepherd ai` downloads it into `~/.shepherd/bin` from a feed signed by Shepherd: the Ed25519 signature of the feed and the SHA-256 of the package are both checked, and nothing is installed if either does not match. A broken or offline feed never replaces a working engine. `shepherd ai --update-engine` looks for a new version now, `shepherd ai --engine-path` shows where it is, and `SHEPHERD_AI_ENGINE` points to an engine binary to use as it is.
- **A login is required for the AI, even with a local model** (`shepherd login`). The engine checks the session about once a day and keeps working for up to 7 days without a connection.
- **Without the engine the classic commands work as before**: `clean`, `changelog`, `deploy`, `flow`, `init`, `login`, `mcp`, `update` and the rest.
- **Your code stays on your machine.** With a local model or your own API key, the only network traffic is to the provider you chose, plus the login check. The engine reports usage numbers (provider, model, token counts, duration) to your company's Shepherd account; prompts, answers, file names and code are never sent. Turn it off with `telemetry: false` in `.shepherd/ai_config.yaml`.

**Removed from this package:** the in-process AI (sessions, the workspace search and its vector index, embeddings, the company Wiki and `SHEPHERD.md`/skills/specs context, file proposals and diffs), the `shepherd ai --jsonl` machine protocol, `shepherd ai index`, the old usage telemetry, the Shepherd Platform gateway client and the MCP bridge of the chat. `shepherd mcp` stays. A program that used `shepherd ai --jsonl` has to run the engine directly (its protocol is JSON-RPC 2.0 over stdin/stdout).

### The chat
- Streaming answers, progress lines (indexing, waiting for the model), a colored diff before a file is written in `fast` mode, and `/plan`, `/auto`, `/fast`, `/model`, `/projects a,b` and `/help` inside the chat. `Ctrl+C` stops only the answer.
- `--projects`, `--plan`, `--auto`, `--rag/--no-rag`, `-f file`, `-m model` and `-p provider` keep working.

### Models
- **A numbered model list for OpenAI, Anthropic and Gemini** in `/model` and `shepherd ai model`, read from the provider's API with your key (newest first), instead of typing the model name. Typing a name still works.
- **The default Gemini model is now `gemini-3.8-flash`**: Google no longer serves `gemini-2.5-flash` to new accounts. When a provider says a model is gone, the CLI points you to `/model`.

### Fixes
- `shepherd ai` now reads its own options, so `--engine-path` and `--update-engine` are accepted.

## 0.13.6 - 2026-10-13

### Fix: `auto` mode no longer silently ignores what the model proposes
In `auto` mode (and `fast`), a model that did not follow the `// FILE: path` format used to leave the user with nothing: no change, no message, as if the request had been ignored. Smaller local models such as `gemma3:12b` do this often, typically by answering with a unified diff (```` ```diff ````) instead of whole files. This release makes that case visible and, when it is safe, works.

- **Unified diffs are now understood.** A ```` ```diff ```` block is applied only when it matches the real file: every context and removed line must exist in the file exactly (trailing whitespace aside). Line numbers in the `@@` header are only a hint, because models invent them; a match that is ambiguous is refused. `--- /dev/null` creates a file; a diff that deletes a file is never applied. If a `// FILE:` block and a diff target the same file, the `// FILE:` block wins.
- **No more silent failures.** When a diff cannot be applied (the file does not exist, or the model's context does not match its real content) Shepherd now says so: `⚠️ Alteração em <arquivo> descartada: ...`. When the answer carries code but nothing in the `// FILE:` format, it warns that nothing was changed and suggests rephrasing, the `deep` tier or a larger model. Nothing is written for a discarded change.
- **`--jsonl`**: new `format_warning` event (`message`) with the same notices, so a host app can show them. Documented in `doc/ai-jsonl-protocol.md`. Hosts that do not know the event can ignore it.
- **Prompts**: the `auto` mode and `--jsonl` prompts now ask for the whole file, never a diff, and for one block per new file when creating folders or files.

## 0.13.5 - 2026-10-13

### Auto mode no longer writes the prompt's placeholder into files
- **Fixed**: the `auto` mode prompt showed the model a template block whose body was the literal line `conteúdo completo do arquivo`. Smaller local models (e.g. `gemma3:12b`) echoed it back, and Shepherd wrote that sentence into the files while reporting success, leaving them with only that text.
- **Concrete example**: the prompts in `auto` mode and in `--jsonl` sessions now show a real example block instead of a placeholder, and tell the model to always write the real, complete code.
- **Placeholder guard**: blocks that are empty or contain only a placeholder (`conteúdo completo do arquivo`, `your code here`, `...`) are discarded and never overwrite a file.

## 0.13.4 - 2026-10-03

### Documentation
- Updated Shepherd version reference in READMEs (pt-BR, en, es).

## 0.13.3 - 2026-10-03

### The company Wiki in the RAG, and no more invented specs
- **Wiki indexed**: Markdown pages in `.shepherd/wiki/` (the local copy Shepherd Studio keeps of the company Wiki) are indexed as a project named `Wiki`, although `.shepherd` is a hidden folder. The Wiki is searchable whatever projects are selected, and its chunks are dropped at the next sync when the folder is gone (e.g. the account signed out).
- **Untouched scaffold files are no longer sent to the model**: `shepherd init` writes `.shepherd/specs.yaml` with `architecture: "DDD"` and empty lists. The model was told this was the project's specification and repeated it as fact. Files that still hold only the template (the specs block above, `skills: []`, `domains: []`, `environments: []`, comments) are left out of the AI context; as soon as a value is changed or added they are sent again.

## 0.13.2 - 2026-10-02

### Host-app fixes: project scope, liveness, auto mode and user knowledge files
- **A project selection never widens the RAG search**: with projects selected, only those are searched, even if they are not registered in `workspace.yaml`.
- **Project-relative file paths**: with one project selected, a path the model writes as `lib/main.dart` lands inside that project; a path into another existing folder is blocked with a `file_blocked` reason instead of being silently dropped.
- **Sign of life**: `status` events (`phase`, `idle_seconds`) every few seconds while a turn runs (indexing, searching, waiting for the model, writing), so a host can tell a slow model from a stuck engine. `cancel` now takes effect immediately instead of after the model's next chunk.
- **`set_mode`** is acknowledged with `mode_changed` (or `bad_request`).
- **`auto` mode** writes proposed files right away: a `file_proposal` followed by its `file_result`, no `confirm` needed. `fast` still waits for approval; `plan` proposes nothing.
- **Instructions, skills and specs as Markdown**, same shape as CLAUDE.md and Claude skills: `.shepherd/SHEPHERD.md`, `.shepherd/skills/<name>/SKILL.md` (`name` and `description` header) and `.shepherd/specs/<name>.md`, at the workspace root and in each project folder. They are added to the AI's context for the selected projects (all projects when none is selected), up to a size cap.

## 0.13.1 - 2026-10-02

### `shepherd update` and a fixed release package
- **`shepherd update [--check] [--yes]`**: checks for a newer version and shows the right command for how this copy was installed — `brew update && brew upgrade shepherd_cli` (Homebrew), `dart pub global activate shepherd` (pub.dev) or the install script. It runs the command itself only for Homebrew and pub.dev installs, after confirmation (`--yes` skips the question; `--check` never runs anything); a piped installer is shown, never executed. A copy bundled in Shepherd Studio or run from a checkout gets guidance instead of a command. Homebrew and script installs follow the GitHub release, pub.dev installs follow pub.dev.
- **Install detection** looks at the script when running on the Dart VM, so a Dart SDK from Homebrew no longer makes a pub.dev install look like a Homebrew one.
- **`version`, `help` and `update` no longer create `.shepherd/`** in the current folder (every other command and the shell still do).
- **Release archives** now ship the executable only in `bin/` (macOS, Linux, Windows). The copy at the archive root loaded its native SQLite from the wrong place, so RAG was unavailable when it was run (the Homebrew formula already links `bin/shepherd`). The release workflow also smoke-tests the package: no root executable, and `shepherd ai index` must be able to create the vector database.
- The previously unused update-check code now uses the same detection and the real version instead of a hard-coded `0.7.3`, and no longer treats a newer local build as an update.

## 0.13.0 - 2026-10-02

### Machine Protocol (`--jsonl`), Project Scope and RAG for Host Apps
- **`shepherd ai --jsonl`**: a long-lived conversation driven over stdin/stdout, one JSON object per line, so a host app (Shepherd Studio's Vibe Mode) can use the CLI without parsing terminal output. Requests: `user_message`, `confirm`, `cancel`, `set_model`, `set_mode`, `set_projects`, `shutdown`. Events: `ready`, `text_delta`, `reasoning_delta`, `file_started`, `file_proposal`, `file_blocked`, `file_result`, `rag_context`, `index_progress`, `index_done`, `usage`, `done`, `error`. Human-readable output goes to stderr. See `doc/ai-jsonl-protocol.md`.
- **Files are proposed, never written** until a `confirm` request approves them. Paths outside the workspace, or outside the selected projects, are blocked.
- **`--projects a,b`**: restricts the context and the files the model may change to those project folders (empty = whole workspace); changeable mid-conversation with `set_projects`, keeping the history.
- **RAG in the `--jsonl` session** (on by default there, `--no-rag` to disable): background indexing, relevant snippets added to every question, files the AI writes are re-indexed, per project through `.shepherd/workspace.yaml`. The embedding backend is probed once and recorded next to the index: an index built by another backend is rebuilt, and a chunk that would be embedded by a fallback backend mid-run is skipped instead of stored, so vector spaces are never mixed.
- **RAG indexes more files**: `.txt .rst .csv .tsv .xml .toml .ini .cfg .properties .graphql .proto`, `.htm .scss .sass .less .vue .svelte .astro`, `.php .rb .java .kts .gradle .c .h .cpp .hpp .cs .lua .r .bash .zsh .ps1 .bat`. Still skipped: `.env`/secrets, binaries, `.svg`, logs, hidden/build directories, `.lock`.
- **Configurable size cap** for indexed files (default 256 KB): `rag_max_file_kb` in `ai_config.yaml` or `SHEPHERD_RAG_MAX_FILE_KB` (wins). Invalid values fall back instead of breaking indexing.
- **Behaviour change**: `package-lock.json`, `npm-shrinkwrap.json` and `pnpm-lock.yaml` are no longer indexed (they were picked up as plain `.json`).
- **Internal**: provider/model resolution, workspace-context reading and prompt fragments moved out of `ai_command.dart` into `ai_settings_resolver.dart` and `ai_prompt_builder.dart`; tests now run one suite at a time (`dart_test.yaml`) because some `chdir` into temp workspaces.

## 0.12.24 - 2026-10-01

### Interactive AI Modes (/plan, /auto, /fast) and Tier Switching
- **Interactive Execution Modes in `shepherd ai`**:
  - `/plan [tarefa]`: Switches session to PLAN mode. Injects software architect directives instructing the LLM to analyze the workspace, identify exact affected files, evaluate dependencies, and produce a step-by-step implementation plan without modifying files yet.
  - `/auto [tarefa]`: Switches session to AUTO mode. Instructs the model to generate full file patches (`// FILE: path`) and automatically applies them safely to the project workspace.
  - `/fast [tarefa]`: Switches session back to FAST direct mode for quick, concise answers.
  - `/mode <fast|plan|auto>`: Inspects or defines the active execution mode.
- **Interactive Reasoning Tier Control**:
  - `/tier <fast|deep>`: Toggles between quick responses (`fast`) and deep reasoning (`deep`) with architectural edge-case scrutiny.
- **Dynamic Prompt & Workspace Preamble**:
  - Added project directory preamble so local and remote models know their execution context, local RAG indexing, and MCP tool capabilities.
  - Interactive input prompt now reflects active mode (e.g. `[plan] > `, `[auto] > `, `[fast] > `) with live status in the telemetry footer.

## 0.12.23 - 2026-10-01

### AI Telemetry, MCP Tool Execution & Reasoning Stream
- **Telemetry & Metrics Alignment**:
  - Extended AI telemetry events with `profile`, `isEstimated` indicator (for local heuristic token calculations), and `toolCallsCount`.
  - Added native `mcp_tool_call` telemetry events reporting tool usage, server identity, and execution status to Shepherd backend dashboard.
- **MCP Tool Integration**:
  - Added `AiMcpIntegrationService`, `AiMcpToolCallEntity`, and `AiMcpToolCallModel` to execute and track Model Context Protocol tools within interactive AI workflows.
- **Reasoning Stream Parsing**:
  - Added `AiReasoningStreamTransformer`, `AiReasoningChunkEntity`, and `AiReasoningChunkModel` for transparently capturing `<think>` reasoning blocks from modern reasoning models.
- **Context Budget & Vector Store**:
  - Added `AiContextBudgetService` to supervise prompt context limits.
  - Enhanced vector chunk deduplication using SHA256 hashes in `AiVectorDatabase`.

## 0.12.22 - 2026-09-30

### Dynamic Ollama Model Discovery & Multi-Model Selection
- **Automatic Ollama Model Auto-Discovery**:
  - The model switcher (`/model` and `shepherd ai model`) now queries the local Ollama instance (`/api/tags`) and automatically displays all models downloaded and installed locally (e.g. `qwen2.5-coder:7b`, `llama3.1`, `deepseek-r1:8b`, `codellama`, etc.) as numbered selectable options.
  - When Ollama is offline, gracefully falls back to cached/known models without blocking.
- **Direct Model Selection Syntax**:
  - Developers can type any Ollama model name directly in the prompt or command (e.g. `/model qwen2.5-coder:7b`, `/model ollama deepseek-r1`, or `shepherd ai model ollama <modelo>`).
  - Added persistence: newly selected models are dynamically registered in `known_models` in `.shepherd/ai_config.yaml`.
- **Improved Connection Error Guidance**:
  - Friendly actionable diagnostics when Ollama is offline or `Connection refused` occurs, advising developers to start `ollama serve` or switch models with `/model` or `medium`.

## 0.12.21 - 2026-09-30

### Interactive Shell Navigation (`cd`, `pwd`, `workspace`) & Smart Project Clean
- **Built-in Shell Navigation (`cd`, `pwd`)**:
  - Added native `cd` and `pwd` commands inside `shepherd shell` (REPL) to navigate directories without exiting the session.
  - Supports `~` home expansion, relative paths, `..`, `-` (previous directory), and absolute paths.
  - Automatically jumps to registered workspace projects by name: typing `cd <nome_do_projeto>` navigates straight to the project folder.
  - Automatically jumps to workspace root via `cd workspace`, `cd ws`, or `cd root`.
  - Re-evaluates workspace manifest and project context dynamically upon changing directories, updating the prompt and session in real time.
- **Workspace Project Listing (`workspace` / `ws`)**:
  - Lists all registered projects in `.shepherd/workspace.yaml` with their categories, paths, and indicator for the currently active project.
- **Smart Target Resolution in `shepherd clean`**:
  - `shepherd clean <alvo>` can now target a specific project by name, matching registered projects in `workspace.yaml` or any subpath.
  - Uses `manifest.rootDir` to accurately resolve project paths even when invoked from a nested subdirectory.

## 0.12.20 - 2026-09-30

### Resilient Safe Workspace Scanning in `shepherd clean`
- **Safe Directory Traversal & Permission Guard**:
  - Replaced unshielded recursive directory streams with a safe breadth-first scanner in `clean_command.dart`.
  - Automatically catches and silently skips `PathAccessException` / `FileSystemException` on macOS/Linux protected folders (e.g. `Photos Library.photoslibrary`, `Library`, etc.).
- **System and Media Directory Exclusions**:
  - Excluded OS system and media directories (`Pictures`, `Movies`, `Music`, `Library`, `Applications`, `System`, `.Trash`, `.cache`).
  - Added home directory (`~`) safeguard: prevents runaway scans across user disks if executed from the home directory root.
- **Smart Dart vs Flutter Detection**:
  - Differentiates pure Dart packages from Flutter projects, executing `dart pub get` for Dart and `flutter clean` + `flutter pub get` for Flutter.

## 0.12.19 - 2026-09-30

### Shepherd Shell Slash Command Interception & Dynamic Model Switching
- **Universal Slash Command Interception in `shepherd shell`**:
  - The Shepherd Shell REPL (`shepherd shell`) now intercepts commands starting with `/` (such as `/model`, `/modelo`, `/change-model`, `/help`, `/clear`, `/exit`, `/index`), preventing them from being mistakenly forwarded as natural language prompts to the LLM.
- **Dynamic Model Switching from REPL**:
  - Running `/model` or `model` in the shell opens the interactive model selection menu.
  - Running `/model <provedor_ou_modelo>` (e.g. `/model sonnet 5`, `/model chat_gpt`, `/model ollama`) immediately updates the active model and synchronizes the session state in real time.

## 0.12.18 - 2026-09-30

### Smart Model Alias Normalization & Provider-Level Default Persistence
- **Precise Model Name Normalization**:
  - Implemented `_normalizeModelName` to cleanly decouple provider aliases from specific model identifiers.
  - Commands like `shepherd ai model sonnet 5`, `shepherd ai model "sonnet 5"`, `sonnet-5`, and `sonnet 4.6` instantly resolve to `claude-sonnet-5` and `claude-sonnet-4-6`.
- **Automatic Provider-Level Default Model Persistence**:
  - When switching models via `shepherd ai model <modelo>` or interactive `/model`, Shepherd now updates both `active_model` and the provider's `default_model` in `.shepherd/ai_config.yaml`.
  - Future switches to that provider (e.g. `shepherd ai model claude`) automatically recall the user's latest chosen model for that provider.

## 0.12.17 - 2026-09-30

### Anthropic Claude Sonnet 5 Upgrade & Flexible Aliases
- **Claude Sonnet 5 by Default**:
  - Upgraded the primary Anthropic default model from legacy versions to **`claude-sonnet-5`**.
  - Added support for the Anthropic 4.6 family, including `claude-sonnet-4-6` and `claude-opus-4-6` in `AiModelCatalogService`.
- **Extended Sonnet Aliases & Prefix Resolution**:
  - Dynamic inference now recognizes `sonnet*` prefixes directly (e.g., `sonnet 5`, `sonnet-5`, `sonnet 4.6`, `sonnet-4.6`, `claude-5`, `claude 5`).
  - Typing `shepherd ai model sonnet 5` or `shepherd ai model claude` automatically points to `claude-sonnet-5`.

## 0.12.16 - 2026-09-30

### Provider-Agnostic Dynamic Model Switching & Neutral Provider Resolution
- **Universal Model Switching Subcommands (`shepherd ai model` / `modelo` / `change-model`)**:
  - Direct switching between models and providers from the command line: `shepherd ai model [nome_ou_provedor]`.
  - Interactive selection menu when executed without arguments: lists all configured providers with current active indicator (★).
- **Interactive Chat Dynamic Switching (`/model` / `/modelo`)**:
  - Instant in-session model switching during `shepherd ai` interactive chat without restarting the session.
- **Provider Neutrality & Parity**:
  - Completely balanced, provider-agnostic architecture giving equal treatment to Google Gemini, OpenAI (ChatGPT), Anthropic (Claude), and Ollama/LocalAI.
  - Symmetric menu rendering: 1 balanced slot per configured provider reflecting the user's specific configured model and credentials from `.shepherd/ai_config.yaml`.
  - Rich alias matching: `chat_gpt`, `chatgpt`, `openai`, `claude`, `anthropic`, `gemini`, `google`, `ollama`, `local`.
  - Dynamic model prefix inference without biased fallbacks: correctly routes `gpt-*`, `o1-*`, `o3-*`, `claude-*`, `gemini-*`, `llama*`, `deepseek*`, etc.
- **Balanced Adaptive RAG Policy**:
  - Local models (`ollama`, `local_ai`): RAG active by default ($0 cost, 100% private codebase retrieval).
  - Cloud paid models (`openai`, `anthropic`, `gemini`): RAG disabled by default to safeguard API token consumption, easily enabled via `--rag` or `/rag on`.
- **Model State Management**:
  - Implemented `copyWith` on `AiConfigModel` for clean, immutable persistence to `.shepherd/ai_config.yaml`.

## 0.12.15 - 2026-09-30

### Adaptive Smart RAG & Multi-Language Cost-Saving Optimization
- **Local-First Adaptive RAG Architecture**:
  - RAG vector context injection is now **active by default for local models** (`ollama`, `local_ai`, `--local`), providing unlimited, 100% private, and zero-cost codebase retrieval.
  - Automatically **disabled by default for remote/paid cloud providers** (Google Gemini, OpenAI, Anthropic) to prevent accidental and excessive API token consumption.
- **Explicit Opt-in / Opt-out Flags (`--rag` / `--no-rag`)**:
  - Developers can pass `--rag` to enable vector context on cloud models, or `--no-rag` to completely disable it for any provider.
- **Trilingual Friendly Tips (PT / EN / ES)**:
  - Clear, actionable tips displayed when executing cloud queries without `--rag`, informing users that local models offer free RAG by default.
  - Handled cleanly via `AiI18nHelper` (`ragCloudTip`, `ragIndexTip`, `ragStatusLabel`).
- **Interactive Chat Slash Commands**:
  - In `shepherd ai` interactive chat, users can now toggle RAG in real time with `/rag on`, `/rag off`, or check current status with `/rag`.
  - Header displays exact status label: `RAG: Local (Active / Free)`, `RAG: Cloud (Active via --rag)`, or `RAG: Disabled (use --rag)`.

## 0.12.14 - 2026-09-27

### Azure DevOps (Azure Connect) & GitHub Dual Remote Integration
- **GitRemoteHelper & Auto-Detection**: Added robust parser in `git_remote_utils.dart` that automatically detects whether the active repository is hosted on Azure DevOps (`dev.azure.com`, `visualstudio.com`, `ssh.dev.azure.com`) or GitHub (`github.com`), extracting organization, project, repository name, and web base URLs.
- **Clean Architecture Models**: Introduced `GitRemoteRepoEntity` and `GitRemoteRepoModel` adhering to Domain-Driven Design patterns.
- **Workspace Configuration Alignment**: Enhanced `config_utils.dart` to read `repoType` and `pullRequestEnabled` from `.shepherd/config.yaml`, ensuring 100% interoperability with Shepherd Studio Engine workspace configurations.
- **Multi-Platform PR Creation in Shepherd Flow**:
  - **Azure DevOps REST API**: Automatic Pull Request creation using Azure DevOps REST API v7.1 when `AZURE_DEVOPS_EXT_PAT` or `AZURE_TOKEN` environment variables are configured.
  - **Azure CLI Support**: Seamlessly falls back to `az repos pr create` if the Azure CLI is installed.
  - **Interactive Fallback**: Directly opens the Azure DevOps `/pullrequestcreate` web URL if CLI or tokens are not available.
  - **GitHub Continuity**: Full backward compatibility with `gh pr create` and GitHub web comparison URLs.
- **Deploy Menu Overhaul**: Updated `deploy_menu.dart` to recognize Azure DevOps repositories and dynamically tailor release and PR options.

## 0.12.13 - 2026-09-27

### Shepherd Flow Interactive Menu Integration & Direct Release Support
- **Main Menu Integration**: Added option `[F] Shepherd Flow (TBD Release Automation) 🚀` to the main interactive menu (`general_menu.dart`), making the Trunk-Based Development release flow accessible with a single keystroke.
- **Deploy Menu Overhaul**: Promoted `shepherd flow` to option `1. 🚀 Execute Automated Release Flow` in `deploy_menu.dart`, seamlessly connecting the automated pipeline with manual changelog and PR management options.
- **Direct Release & Auto-Tagging (`--no-pr`)**: Enhanced `runFlowCommand` when Pull Requests are skipped (`--no-pr`), automatically offering to merge the release branch into the principal branch and create/push the git tag `vX.Y.Z` immediately.
- **Automatic `lib/src/version.dart` Sync**: `_updateAppVersion` now automatically detects and updates Dart version constant files in sync with `pubspec.yaml`, eliminating version drift in Dart packages.

## 0.12.12 - 2026-09-27

### Local SQLite Vector Store & Semantic RAG Indexer
- **Decentralized Local Vector Database**: Implemented a 100% local, private vector database stored in `.shepherd/vectors/embeddings.db` powered by `sqflite_common_ffi`. Excluded from git repositories via `.shepherd/.gitignore`.
- **Trilingual Indexing Commands (`shepherd ai index` / `indexar`)**:
  - Full multilingual support in English, Portuguese, and Spanish: `shepherd ai index` / `shepherd ai indexar`.
  - Flags for complete control: `--force` / `--forcar` / `--forzar`, `--status` / `--estado`, `--clear` / `--limpar` / `--limpiar`, and `--project` / `--projeto`.
  - Incremental indexing: skips unchanged files in milliseconds using modification timestamps.
- **Hybrid Embedding Engine (`AiEmbeddingService`)**:
  - Supports deep neural embeddings via Ollama/LAN AI (`nomic-embed-text`), Google Gemini (`text-embedding-004`), and OpenAI (`text-embedding-3-small`).
  - Built-in zero-latency local dense vectorizer (128 dimensions, L2-normalized) for 100% offline indexing and search without external services.
- **Smart Workspace Scanner & Overlapping Chunking**:
  - Automatic detection of multi-repo workspaces (`.shepherd/workspace.yaml`) or standalone project directories.
  - Chunks code with line overlap to preserve function/class context.
- **Automatic RAG Integration in AI Invocations**:
  - Prompts in `shepherd ai` automatically query the local vector store and attach the most relevant code chunks.
  - Interactive Shell REPL (`ShepherdShell`) includes vector retrieval per message and direct `/index` slash command.
  - Inference footers display exact vector chunk count: `RAG: local-vector (N chunks)`.

## 0.12.11 - 2026-09-27

### Localized Shell Welcome Banner & Local/LAN AI Session Resolution
- **Localized Shell Welcome Banner**: Automatically renders welcome status, offline tool notices, and help guidance in the developer's language (EN / PT / ES) based on `AiI18nHelper.detectSystemLanguage()`.
- **Local/LAN AI Session Resolution Fix**: Updated `ShellSessionModel.loadFromWorkspace()` to detect configured local AI engines (Ollama, local_ai, LAN servers) even when `apiKey` is empty, properly showing active provider, model, and local status in the shell banner.

## 0.12.10 - 2026-09-27

### Multilingual 3-Profile AI System (EN / PT / ES) & Guided LAN Setup
- **Multilingual Command & Flag Support**: Full polyglot recognition across English, Portuguese, and Spanish simultaneously:
  - **Advanced Model Profile**: `--advanced` (EN), `--avancado` (PT), `--avanzado` (ES), or `--deep`.
  - **Medium Model Profile**: `--medium` (EN), `--medio` (PT / ES), or `--fast`.
  - **Local Zero-Cost Profile**: `--local` (EN / PT / ES).
- **Shepherd Shell Trilingual Commands**: Direct slash commands `/advanced`, `/avancado`, `/avanzado`, `/medium`, `/medio`, `/local`, and `/help`, `/ajuda`, `/ayuda` in interactive chat.
- **Dedicated Profile Slots (`AiModelSlotEntity` & `AiModelSlotModel`)**: Configurable in `.shepherd/ai_config.yaml` to bind preferred engines to Advanced, Medium, and Local profiles, with easy switching of the active default.
- **Frictionless Local vs. LAN Setup**: Interactive guided configuration in `shepherd ai config` prompts whether local AI runs on `[1] This machine (localhost)` (instant zero-URL connection) or `[2] Another machine on LAN (IP address)`.

## 0.12.9 - 2026-09-27

### Universal Local & LAN AI Server Support (LM Studio, vLLM, Jan, LocalAI, Ollama)
- **Support for Any AI Software on Local Network**: Introduced first-class support for any self-hosted or LAN-accessible AI server (`local_ai`), including LM Studio, vLLM, Jan, LocalAI, llama.cpp, and Text Generation WebUI via standard OpenAI-compatible endpoints (`/v1/chat/completions` and `/v1/models`).
- **Smart LAN Subnet & Zero-Cost Detection**: Automatically detects LAN and loopback addresses (`localhost`, `127.0.0.1`, `0.0.0.0`, `192.168.x.x`, `10.x.x.x`, `172.16-31.x.x`, `*.local`), treating any connected local machine as zero cost:
  - Terminal markers display `[Local / Gratuito]`.
  - Shepherd Union governance telemetry reports `providerCategory: "local"`.
  - API keys are made optional for local endpoints (no mandatory tokens or cloud accounts required).
- **Interactive Multi-Provider Configuration**: Added `[5] Servidor Local / Rede Local` to `shepherd ai config` with custom base URL prompts, optional key input, and instant model catalog queries (`/models`) over the local network.

## 0.12.8 - 2026-09-27

### Asynchronous AI Telemetry to Union & Remote LAN Ollama Support
- **Union AI Telemetry Integration (`sendAITelemetry`)**: Ships non-intrusive, privacy-preserving governance telemetry (`llm_call` and `memory_op` for RAG) directly to Shepherd Union / BFF in the background without exposing user prompts or code.
- **Local Network / LAN Ollama Support**: Ollama configuration now fully supports remote LAN IP addresses, hostnames, and custom ports (e.g. `http://192.168.1.50:11434`, `my-gpu.local:11434`), as well as automatic fallback to `OLLAMA_HOST` / `OLLAMA_BASE_URL` environment variables.

## 0.12.7 - 2026-09-27

### Token Telemetry & Local Free vs. Paid API Classification
- **Token Economy Marker**: Implemented real-time token tracking in inference footers, mirroring Shepherd Studio Engine / `shepherd_intelligence`.
- **Transparent Usage Classification**: Distinguishes between local free tokens (e.g. Ollama daemon, marked as `[Local / Gratuito]`) and cloud billing tokens (e.g. Gemini, OpenAI, Claude, marked as `[API / Pago]`).
- **Prompt + Completion Breakdown**: Displays exact prompt (`p`) and completion (`c`) token counts (e.g., `Tokens: 193 [158p+35c] (API / Pago)`).

## 0.12.6 - 2026-09-27

### Local RAG Usage Status & Visual Markers
- **Transparent Context/RAG Status**: Added dynamic RAG usage indicators to LLM response footers, showing exactly when local project files and workspace context are utilized (`RAG: Local (Workspace)` or `RAG: Local (X arqs)`).
- **Shepherd Shell RAG Integration**: Added RAG status badges to the Shepherd Shell welcome box, interactive prompt headers, and `status` command.

## 0.12.5 - 2026-09-27

### Multi-Model BYOK Architecture & Dynamic Model Sync
- **Direct Multi-Provider Inference**: Re-architected `shepherd ai` to talk directly from the developer's machine to the configured AI provider (Google Gemini, OpenAI, Anthropic Claude, or local Ollama). Eliminates central proxy latency, network errors, and cross-tenant billing risks.
- **Simultaneous Multi-Model Configuration**: Developers can now configure and store API keys and endpoints for multiple providers at the same time in `.shepherd/ai_config.yaml` or global `~/.shepherd/ai_config.yaml`, easily choosing or switching active models without losing other keys.
- **Dynamic Online Model Sync**: Interactive model selector in `shepherd ai config` fetches up-to-date models directly from provider APIs (Gemini, OpenAI, Anthropic, and local Ollama daemon) with quick selection numbers.
- **Persistent Manual Model Addition**: Custom or newly released models can be added manually on the fly and are immediately saved into the persistent local catalog.

## 0.12.4 - 2026-09-27

### Shepherd Platform AI Gateway Route Standardization
- **Unified AI Gateway Host**: Standardized `ShepherdPlatformAiService` gateway URL to point directly to `union.shepherdplatform.com` (`union-uat.shepherdplatform.com` for UAT), eliminating the requirement for a separate `ai.shepherdplatform.com` subdomain.

## 0.12.3 - 2026-09-26

### Fix Environment Syncing with Shepherd Union
- **Robust Environment Parsing**: Fixed a bug where `.shepherd/environments.yaml` with `environments: []` or nested structures mistakenly sent `environments` as an environment name, causing a 404 `Global environment not registered: environments` error during project linking and sync.
- **Safe Fallback**: Added `parseLocalEnvironments` supporting both flat mappings (`dev: develop`) and structured lists/maps, properly filtering out invalid or placeholder names.

## 0.12.2 - 2026-09-26

### Shell UX Polish & Banner Border Alignment
- **Workspace-Centric Display**: Removed redundant `Projeto` display from the REPL welcome banner and status view; now prominently showcases the active Workspace name.
- **Pixel-Perfect Banner Borders**: Solved terminal border overflow by implementing unicode-aware display width calculation (`_visualWidth`) for emojis and wide glyphs with dynamic padding.
- **Removed Startup Update Notification**: Eliminated intrusive and conflicting "Update available" startup banner.

## 0.12.1 - 2026-09-26

### Shepherd Tag Unification & Test Generation Refactor
- **Shepherd Tag Standardization**: Replaced all legacy Maestro references with Shepherd Tag across CLI commands, help documentation, and automated flow generation.
- **Normalized Flow Directory**: Automated test flows generated by `shepherd test gen` are now placed in `.shepherd/flows/`.
- **CI / Distribution Build Fixes**: Cleaned release packaging rules and resolved package exclusions in `.pubignore` and `.gitignore`.

## 0.12.0 - 2026-09-26

### MCP (Model Context Protocol) Native Client Integration
- **Shepherd Studio & Intelligence Interoperability**: Full compatibility with Shepherd Studio Engine (`pkg/mcpclient`) and registry format (`~/.shepherd/mcp_servers.json` and `.shepherd/mcp_servers.json`), as well as standard `.shepherd/mcp.json`.
- **Dual Transport Support**: Connect to MCP servers via standard I/O child processes (`stdio`) or streamable HTTP/SSE endpoints (`http`).
- **MCP CLI & Shell Commands**: Added `shepherd mcp [list|status|call]` and interactive shell integration to discover tools, check handshake latency, and execute MCP tool calls directly.
- **AI Prompt Context Injection**: Enabled MCP tools are automatically discovered and summarized into the AI context for `shepherd ai`, empowering LLM agents with local environment tools.

### Multi-Platform Standalone Binary Distribution (Universal CLI)
- **Zero-Dependency Native Binaries**: GitHub Actions automated pipeline (`release_binaries.yml`) compiling standalone AOT native executables for macOS (Apple Silicon arm64 + Intel x64), Linux (x64), and Windows (x64) attached to GitHub Releases.
- **Universal Install Scripts**:
  - `scripts/install.sh`: One-liner installer for macOS and Linux (`curl -fsSL https://... | bash`) with auto-architecture detection.
  - `scripts/install.ps1`: One-liner installer for Windows PowerShell (`irm https://... | iex`).

## 0.11.2 - 2026-09-26

### Workspace & Project Architecture Alignment
- **Workspace-Level `skills.yaml`**: Introduced `.shepherd/skills.yaml` to configure organization/workspace AI skills and workflows, automatically ingested by `shepherd ai` as context for the Shepherd Platform Gateway & Orchestrator.
- **Project-Level `specs.yaml`**: Introduced `.shepherd/specs.yaml` containing architectural guidelines, DDD patterns, and project requirements, injected into AI context for localized code generation.
- **Automatic Scaffolding on Startup (`WorkspaceScaffoldService`)**: When launching `shepherd` or entering `shepherd shell`, all missing canonical Shepherd Platform YAML files (`workspace.yaml`, `skills.yaml`, `domains.yaml`, `sync_config.yaml`, `project.yaml`, `specs.yaml`, `environments.yaml`, `feature_toggles.yaml`, `config.yaml`, `microfrontends.yaml`, `shepherd_activity.yaml`) are automatically created without overwriting existing configurations.
- **Workspace & Project Hierarchy in Shell**: Display both active Workspace name and Project name across the REPL prompt (`shepherd [Workspace > Projeto] (fast) > `), status command, and welcome banner.
- **Secret Protection**: Automatically maintains `.shepherd/.gitignore` to keep credentials and local cache (`session.yaml`, `ai_config.yaml`, `shepherd.db`, `update_cache.yaml`, `environment_variables.yaml`) safely out of version control.

## 0.11.1 - 2026-09-26

### LLM Engine Clarity & Transparency
- **Active Engine Indicators**: Visible model name (e.g. `gemini-2.5-flash`, `gemini-1.5-pro`), provider, tier, tokens, and latency displayed in `shepherd shell` banners, `status` command, and in response footers of `shepherd ai`.
- **`model` / `engine` Shell Command**: Inspect provider, model, tier, and execution mode directly in the REPL.

### Local File Reading & Safe File Modifications (Coding Agent Capabilities)
- **Local Context Injection (`@arquivo` & `-f/--file`)**: Mention any local file with `@path/to/file` in prompts or pass `-f <path>` to automatically read and attach file contents into AI prompt context.
- **Diff Preview & Confirmation (`[S/n]`)**: AI-proposed code modifications and file creations are rendered as unified colored diffs for review before applying.
- **Auto-Execution in `--auto`**: Files are modified automatically with workspace safety checks preventing path traversal.

### Shell as Default CLI Experience
- **Interactive Shell by Default**: Running `shepherd` without arguments now immediately launches `ShepherdShell` instead of the legacy numbered menus.
- **Auto-Routing in Shell**: Prompts typed directly into the shell without command prefixes are automatically forwarded to `shepherd ai`.

## 0.11.0 - 2026-09-26

### Shepherd Interactive Shell (REPL)
- **`shepherd shell`**: Added persistent interactive shell environment. Keeps project context in memory, allows running commands directly (`ai`, `clean`, `flow`, `changelog`, `status`, etc.) without shell re-initialization overhead.
- **Configurable Modes & Tiers**: Manage execution modes (`fast`, `plan`, `auto`) and model tiers (`fast`, `deep`) via `mode <fast|plan|auto>` and `tier <fast|deep>`.

### Shepherd Platform AI Gateway
- **Multi-Model & Enterprise RAG Integration**: Integrated `shepherd ai` with the Shepherd Platform AI Gateway, utilizing private RAG knowledge bases, contextual embeddings, and autonomous execution pipelines from `shepherd_intelligence`.
- **Plan Review & Autonomous Execution**: Added `--plan` and `--auto` execution modes with interactive step-by-step confirmation and direct action execution.
- **Graceful Local Fallback**: When offline or unauthenticated, `shepherd ai` gracefully suggests creating a free platform account at `https://shepherdplatform.com` or falls back to local direct Gemini keys.

### Productivity Tools Guarantee & Branding
- **100% Offline Local Productivity**: Clarified and ensured all core developer commands (`shepherd clean`, `shepherd flow`, `shepherd changelog`, `shepherd analyze`, `shepherd test`) remain completely functional offline without requiring an account or network access.
- **Marmelotech Official Attribution**: Added official credits and links to [Marmelotech](https://marmelotech.com.br) and the free Shepherd Platform tier across all menus, shell banners, and CLI informational displays.

## 0.10.4 - 2026-09-24

### Fixes
- **Default Gemini model deprecated**: `gemini-2.5-flash` is no longer available to new users ("This model models/gemini-2.5-flash is no longer available to new users..."). Changed the default used by `shepherd ai` and `shepherd ai config` to `gemini-3.8-flash`.

## 0.10.3 - 2026-09-24

### Fixes
- **`shepherd login` crashing with `NoSuchMethodError: The method '[]' was called on null` during environment sync**: root cause was server-side (shepherd_bff's `syncProjectEnvironments` was returning `environment: null` for every result — fixed separately) — this CLI-side change makes the sync defensive against a malformed/partial response either way: a result with no `environment` is now skipped instead of crashing the whole `shepherd login` flow.

## 0.10.2 - 2026-09-24

### Fixes
- **Error messages showing the literal text `$e` instead of the actual error**: `\$e`/`\${...}` inside regular (non-raw) Dart strings escapes interpolation — copied from the GraphQL query strings just above them, where that escaping is required, into the plain error-printing statements right after, where it isn't. Affected `shepherd login`'s connection/project-fetch/environment-sync error messages and `shepherd changelog`'s telemetry sync error messages. This is what was hiding the real cause behind "Could not sync environments: $e" after a successful login.

## 0.10.1 - 2026-09-24

### Fixes
- **`shepherd login` fetch-projects step failing with "Sessão inválida ou expirada"**: the CLI was sending the session token as `Authorization: Bearer <token>`, but shepherd_bff only ever read `X-Auth-Token`. This mismatch existed for a long time with no visible effect because the affected resolvers had no auth check at all until a recent backend security fix started enforcing it, which is what surfaced this bug. Fixed in `shepherd login` (both the projects fetch and the environments sync) and in `shepherd changelog`'s telemetry sync, all now sending `X-Auth-Token`. Two of those call sites (`_fetchServerRevision`, `_syncEnvironments`) had a second, independent bug where the token was interpolated as `\$token` inside a non-raw string, sending the literal text `$token` instead of the actual value — also fixed.

## 0.10.0 - 2026-09-24

### Shepherd AI
- **`shepherd ai`**: New command that sends a prompt (CLI argument and/or stdin pipe) to Gemini and streams the response. Requires an authenticated `shepherd login` session and automatically includes local project context (`.shepherd/project.yaml`, `.shepherd/environments.yaml`, `devops/domains.yaml`) in every prompt.
- **`shepherd ai config`**: New interactive command to set the model and API key used by `ai`, stored in `.shepherd/ai_config.yaml`. Falls back to the `GEMINI_API_KEY` environment variable when no config exists.
- **`--scope project|workspace`**: New option on `shepherd ai` (default `project`) — `workspace` also includes a summary of every project registered in `.shepherd/workspace.yaml` (the multi-repo catalog generated by Shepherd Studio or `shepherd init`), so the AI can be scoped to just the current project or the whole workspace at runtime.
- **Interactive chat mode**: Running `shepherd ai` with no prompt in a real terminal now starts a REPL-style conversation, keeping history between turns, instead of printing a usage message.

### Fixes & Housekeeping
- `session.yaml` and `ai_config.yaml` now live in `.shepherd/` (same directory as `project.yaml`/`workspace.yaml`) instead of a separate global directory, and are automatically added to `.shepherd/.gitignore` so a login token or API key can never end up committed.

## 0.9.8 - 2026-08-06

- **Workspace Governance & DDD Specification**: Added support for `.shepherd/workspace.yaml` and elevated hierarchical domain catalog matching.
- **Squads & Team Members Support**: Integrated `squads` with member email lists and domain ownership mapping compliant with Shepherd Studio Engine.

## 0.9.7 - 2026-07-08

- **Corporation Scope Filtering**: Fixed an issue where `shepherd login` and `shepherd sync` did not send the `X-Corporation-Id` header, causing project listings and syncs to bypass corporation filtering.

## 0.9.6 - 2026-07-05

- **OCC (Optimistic Concurrency Control) for Telemetry Sync**: Implemented revision
  checks during shepherd gen syncing to prevent overwriting cloud data when local
  repository is outdated (Missing Git Pull).
- **Interactive Multi-Environment Login**: shepherd login now supports an
  interactive menu to choose between Production and UAT environments,
  persisting the selection globally.

## 0.9.5 - 2026-06-05

- **Pure Dart CLI compilation**: Removed `shepherd_tag` from `pubspec.yaml` dependencies. Since the CLI only generates the tag files dynamically using text/regex manipulation, it does not require `shepherd_tag` as a compiled dependency. This eliminates transitive Flutter SDK requirements, allowing the CLI to be globally activated and updated on any machine using standard `dart pub global activate shepherd` without needing the Flutter SDK.

## 0.9.4 - 2026-05-29
- update new site Shepherd Platform information
## 0.9.3 - 2026-05-29
- **Pull Request automation**: Added automatic PR creation after release flow, with interactive PR title prompt and changelog body fallback. Option `--no-pr` disables PR creation. Supports GitHub token or gh CLI.
- **Version bump enhancements**: Updated flow to prompt for PR title and use changelog as PR body.

## 0.9.2 - 2026-05-29

- **Git base reference validation**: Fixed a bug where comparing against a tag (e.g. `vX.Y.Z`) failed due to prepend of `origin/`. It now dynamically checks if the remote reference exists before using it.
- **Interactive Version Input**: Modified `shepherd flow` to show calculated suggestions (patch/minor/major) and accept any custom version string directly.

## 0.9.0 - 2026-05-29

### Trunk Based Development Release Flow
- **shepherd flow**: Added a release flow automation command (`shepherd flow`) that creates a release branch, bumps versions, updates/archives the changelog, and opens a Pull Request on GitHub using `gh`.
- **Global argument parser**: Registered options and flags for the `flow` subcommand in the routing engine.

## 0.8.3 - 2026-02-27

- **pub.dev compliance**: Shortened package description in `pubspec.yaml` to meet the 60-180 character limit requirement.

## 0.8.2 - 2026-02-27

### Enhanced Shepherd Tag Web Identification & Abstraction Support

- **Transparent Web Selectors**: Updated `TestGenerationService` to prioritize explicit `label` selectors for all interaction steps (`tapOn`, `assertVisible`) when targeting Web.
- **ShepherdKey Detection**: Added support for discovering widgets wrapped with the new `ShepherdKey` abstraction, ensuring seamless Shepherd Tag integration without explicit `Semantics` widgets in UI code.
- **Dependency Update**: Bumped `shepherd_tag` to `^0.0.5`.

## 0.8.1 - 2026-02-27

### Shepherd Tag Web Compatibility & Selector Optimization

- **Optimized Selectors**: Updated `TestGenerationService` to generate direct string selectors (`- assertVisible: "shepherd:ID"`) for improved reliability on Flutter Web.
- **Web Visibility Fix**: Adjusted generation logic to ensure elements can be found via `aria-label` (mapped from `ShepherdPageTag` label) even when using CanvasKit renderer.
- **Dependency Update**: Bumped `shepherd_tag` to `0.0.4`.

## 0.8.0 - 2026-02-26

### Atomic Design Integration & Standardized Automation

- **Atomic Design Schema**: Unified `shepherd_activity.yaml` to include an `elements` section with `typeDesignElement` categorization (Atom, Molecule, Organism, Token).
- **Intelligent Flow Generation**: `shepherd test gen` is now semantically aware; generating automated `tapOn` and `inputText` steps for Atoms, and `assertVisible` for complex Molecules/Organisms from Shepherd Tag.
- **Design Element CLI**: Added `shepherd element <add|list>` commands to manage design interaction points directly from the terminal.
- **Strict Tag Naming**: Enforced a consistent `WidgetName + Tags` naming convention for all generated wrapper classes and files, improving project scalability.
- **Enhanced Command Discovery**: Updated CLI help menus and documentation for `story`, `task`, `element`, and `tag` command groups.
- **Robust YAML Core**: Deep YAML-to-Dart conversion in `TestGenerationService` to handle complex nested metadata and avoid type casting errors.

## 0.7.5 - 2026-02-26

### Automated Test Generation & Tagging System

- **Shepherd Tag Test Generation**: Introduced `shepherd test gen` command to automatically generate Shepherd Tag YAML flows from tagged Flutter code.
- **Smart Activity Integration**: Test flows are now enriched with real User Story context from `shepherd_activity.yaml` (titles, descriptions, and task lists).
- **Shepherd Tag System**: Official support for the `shepherd_tag` package, allowing lightweight annotation-based tagging of widgets and classes.
- **Improved YAML Parsing**: Enhanced regex engine in `ShepherdRegex` for discovering `@ShepherdTag` and `ShepherdPageTag` annotations.
- **Automatic Step Discovery**: CLI now parses static members within tagged classes to automatically generate interaction steps like `tapOn` and `inputText`.
- **Clean Structure**: Generated test flows are now centralized within `.shepherd/flows/` to keep project roots organized.

## 0.7.4 - 2026-01-09

### Onboarding & User Experience Improvements

- **Modular Initialization**: Introduced two setup modes during `shepherd init`:
  - **Automation Only**: Lightweight setup for CI/CD (clean, changelog, deploy commands)
  - **Full Setup**: Complete DDD project management with domains and team ownership
- **Automatic Onboarding**: Running `shepherd` without arguments now automatically detects missing configuration and guides users through setup
- **Interactive First-Run Prompt**: When configuration is missing, users can choose between:
  - Initialize a new project
  - Pull from existing project
  - Exit
- **Auto-Directory Creation**: `.shepherd` and `devops` directories are now created automatically during init
- **Database Initialization Fix**: Fixed "no such table: persons" error by ensuring core tables are created before insert operations
- **Environment Setup UX**: Improved environment configuration with clear examples (DEV→develop, UAT→release, PRD→main)
- **Mode-Aware Menu**: Automation mode projects skip the interactive menu and show CLI usage guide instead
- **Customized Help**: `shepherd help` now shows different content based on project mode:
  - Automation mode: Shows only automation commands and information
  - Full mode: Shows complete command reference
- **Documentation Updates**: README restructured to reflect automatic onboarding flow

### Technical Improvements

- Init mode is now persisted in `project.yaml` as `init_mode` field
- Added `ensureCoreTables` call to `ConfigDatabase` for proper schema initialization
- Created `printAutomationHelp()` method for mode-specific help display
- Improved error handling and user feedback throughout onboarding flows

## 0.7.3 - 2025-12-22

- Fixed unnecessary archiving to `changelog_history.md` when version hasn't changed - archiving now only happens when version changes.
- Fixed header duplication issue where new commits were creating duplicate headers - new commits are now cleanly inserted into existing changelog structure.

## 0.7.2 - 2025-12-22

- Fixed `shepherd changelog` command to no longer require version changes for updating the changelog.
- The changelog now updates based on semantic commits only, allowing users to document commits incrementally before changing versions.
- This fix also improves the `shepherd deploy` command when using "change" mode for changelog generation.

## 0.7.1 - 2025-12-16

- Improved `shepherd changelog` command UX by properly prompting for both base branch and changelog type at the handler level.

## 0.7.0 - 2025-12-16

- Fixed `shepherd pull` command that was not working due to missing registration in the CLI runner.
- The pull command now correctly imports YAML configuration into the shepherd.db database.

## 0.6.9 - 2025-12-16

- Implemented automatic update notification banner in the main interactive menu to alert users when a new version is available.
- Update notifications now appear even when no users are registered (before `shepherd init`), ensuring first-time users are aware of available updates.

## 0.6.8 - 2025-12-16

- Introduced `shepherd auto-update` as a direct command for configuring update modes (`notify`, `prompt`, `silent`).
- This command allows configuration via arguments (e.g., `shepherd auto-update --mode=prompt`) or through an interactive menu.
- Removed auto-update configuration from the general Config menu to favor the direct command approach.

## 0.6.7 - 2025-12-16

- Improved `shepherd help` command with better organization: commands are now clearly separated into four categories (Direct Commands, Automation & Maintenance, Interactive Menus, and Information).
- Enhanced user experience: easier to understand the difference between commands that execute immediately versus those that open interactive menus.
- Added practical examples and tips for getting more details on any command with `--help` flag.

## 0.6.6 - 2025-12-15

- Added configurable auto-update modes via `.shepherd/config.yaml`.
- New update modes: `notify` (default, shows notification), `prompt` (asks user to update), `silent` (disables checks).
- Implemented interactive update prompt that can automatically execute `dart pub global activate shepherd` if user confirms.

## 0.6.5 - 2025-12-15

- Fixed a bug where the previous `CHANGELOG.md` content was not being archived to `dev_tools/changelog_history.md` when using the "update" mode in deploy or changelog commands.
- Refactored `deploy` command to use the unified `ChangelogService` logic, ensuring consistent behavior and proper history preservation across all changelog operations.

## 0.6.4 - 2025-11-19

- Centralized and improved the version detection logic: Shepherd now always tries the root pubspec.yaml first, then automatically falls back to the first microfrontend if needed, for all update flows.
- All related comments and documentation are now in English for better maintainability.

## 0.6.3 - 2025-11-19

- Fixed the update command to correctly fallback to the first microfrontend's pubspec.yaml when the root pubspec.yaml is missing, preventing errors in microfrontends environments.
- Now the changelog version is always set, as long as a pubspec.yaml exists in the root or in the first microfrontend.

## 0.6.2 - 2025-11-19

- Improved version detection for microfrontends: if there is no pubspec.yaml in the root, Shepherd now automatically uses the version from the first registered microfrontend.
- Ensured changelog versioning works correctly in microfrontends environments.

## 0.6.1 - 2025-11-18

- Fixed a bug where the CLI version was not displayed version correctly in some scenarios.

## 0.6.0 - 2025-11-18

- Improved the changelog type selection prompt: now provides clear English explanations, automatic suggestions based on branch name, and a help option for user guidance.
- Enhanced user experience for changelog and deploy commands, reducing confusion between "update" and "change" options.
- Fixed path/case issues when copying the changelog from a reference branch, ensuring robust operation in all environments.
- General code cleanups and minor bug fixes.

## 0.5.9 - 2025-11-18

- Shepherd version command now always displays the CLI version from a constant, regardless of the current project.
- Improved internal code organization and fixed minor issues with command registration.

## 0.5.8 - 2025-11-18

- Refactored changelog copy logic to always use `git show` instead of `git checkout`, ensuring compatibility and reliability across all project structures.
- Fixed issues where changelog operations could fail in microfrontends due to file existence discrepancies between branches.
- Improved error handling and user feedback when copying the changelog from the reference branch.
- General code cleanups and documentation updates.


## 0.5.7 - 2025-11-18

- Ensured that `CHANGELOG.md` is managed only at the project root, even in microfrontends contexts.
- Fully reviewed and standardized the logic for changelog update and copy in both `deploy` and `changelog` commands.
- Improved robustness and clarity of the deploy and changelog flows.
- Minor fixes and message adjustments for better predictability and maintainability.


## 0.5.6 - 2025-11-18

- Standardized the method for copying CHANGELOG.md from the reference branch using git checkout in both deploy and changelog commands.
- Improved code consistency and maintainability across CLI commands.
- Minor bug fixes and usability improvements.

## 0.5.5 - 2025-11-12

- Bugs general fixes

## 0.5.4 - 2025-11-12

- Added gitrecover command: interactive interface, branch and date selection, commit summary, confirmation, and automatic changelog saving.
- User experience improvements for deploy and changelog commands.
- Bug fixes in changelog generation.

## 0.5.3 - 2025-11-12

- **Changelog update reliability:** Improved the update option in the deploy process to ensure the changelog is copied from the reference branch and the header is updated correctly, without fetching commits.
- **Microfrontends safety:** Added safeguards to prevent changelog overwrites or errors in microfrontends environments during deploy update.
- **Internationalization:** Standardized all code comments to English for better maintainability and collaboration.
- **Bug fixes and refactoring:** General code cleanups and minor bug fixes to improve stability and code quality.

## 0.5.2 - 2025-11-12

**Improved deploy process:** Deploy now allows choosing between "change" or "update" options for the changelog, making the workflow more flexible and automated.
**Changelog header update guarantee:** The changelog header is automatically updated after the file is copied when choosing the update option in the deploy process.
**General fixes:** Code adjustments and cleanups for better organization and standardization.

## 0.5.1 - 2025-10-10
- **Fixed Shepherd changelog and deploy process**: Implemented comprehensive improvements to the changelog system including history preservation, version detection, enhanced formatting with hash/author/date, microfrontends support, and deploy workflow optimization with direct step-by-step execution.

## 0.5.0 - 2025-10-07
- **Fixed Init Command**: Restored full functionality to `shepherd init` command that was broken due to missing routing in CLI runner.
- **Fixed Deploy Command**: Restored full functionality to `shepherd deploy` command that was broken due to missing routing in CLI runner.
- **Enhanced Deploy Implementation**: Complete overhaul of deploy command to execute step-by-step deployment process directly without interactive menus.
- **Streamlined Deploy Workflow**: Deploy command now runs automatic step-by-step process including version updates, changelog generation, and PR creation prompts.
- **Improved CLI Routing**: Fixed systematic CLI routing issues affecting multiple commands (init, deploy, clean) by adding proper switch cases in shepherd_runner.dart.
- **Command Standardization**: Implemented consistent command wrapper pattern for all CLI commands with standardized argument handling.
- **Direct Deploy Execution**: `shepherd deploy` now executes deployment workflow directly instead of showing interactive menu, making it more efficient for CI/CD usage.
- **Better User Experience**: Simplified deployment process with streamlined prompts and automatic progression through deployment steps.

## 0.4.9 - 2025-10-07
- **Fixed Clean Command**: Restored full functionality to `shepherd clean` command that was broken due to missing routing in CLI runner.
- **Enhanced Clean Implementation**: Complete rewrite of clean command with robust project detection, recursive cleaning, and comprehensive cleanup operations.
- **Improved Clean Features**: Added support for both global cleaning (`shepherd clean`) and project-specific cleaning (`shepherd clean project`) with enhanced visual feedback.
- **Better Error Handling**: Improved error handling and user feedback during clean operations with detailed status reporting and emoji indicators.
- **Comprehensive Cleanup**: Clean command now removes `pubspec.lock`, `build/`, `.dart_tool/` directories and runs `flutter clean` + `flutter pub get` automatically.
- **Multi-Project Support**: Enhanced support for cleaning multiple projects and microfrontends in a single command execution.

## 0.4.8 - 2025-10-07
- **Complete DDD Architecture Implementation**: Implemented comprehensive Domain-Driven Design architecture for changelog service with proper separation of domain, data, and presentation layers.
- **Enhanced Feature Toggle System**: Complete refactoring of feature toggle commands to use clean DDD patterns with enhanced database support and enterprise fields (team, activity, prototype, versions).
- **Full English Internationalization**: Translated all Portuguese user-facing text to English across feature toggle commands, menus, and user prompts for international compatibility.
- **Improved CLI Routing**: Fixed command routing system in shepherd_runner.dart to properly handle `dart run shepherd changelog` and other commands.
- **Professional User Interface**: Standardized all user interactions with consistent English messaging, field labels, and status indicators.
- **Enterprise Field Support**: Added comprehensive support for enterprise-level feature toggle fields including team assignments, activity tracking, and prototype management.
- **Enhanced Import/Export**: Improved DynamoDB Terraform import/export functionality with configurable field mapping and validation.
- **Database Architecture**: Implemented robust enhanced feature toggle database with full CRUD operations and migration support from legacy systems.
- **Configuration Management**: Added advanced import field configuration system with predefined templates and custom mapping capabilities.
- **Backward Compatibility**: Maintained full compatibility with existing feature toggle data while providing migration paths to enhanced system.

## 0.4.7 - 2025-09-03
- Automatic synchronization: now, whenever any essential YAML file contains data, `shepherd pull` is executed automatically to ensure `shepherd.db` is always up-to-date with YAML sources.
- Improved logic for database and YAML sync: prevents outdated information by always prioritizing YAML content when present.
- The `user_active.yaml` file is now generated automatically based on the selection of owners in `domains.yaml`.
- Minor bug fixes and code cleanups.

## 0.4.6 - 2025-09-03
- Improved user registration flow in `shepherd pull` (separate prompts for first name and last name).
- When running the shepherd command, if the user_active.yaml file does not exist, suggest creating a default user or registering a new one from scratch.

## 0.4.5 (2025-09-01)

- Refactored changelog update flow to use a single prompt for the base branch, regardless of project type.
- Minor bug fixes and code cleanup.

## 0.4.4 - 2025-09-01
- Improved changelog flow: base branch is now requested only once for both simple projects and microfrontends, preventing duplicate prompts and errors.
- Unified logic for changelog updates, ensuring a smoother experience in all project types.
- Minor bug fixes and code cleanups.

## 0.4.3 - 2025-09-01
- Improved the shepherd pull flow: now the database is created and populated from YAML files if missing, without triggering project initialization.
- Enhanced validation: shepherd pull no longer requires shepherd.db to exist beforehand, making onboarding and sync more robust.
- Minor bug fixes and code cleanups for a smoother CLI experience.

## 0.4.2 - 2025-08-29
- Restored branch name registration in the changelog before each group of commits.
- Commits are now listed with a dash (`- `) for improved readability.
- Minor code and documentation cleanups.

## 0.4.1 - 2025-08-28
- Refactored changelog service: removed all debug prints and ensured clean output for production use.
- Centralized environment branch validation logic in a dedicated function (`validateEnvironmentBranch`), improving maintainability and clarity.
- The changelog update flow now blocks updates on environment branches, with clear messaging and no duplicate success messages.
- Translated all code comments and user-facing messages to English for internationalization and consistency.
- Improved modularization: separated logic for simple projects and microfrontends, making the codebase easier to extend and maintain.
- Minor bug fixes and code cleanup for robustness.

## 0.4.0 - 2025-08-28
- The changelog now prompts the user to specify the base branch (e.g., main, develop) when updating, making the workflow flexible for any team or context.
- Commit filtering improved: only direct semantic commits (refactor:, feat:, fix:) exclusive to the current branch (compared to the specified base) are registered.
- Removed dependency on shepherd.yaml for base branch configuration; the entire flow is now handled via user input.
- Ensured the base branch prompt is integrated into all Shepherd commands that update the changelog, including deploy.
- Refactored and centralized commit regex for greater clarity and maintainability.

## 0.3.9 - 2025-08-28
- Changelog service now strictly registers only direct semantic commits (refactor:, feat:, fix:) authored by the user, excluding all merges—even those with semantic messages.
- The release history is now fully aligned with the Conventional Commits standard and avoids noise from merged PRs.

## 0.3.8 - 2025-08-28
- Changelog service now only registers semantic commits (refactor:, feat:, fix:, tests:) authored by the current user and excludes merges.
- Release notes are now cleaner and focused on meaningful changes, following the Conventional Commits standard.

## 0.3.7 - 2025-08-28
- Centralized all commit-related regular expressions in shepherd_regex.dart for maintainability and clarity.
- Changelog service now uses ShepherdRegex for author and parent hash extraction, making commit filtering more robust and easier to maintain.

## 0.3.6 - 2025-08-28
- Changelog logic updated: now all commits are listed from the current branch, independent of any base branch (like main).
- This makes the changelog compatible with any workflow or branch naming convention, ensuring all your direct commits are captured.

## 0.3.5 - 2025-08-28
- Changelog filter improved: now uses Git commit parent hashes to technically exclude all merge commits, regardless of message content.
- Only direct commits authored by the current user are listed, making the changelog even more precise and robust.

## 0.3.4 - 2025-08-28
- Changelog commit filtering improved: now only shows commits authored by the current user in their branch.
- All merge commits (including PR merges and branch merges) are excluded from the changelog.
- Commits of type docs, chore, and style continue to be excluded for clarity.
- This ensures the changelog reflects only your direct contributions, making release notes more precise and personalized.

## 0.3.3 - 2025-08-28
- Refactored runner to act only as orchestrator, delegating validation and initialization to services.
- Centralized essential file validation and initialization in PathValidatorService.
- Fixed YAML file creation: all essential files are now created inside the .shepherd folder.
- Improved pull command: now always creates/synchronizes YAML files in .shepherd and updates the database accordingly.
- Enhanced SQLite inspection: CLI now allows viewing structure and data of all tables in shepherd.db.
- Modularized and cleaned up code for better maintainability and robustness.
- Improved error handling and feedback for missing essential files.
- Updated documentation and changelog logic for clarity and consistency.

## 0.3.2 - 2025-08-28
- Centralized active user logic in SyncController; removed all runner references to hasUser.
- New feature: CLI now checks for an active user and prompts to create a new user by entering details, or initializes with default values if preferred.
- Cleaned up runner logic: removed legacy variables and conditions, now only calls SyncController for user setup.
- Enhanced YAML and database consistency checks.
- Minor bug fixes and documentation updates.

## 0.3.1 - 2025-08-28
- Fixed the path for reading the .shepherd/domains.yaml file to ensure correct operation across multiple projects.

## 0.3.0 - 2025-08-27
- Shepherd now creates and uses the shepherd.db database and YAML files exclusively inside the .shepherd folder.
- The initialization flow has been improved: the interactive menu only shows the "project already initialized" warning if project.yaml contains valid id and name.
- Improvements in validation and consistency of YAML files and the database.
- Adjustments and refactoring for greater robustness, clarity, and user experience.
- Created a new registration for squad management.
- ShepherdCLI prepare code structure for display an interactive and visual Dashboard.
- The changelog.md now includes user commits, excluding docs, style, and chore commits, following the semantic commit standard.
## 0.2.9 - 2025-08-08
- The root CHANGELOG.md now always prioritizes the version from the root pubspec.yaml. If it does not exist, it uses the version from the first microfrontend listed in microfrontends.yaml.
- Improved consistency between deploy and changelog flows for multi-microfrontend projects.
- Code cleanup and improved logic for version and changelog management.
## 0.2.8 - 2025-08-08
- The root CHANGELOG.md is now always updated using the version from the specified microfrontend's pubspec.yaml, even if there is no pubspec.yaml in the root directory.
- Improved deploy and changelog flows for multi-microfrontend projects: version and changelog logic now work seamlessly for any microfrontend.
- Updated documentation and version references for 0.2.8.
- Minor bug fixes and code cleanup for reliability.
## 0.2.7 - 2025-08-08
- Fix changelog logic: now only the root or first microfrontend's changelog is updated, with clearer archiving of previous entries.
- Updated documentation and README files to reflect the new version and features.
- Minor bug fixes and code cleanup for a more robust and professional CLI experience.
## 0.2.6 - 2025-08-08
- Improved multi-microfrontend versioning: Shepherd now updates the version in all microfrontends' `pubspec.yaml` files.
- Enhanced changelog management: The changelog is now updated for all microfrontends, not just the first one.
- Environment branch logic: Changelog updates are now correctly blocked only for branches listed in `environments.yaml`.
- Accurate CLI feedback: The CLI now displays clear and correct messages about changelog updates.
- Removed debug print statements from changelog logic.
- Documentation updates and minor bug fixes.

## 0.2.5 - 2025-08-06
  - shepherd pull now works even if user_active.yaml does not exist, as long as the project is already configured.
  - Fixed user/owner selection and creation flow to avoid duplication and scoping errors.
  - Code reorganized to ensure robustness and clarity in initialization and onboarding.
  - Minor consistency improvements and error messages.
## 0.2.4 - 2025-08-05
  - Now domains.yaml is updated automatically whenever an owner is added to a domain (no need to manually export anymore).
  - Improves workflow and consistency for domain/owner management.
  - Minor code improvements and error handling for YAML export.

## 0.2.3 - 2025-08-05
  - Fixed: changelog update now works even if there is no pubspec.yaml in the root directory; Shepherd will use the first microfrontend's pubspec.yaml automatically.
  - Prevents PathNotFoundException and improves deploy/versioning flow for microfrontend-based projects.
  - Minor code improvements and error handling for changelog logic.

## 0.2.2 - 2025-08-05
  - Restored the prompt asking whether to update the root pubspec.yaml when it exists, for safer and more flexible versioning flows.
  - If the root pubspec.yaml does not exist, Shepherd updates the first microfrontend's pubspec.yaml automatically.
  - Improved UX: clearer feedback when updating versions, and more control for the user in multi-project setups.
  - Minor code and documentation improvements.

## 0.2.1 - 2025-08-05
  - All user-facing messages, prompts, and comments standardized to English across the CLI and codebase.
  - Microfrontends prompt in shepherd init now only accepts yes/no answers in English, with validation and reprompting.
  - Improved help/about commands: now always available, even without project initialization.
  - Translated and improved all CLI feedback, error messages, and onboarding flows for internationalization and clarity.
  - Bug fixes and code cleanup for a more consistent and professional user experience.
## 0.2.0 - 2025-08-05
  - Context-aware versioning: deploy and menu flows now prompt to update only the correct pubspec.yaml files, with an option to also update the root pubspec.yaml when microfrontends exist.
  - Pull Request (PR) enable/disable: shepherd init now prompts for PR support and saves the setting in config.yaml, controlling PR options in deploy flows.
  - Improved feedback: clear messages indicate which microfrontends and pubspec.yaml files are updated during deploy/versioning.
  - Consistent UX: both interactive menu and automatic deploy flows now offer the same control over versioning and PR logic.
  - Documentation and example updates: README files and shepherd_example.dart updated to reflect new best practices and features.
  - Bug fixes and code cleanup for a more robust CLI experience.
## 0.1.9 - 2025-08-04
  - shepherd clean and shepherd project are now fully independent from shepherd.db and YAML files. Both commands are routed before any initialization or onboarding logic, ensuring they work in any directory, even without project initialization.
  - Fixed command routing and parser registration for shepherd project, making it a true alias for cleaning only the current project.
  - Minor code cleanup and improved command documentation.
## 0.1.8 - 2025-08-04
  - sync_config.yaml generation now always includes dev_tools/shepherd/domains.yaml as a required file, ensuring robust onboarding and sync flows.
  - Fixed type conversion bug when listing tasks from YAML, preventing runtime errors.
  - Updated all YAML export/import logic (domains.yaml, feature_toggles.yaml, etc.) to reflect the new dev_tools/shepherd/ structure.
  - Documentation (README and translations) updated to reflect new paths, onboarding, and sync flows.
  - Minor bug fixes, UX improvements, and code cleanup.
## 0.1.7 - 2025-08-04
  - domains.yaml migration: now exported and read from dev_tools/shepherd/domains.yaml instead of devops/domains.yaml.
  - Feature Toggles for domains: improved support and synchronization between feature_toggles.yaml and the database, with robust consistency checks and regeneration logic.
  - Updated all CLI commands (export, pull, init) to use the new path for domains.yaml.
  - Improved onboarding and sync flows to reflect the new YAML location and feature toggle management.
  - Documentation and help messages updated to reference the new paths and features.
  - Code cleanup and minor bug fixes related to the migration and YAML sync.
## 0.1.6 - 2025-07-30
- Major refactor: modularized all CLI commands and domain logic for maintainability.
- All configuration and domain logic migrated to YAML and new domain folders.
- Updated all documentation (README, translations) to reflect new structure and features.
- Fixed all import and build errors after folder restructuring.
- Improved onboarding, error handling, and CLI UX.
- Added .pubignore and changelog compliance for pub.dev publication.
- Bug fixes and code cleanup for a stable release.

## 0.1.5 - 2025-07-24
  - shepherd deploy: improved changelog step to avoid duplicate entries by checking the full branch description, not just the branch number.

## 0.1.4 - 2025-07-23
  - Environment management improved: now each environment is linked to a single branch.
  - Added environments management to the Config menu for easier access and editing.
  - shepherd init now prompts for both environment name and its branch, saving in the correct format.
  - All onboarding, deploy, and changelog flows updated to use the new environment-branch structure.
  - Bug fixes and code cleanup for a more robust and user-friendly CLI.

## 0.1.3 - 2025-07-23
  - Environment management: environments are now empty by default and must be configured interactively during shepherd init. No default environments are added automatically.
  - Improved deploy and changelog flows: changelog updates are blocked on environment branches, and the message is only shown once.
  - Deploy menu: removed unnecessary 'Version not changed.' message when exiting the menu.
  - CLI onboarding and error handling further improved for clarity and user experience.
  - Code cleanup and bug fixes for robust, professional CLI workflows.

## 0.1.2 - 2025-07-22
  - shepherd pull: onboarding flow improved. Now creates the devops directory interactively if missing, and if domains.yaml is missing, prompts to run shepherd init and launches it automatically if user agrees.
  - All onboarding and error flows are now more robust and user-friendly, with clear English-only messages.
  - Modularization and code cleanup: CLI protections and onboarding logic separated for maintainability.
  - README and translations updated to reflect new version and onboarding flow.
  - Minor bug fixes and improvements.

## 0.1.1 - 2025-07-22
  - Features in the README are now grouped by DOMAIN, TOOLS, DEPLOY, and CONFIG for better clarity.
  - Added a note in the DEPLOY section about Pull Request creation with GitHub CLI and Azure CLI integration (coming soon).
  - Minor documentation improvements and consistency fixes.
  
## 0.1.0 - 2025-07-21
  - Fixed and unified the format for `user_active.yaml` across all flows (init, pull, etc): now always writes the full user object (id, first_name, last_name, email, type, github_username) for consistent CLI experience.
  - Shepherd pull now uses the same user writing logic as shepherd init, preventing display bugs and ensuring correct active user info.
  - Refactored and cleaned up code in `pull_command.dart`, `edit_person_controller.dart`, `config_menu.dart`, and `shepherd_database.dart` for maintainability and internationalization.
  - Minor bug fixes and code cleanup.

## 0.0.9 - 2025-07-20
  - About command: now displays author, homepage, repository, and docs as clickable links (OSC 8 hyperlinks) and uses centralized ANSI color constants for a visually improved output.
  - All CLI colors and styles are now managed via `AnsiColors` for consistency.
  - Version updated to 0.0.9 in all READMEs.
  - Improved about command layout and border for a more professional look.
  - Removed deprecated `author`/`authors` fields from pubspec.yaml, author is now hardcoded in about.
  - README, README.pt-br.md, and README.es.md updated to reference version 0.0.9.
  - Minor bug fixes and code cleanup.
  
## 0.0.8 - 2025-07-20
  - Visual improvements to the Analyze domains command: clearer layout, domain information shown first, better separation and readability.
  - Fixed a bug in Shepherd init where the domain was not created before owner registration, causing "Domain does not exist" errors when adding owners during initialization. Now the domain is created immediately after entering its name.

## 0.0.7 - 2025-07-20
  - `dart format` on the entire project.
  - change the changelog display format

## 0.0.6 - 2025-07-20
- Data layer refactor:
  - Moved `ShepherdDatabase` to `lib/src/data/datasources/local/shepherd_database.dart` to follow Clean Architecture conventions for local datasources.
  - Updated all imports across the project to use the new path for `ShepherdDatabase`.
- CLI and menu improvements:
  - Modularized the project initialization flow (`shepherd init`) into smaller files: domain prompt, owner prompt, repo type prompt, GitHub username prompt, and summary.
  - Improved code organization in the presentation layer for easier maintenance and testing.
  - Main menu and all submenus now follow Dart CLI standards, with improved color and ASCII art.
  - The 'Init' option was removed from the main menu (now only available via `shepherd init`).
  - All submenus now support both '0. Exit' and '9. Back to main menu'.
  - The active user is now displayed and persisted.
  - Domains menu: now lists available domains for user story/task management, and prevents adding owners to non-existent domains.
  - User stories/tasks: when creating a user story, the user can select one or more domains (comma separated) or leave blank for ALL; prompt is only shown at the right moment.
  - Removed redundant prompts for domain selection in user story flow.
- Bug fixes and polish:
  - Fixed type safety in repo type prompt to ensure non-nullable return.
  - Removed unused imports and improved error handling in prompts.
  - All comments and user-facing strings are now in English for pub.dev compliance.
  - Prevented adding owners to non-existent domains.
  - Improved validation and user experience in all prompts (cancel/return, empty input, etc).
- Documentation:
  - Updated code comments and documentation for clarity and maintainability.
  - Added guidance on folder structure for datasources (local/remote) in Clean Architecture.
  - Updated changelog to reflect all recent CLI and UX improvements.


## 0.0.5 - 2025-07-18
- Refactored command structure:
  - All CLI commands are now centralized in `lib/src/presentation/commands/commands.dart` for easier import and maintenance.
  - Removed the `cli_helpers.dart` file, making the structure cleaner.
  - Updated command imports in `bin/shepherd.dart` to use only `commands.dart`.
- Export file updates:
  - The `lib/shepherd.dart` file now exports only `commands.dart` to centralize command access, while keeping entity and service exports.
- README updates:
  - Package usage example updated in English, Portuguese, and Spanish READMEs to reflect the new command export centralization.
  - Imports in examples are now simplified and aligned with the new structure.
- Improved code organization and modularization, following Clean Architecture and best practices for pub.dev publication.

## 0.0.4 - 2025-07-18
- Added platform support section to README in English, Portuguese, and Spanish, clarifying that the package is intended for CLI/desktop/server use and does not support Web or WASM (due to dart:io).
- Updated dependencies in pubspec.yaml.

## 0.0.3 - 2025-07-18
- Dart format applied

## 0.0.2 - 2025-07-18
- Provide home page and documentation

## 0.0.1 - 2025-07-18
- Initial release: CLI and package for DDD project management in Dart/Flutter
- Uses a local SQLite database (via sqflite_ffi) for persistent storage of domains, owners, and related data. No external server required.
- Domain health analysis, owner management, YAML export, and cleaning automation
- Interactive CLI and programmatic API
- Owner type field is now standardized across all flows (domain config and add-owner) using a single allowed list: administrator, developer, lead_domain. Prevents inconsistent or duplicate owner types.
