# Shepherd

[Português (BR)](README.pt-br.md) | [English](README.md) | [Español](README.es.md)

Advanced CLI automation and productivity engine for Flutter/Dart. Simplifies developer workflows (clean, deploy, changelog) and bridges Design Systems to testing with Atomic Design and Shepherd Tag.


## Installation

### Via Homebrew (macOS / Linux)
```sh
brew tap marmelotech/tap && brew install shepherd_cli
```

### Standalone Binary (Zero Dependencies)
```sh
# macOS / Linux
curl -fsSL https://raw.githubusercontent.com/cruvinelrv/shepherd/main/scripts/install.sh | bash

# Windows (PowerShell)
irm https://raw.githubusercontent.com/cruvinelrv/shepherd/main/scripts/install.ps1 | iex
```

### Via Dart Pub (Global)
```sh
dart pub global activate shepherd
```

> **Tip:** Homebrew and the standalone binary ship a ready-made executable, so they do not depend on your Dart version. The `dart pub global` install is rebuilt by pub whenever Dart is updated.
>
> **Troubleshooting:** after updating Dart, `Invalid kernel binary format version (expected …, found …)` is not a Shepherd error: the installed copy was built by the older Dart. Pub rebuilds it on its own on the next run (a few seconds, once); to do it right away, run `dart pub global activate shepherd`.

### As a Dart Package
Add to your `pubspec.yaml`:

```yaml
dependencies:
  shepherd: ^0.18.0
```

## Contributing & Architecture

-   [**Contributing Guide**](CONTRIBUTING.md): Workflow, code standards, and setup.
-   [**Architecture Guide**](doc/ARCHITECTURE.md): DDD, Clean Architecture, and project structure.

---

## Shepherd Domain Architecture

Shepherd is organized into core domains, each responsible for a part of the management and automation flow:

```
+-------------------+
|     Shepherd      |
+-------------------+
         |
         +-----------------------------+
         |                             |
+--------+--------+         +----------+----------+
|     Domains     |         |      Functions      |
+-----------------+         +---------------------+
|                 |         |                     |
|  config         |<------->|  Configuration,     |
|  deploy         |<------->|  Deployment,        |
|  init           |<------->|  Initialization,    |
|  domains        |<------->|  Business domains   |
|  menu           |<------->|  Menus & CLI UX     |
|  tools          |<------->|  Utilities,         |
|  sync           |<------->|  Synchronization    |
+-----------------+         +---------------------+
```

**Domain breakdown:**

- **config**  - Manages project configuration, environments, active users.
- **deploy**  - Manages deployment flow, PRs, versioning.
- **init**    - Onboarding, project creation and initialization.
- **domains** - Domain business logic, entities, and use cases.
- **menu**    - Interactive menus, CLI navigation, and user experience.
- **tools**   - Utilities, helpers, and supporting services.
- **sync**    - Data synchronization, import/export, database integration.

> Domains communicate primarily through the domain layer and services, keeping the codebase modular and maintainable.

---

## Quick Start

Getting started with Shepherd is easy, whether you're starting a new project or joining an existing one.

### Quick Start
```sh
# Simply run Shepherd - it will guide you through setup
shepherd
```

When you run Shepherd for the first time in a project, it automatically detects that configuration is missing and presents you with options:

1.  **Initialize a new project** - Set up Shepherd from scratch
2.  **Pull from existing project** - Import configuration from a team repository

### Setup Modes

If you choose to initialize, you'll select a **setup mode**:

1.  **Automation Only**: Lightweight setup for CI/CD automation.
    -   Configures: Project info, environments, user details
    -   Enables: `clean`, `changelog`, `deploy` commands
    -   Skips: Domain modeling and team management
    
2.  **Full Setup**: Complete DDD project management.
    -   Everything in Automation mode, plus:
    -   Domain registration and health tracking
    -   Team ownership and responsibility mapping
    -   Interactive menu for ongoing management

**Result**: Generates configuration files (`.shepherd/project.yaml`, `.shepherd/environments.yaml`, etc.)

### Alternative: Direct Init
```sh
# You can also run init directly
shepherd init
```
**Recommended for new team members.** This command synchronizes your local database with the project's `devops/domains.yaml` file, importing all domains and owners so you are ready to work immediately.

---

## 2. Automation & CI/CD

Shepherd automates the tedious parts of development, from deep cleaning to deployment.

### Deep Cleaning
```sh
# Clean all projects and microfrontends at once
shepherd clean

# Clean a specific microfrontend or project by name
shepherd clean AuthMicrofrontend

# Clean only the current project
shepherd clean project
```
Useful for mono-repos and microfrontend architectures where you need to run `flutter clean` across multiple packages.

> **Note**: This command automatically scans `.shepherd/microfrontends.yaml` and `.shepherd/workspace.yaml` to discover and clean all registered microfrontends and workspace projects safely.

### Automatic Changelog
```sh
shepherd changelog
```
Automatically handles your `CHANGELOG.md` using two distinct modes based on your current branch:

1.  **Generation Mode** (Feature Branches):
    -   **Context**: You are working on a feature (e.g., `feature/new-login`).
    -   **Action**: Scans your commits that are ahead of `develop`.
    -   **Result**: Adds new entries to `CHANGELOG.md` under an "Unreleased" section.

2.  **Update Mode** (Release & Main Branches):
    -   **Context**: You are finalizing a version (e.g., `release/1.0.0`) or on `main`.
    -   **Action**: Recognizes that features come from `develop`.
    -   **Result**: Pulls the latest changelog entries from `develop` and merges them into your current manifest, ensuring consistency without duplicating commit scans.

> **Note**: This command **never** changes the project version number. Version bumping is handled exclusively by `shepherd deploy`.

### Automated Test Generation
```sh
shepherd test gen
```
Scans your project for `@ShepherdTag` and `ShepherdPageKey` annotations and automatically generates **Shepherd Tag** test flows.
- **Enrichment**: Uses data from `.shepherd/shepherd_activity.yaml` to add context to flows.
- **Output**: Flows are saved in `.shepherd/flows/`.

### Tag Generation
```sh
# Generate tag wrapper classes from annotations
shepherd tag gen
```
Scans your code for `@ShepherdPageKey` and `@ShepherdTag` to generate typesafe Tag Wrapper classes. It ensures your UI keys match the interaction contract defined in your user stories.

### Story & Atomic Design Management
```sh
# Manage User Stories
shepherd story add <id> <title> <domain> <description>
shepherd story list

# Manage Design Elements (Atoms, Molecules, etc.)
shepherd element add <storyId> <elementId> <title> <type>
shepherd element list

# Manage Agile Tasks
shepherd task add <storyId> <title>
```
Organize your development cycle with **Atomic Design** principles. Categorize elements as `atom`, `molecule`, `organism`, or `token` to drive intelligent test generation.

### Deployment Pipeline
```sh
shepherd deploy
```
Runs the full deploy workflow depending on the branch:

1.  **Version Bump**: Prompts to bump the version (patch, minor, major).
2.  **Changelog**: Generates the final changelog for the version.
3.  **Pull Request**: Automatically opens a PR integrated with **Marmelo Hub (via Marmelo MCP)**, **GitHub CLI**, and **Azure CLI**.

> **Branch Strategy**:
> -   **develop**: Default working branch.
> -   **release**: For preparing a new version.
> -   **main**: Production code.

### TBD Release Pipeline (Trunk Based Development)
```sh
shepherd flow
```
Runs the automated release flow locally on the principal branch (e.g., `main`):

1.  **Local Validation**: Ensures the current branch is the principal branch and that the working tree is clean.
2.  **Version Bump**: Prompts to bump the version (patch, minor, major) or keeps the current version.
3.  **Release Branch**: Creates and switches to a dedicated local branch `release/vX.Y.Z` and updates `pubspec.yaml` (root or microfrontends).
4.  **Changelog**: Automatically updates `CHANGELOG.md` and archives history locally.
5.  **Push & Pull Request**: Commits the changes, pushes the release branch, and opens a Pull Request on **Marmelo Hub** (via Marmelo MCP), **GitHub** (`gh`), or **Azure DevOps** (`az`).
6.  **Switchback**: Automatically returns you to the principal branch, keeping the local workspace clean.

---

## 3. DDD & Project Management 🚧 _Alpha Development_

Shepherd helps you maintain a clean architecture by managing domains, owners, and health checks.

### Domain Health Analysis
```sh
shepherd analyze
```
Checks your project for architectural violations, missing owners, or structure issues.

### Configuration & Owners
```sh
# Interactive configuration menu
shepherd config

# Add an owner to a specific domain
shepherd add-owner <domain>
```

### Persistence
```sh
shepherd export-yaml
```
Exports all registered domains and owners to `devops/domains.yaml`, allowing you to version control your project structure settings.

---

## 4. Shepherd AI

Ask questions about your project (or your whole multi-repo workspace) straight from the terminal, backed by Gemini.

### Setup
`marmelo` is a short way to the same agent: `marmelo`, `marmelo "what does this project do?"`, `marmelo mcp connect`. In the chat, `/mcp` lists MCP servers and `/exit` leaves.

The AI in the chat uses the MCP servers configured in `~/.shepherd` (Marmelo Hub, Agenda, Drive, Observer and others). It asks before changing anything (once, always for that action, or no); cancelling, deleting, reaching other people and running commands ask every time. `/permissions` lists and revokes what was allowed, `--no-tools` turns tools off, and in a Marmelo Hub repository the Hub tools stay with that repository's owner (`--hub-owner` overrides). Servers from a project's `.shepherd/` folder are not opened by the chat.

```sh
# Requires an active session
shepherd login

# Configure the model and API key (or set the GEMINI_API_KEY env var instead)
shepherd ai config
```

### Usage
```sh
# One-shot question
shepherd ai "what does this project do?"

# Pipe file content in
cat CHANGELOG.md | shepherd ai "summarize the latest changes"

# Interactive chat — run with no question in a real terminal
shepherd ai

# Create or change files: --plan only plans, --auto writes without asking
shepherd ai --auto "create a landing page in the site project"

# Limit the context (and the files the AI may touch) to some projects
shepherd ai --projects loja,blog "how does the checkout work?"

# Pick the model for one question, or turn the workspace context off
shepherd ai -p ollama -m gemma3:12b --no-rag "explain this error"
```
Inside the chat: `/run`, `/plan`, `/auto`, `/fast`, `/model`, `/projects a,b`, `/help`.

#### How it works
The AI does not run inside this command: `shepherd ai` signs you in, installs the **Shepherd AI engine** on first use (downloaded from a signed feed and checked by SHA-256, into `~/.shepherd/bin`) and talks to it. `shepherd ai --update-engine` looks for a new version now; `shepherd ai --engine-path` shows where it is. The other commands (`clean`, `changelog`, `deploy`, …) work without it.

- **Login is required** for the AI, even with a local model: run `shepherd login` first. The engine checks the session with the Shepherd Union about once a day and keeps working for up to 7 days without a connection.
- **Your code stays on your machine.** With a local model (Ollama) or your own API key, the only network traffic is to the provider you chose, plus the login check. The engine reads the workspace (`.shepherd/workspace.yaml` projects, the company Wiki, `.shepherd/SHEPHERD.md`, skills and specs) locally.
- **Usage numbers** (provider, model, token counts, duration) are reported to your company's Shepherd account so it can see how the AI is used. Prompts, answers, file names and code are never sent. Turn it off with `telemetry: false` in `.shepherd/ai_config.yaml`.

---

## 5. Marmelo Hub & Marmelo MCP

Connect Shepherd CLI directly to **Marmelo MCP** (`https://mcp.marmelo.tech/mcp`) using OAuth 2.1 (PKCE in the browser with automatic token refresh) or a Marmelo Hub token (`mhub_...`):

```sh
# Connect via OAuth 2.1 in the browser (saves credentials with 0600 permissions)
shepherd hub connect

# Or connect using a Marmelo Hub token
shepherd hub connect --token mhub_...

# Check connected account and available MCP tools
shepherd hub whoami
shepherd mcp status

# Manage Marmelo Hub repositories, PRs, Actions, and deploy detection
shepherd hub repos --owner marmelotech
shepherd hub info
shepherd hub create my_app --owner marmelotech --init-remote
shepherd hub prs
shepherd hub pr create --title "feat: new screen" --base main
shepherd hub pr view 12
shepherd hub runs
shepherd hub logs <run_id> <job>
shepherd hub checks
shepherd hub deploy-detect

# Disconnect and remove saved OAuth credentials
shepherd hub disconnect
```

`shepherd init --repo hub`, `shepherd flow`, and `shepherd deploy` also detect Marmelo Hub remotes (`https://hub.marmelo.tech/...`, `https://marmelo.tech/...`, `git@hub.marmelo.tech:...`) automatically and create repositories and Pull Requests through Marmelo MCP.

---

## Documentation

-   [**Contributing Guide**](CONTRIBUTING.md): Workflow, code standards, and setup.
-   [**Architecture Guide**](doc/ARCHITECTURE.md): DDD, Clean Architecture, and project structure.

---

## Shepherd Domain Architecture

Shepherd is organized into core domains, each responsible for a part of the management and automation flow:

```
+-------------------+
|     Shepherd      |
+-------------------+
         |
         +-----------------------------+
         |                             |
+--------+--------+         +----------+----------+
|     Domains     |         |      Functions      |
+-----------------+         +---------------------+
|                 |         |                     |
|  config         |<------->|  Configuration,     |
|  deploy         |<------->|  Deploy,            |
|  init           |<------->|  Initialization,    |
|  domains        |<------->|  Business Domains   |
|  menu           |<------->|  Menus & CLI UX     |
|  tools          |<------->|  Utilities,         |
|  sync           |<------->|  Synchronization    |
+-----------------+         +---------------------+
```

**Domain Details:**

- **config**  - Manages project configuration, environments, users.
- **deploy**  - Manages deployment flow, PRs, versioning.
- **init**    - Onboarding, project creation and initialization.
- **domains** - Business logic, entities, domain use cases.
- **menu**    - Menus, navigation and CLI user experience.
- **tools**   - Utilities, helpers, auxiliary services.
- **sync**    - Data synchronization, import/export, database integration.

> Domains communicate primarily via the domain and service layers, keeping code modular and maintainable.

## License

MIT © 2026 Vinicius Cruvinel