# Shepherd

[Português (BR)](README.pt-br.md) | [English](README.md) | [Español](README.es.md)

Motor avançado de automação e produtividade via CLI para Flutter/Dart. Simplifica os workflows de desenvolvimento (clean, deploy, changelog) e conecta o Design System aos testes com Atomic Design e Shepherd Tag.

## Instalação

### Via Homebrew (macOS / Linux)
```sh
brew tap marmelotech/tap && brew install shepherd_cli
```

### Binário Standalone (Zero Dependências)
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

> **Dica:** o Homebrew e o binário standalone trazem um executável pronto e não dependem da versão do seu Dart. A instalação por `dart pub global` é reconstruída pelo pub sempre que o Dart é atualizado.
>
> **Solução de problemas:** depois de atualizar o Dart, `Invalid kernel binary format version (expected …, found …)` não é erro do Shepherd: a cópia instalada foi compilada pelo Dart antigo. O pub a reconstrói sozinho na próxima execução (alguns segundos, uma vez); para fazer na hora, rode `dart pub global activate shepherd`.

### Como Pacote Dart
Adicione ao seu `pubspec.yaml`:

```yaml
dependencies:
  shepherd: ^0.18.0
```

## Contribuindo & Arquitetura

-   [**Guia de Contribuição**](CONTRIBUTING.md): Fluxo de trabalho, padrões de código e configuração.
-   [**Guia de Arquitetura**](doc/ARCHITECTURE.md): DDD, Clean Architecture e estrutura do projeto.

---

## Arquitetura de Domínios Shepherd

O Shepherd é organizado em domínios principais, cada um responsável por uma parte do fluxo de gestão e automação:

```
+-------------------+
|     Shepherd      |
+-------------------+
         |
         +-----------------------------+
         |                             |
+--------+--------+         +----------+----------+
|     Domínios    |         |      Funções        |
+-----------------+         +---------------------+
|                 |         |                     |
|  config         |<------->|  Configuração,      |
|  deploy         |<------->|  Deploy,            |
|  init           |<------->|  Inicialização,     |
|  domains        |<------->|  Domínios de negócio|
|  menu           |<------->|  Menus & CLI UX     |
|  tools          |<------->|  Utilitários,       |
|  sync           |<------->|  Sincronização      |
+-----------------+         +---------------------+
```

**Detalhamento dos domínios:**

- **config**  - Gerencia configurações do projeto, ambientes, usuários.
- **deploy**  - Gerencia fluxo de deploy, PRs, versionamento.
- **init**    - Onboarding, criação e inicialização de projetos.
- **domains** - Lógica de negócio, entidades, casos de uso de domínio.
- **menu**    - Menus, navegação e experiência do usuário na CLI.
- **tools**   - Utilitários, helpers, serviços auxiliares.
- **sync**    - Sincronização de dados, import/export, integração com banco.

> Os domínios se comunicam principalmente via camada de domínio e serviços, mantendo o código modular e de fácil manutenção.

---

## Início Rápido

Começar com o Shepherd é fácil, seja iniciando um novo projeto ou ingressando em um existente.

### Início Rápido
```sh
# Simplesmente execute o Shepherd - ele irá guiá-lo pela configuração
shepherd
```

Quando você executa o Shepherd pela primeira vez em um projeto, ele detecta automaticamente que a configuração está faltando e apresenta opções:

1.  **Inicializar um novo projeto** - Configurar o Shepherd do zero
2.  **Importar de projeto existente** - Importar configuração de um repositório da equipe

### Modos de Configuração

Se você escolher inicializar, você selecionará um **modo de configuração**:

1.  **Apenas Automação**: Configuração leve para automação CI/CD.
    -   Configura: Informações do projeto, ambientes, detalhes do usuário
    -   Habilita: comandos `clean`, `changelog`, `deploy`
    -   Pula: Modelagem de domínio e gestão de equipe
    
2.  **Configuração Completa**: Gestão completa de projeto DDD.
    -   Tudo do modo Automação, mais:
    -   Registro de domínio e rastreamento de saúde
    -   Mapeamento de propriedade e responsabilidade da equipe
    -   Menu interativo para gestão contínua

**Resultado**: Gera arquivos de configuração (`.shepherd/project.yaml`, `.shepherd/environments.yaml`, etc.)

### Alternativa: Init Direto
```sh
# Você também pode executar init diretamente
shepherd init
```
**Recomendado para novos membros da equipe.** Este comando sincroniza seu banco de dados local com o arquivo `devops/domains.yaml` do projeto, importando todos os domínios e responsáveis para que você esteja pronto para trabalhar imediatamente.

---

## 1. Automação & CI/CD

### Limpeza de Projeto
```sh
# Limpar todos os projetos e microfrontends de uma vez
shepherd clean

# Limpar um microfrontend ou projeto específico por nome
shepherd clean AuthMicrofrontend

# Limpar apenas o projeto atual
shepherd clean project
```
Útil para mono-repos e arquiteturas de microfrontends onde você precisa executar `flutter clean` em vários pacotes.

> **Nota**: Este comando escaneia automaticamente `.shepherd/microfrontends.yaml` e `.shepherd/workspace.yaml` para localizar e limpar todos os microfrontends e projetos do workspace com segurança.

### Changelog Automático
```sh
shepherd changelog
```
Gerencia automaticamente seu `CHANGELOG.md` usando dois modos distintos baseados no seu branch atual:

1.  **Modo de Geração** (Branches de Feature):
    -   **Contexto**: Você está trabalhando em uma feature (ex: `feature/new-login`).
    -   **Ação**: Escaneia seus commits que estão à frente de `develop`.
    -   **Resultado**: Adiciona novas entradas ao `CHANGELOG.md` sob uma seção "Não Lançado".

2.  **Modo de Atualização** (Branches de Release/Main):
    -   **Contexto**: Você está em `release` ou `main`.
    -   **Ação**: Copia o changelog do branch de referência (ex: `develop`).
    -   **Resultado**: Atualiza o cabeçalho com a versão e data atuais.

> **Nota**: O versionamento é gerenciado pelo comando `shepherd deploy`, não pelo `changelog`.

### Geração de Testes Automatizados
```sh
shepherd test gen
```
Escaneia seu projeto em busca de anotações `@ShepherdTag` e `ShepherdPageKey` e gera automaticamente fluxos de teste para o **Shepherd Tag**.
- **Enriquecimento**: Utiliza dados do `.shepherd/shepherd_activity.yaml` para adicionar contexto aos fluxos.
- **Resultado**: Os flows são salvos em `.shepherd/flows/`.

### Geração de Tags
```sh
# Gera classes wrapper de tags a partir das anotações
shepherd tag gen
```
Escaneia seu código em busca de `@ShepherdPageKey` e `@ShepherdTag` para gerar classes wrapper tipadas. Garante que suas chaves de UI coincidam com o contrato de interação definido nas histórias de usuário.

### Gestão de Histórias e Atomic Design
```sh
# Gerenciar Histórias de Usuário
shepherd story add <id> <titulo> <dominio> <descrição>
shepherd story list

# Gerenciar Elementos de Design (Átomos, Moléculas, etc.)
shepherd element add <storyId> <elementId> <titulo> <tipo>
shepherd element list

# Gerenciar Tarefas Ágeis
shepherd task add <storyId> <titulo>
```
Organize seu ciclo de desenvolvimento com princípios de **Atomic Design**. Categorize elementos como `atom`, `molecule`, `organism` ou `token` para guiar a geração inteligente de testes.

### Pipeline de Deploy
```sh
shepherd deploy
```
Automatiza o fluxo completo de release:
-   Atualiza a versão em `pubspec.yaml`
-   Finaliza o `CHANGELOG.md`
-   Cria Pull Requests (com Marmelo Hub via Marmelo MCP, GitHub CLI ou Azure CLI)

> **Comportamento por Branch**:
> -   **develop**: Cria PR para `release`.
> -   **release**: Cria PR para `main`.
> -   **main**: Produção (sem PR).

### Pipeline de Release TBD (Trunk Based Development)
```sh
shepherd flow
```
Executa o fluxo automatizado de release localmente na branch principal (ex: `main`):

1.  **Validações Locais**: Garante que o desenvolvedor está na branch principal e sem alterações pendentes.
2.  **Incremento de Versão**: Solicita a escolha do tipo de incremento (patch, minor, major) ou mantém a versão atual.
3.  **Branch de Release**: Cria e alterna para a branch `release/vX.Y.Z` e atualiza o `pubspec.yaml` (root ou de todos os microfrontends).
4.  **Changelog**: Gera o `CHANGELOG.md` e arquiva o histórico antigo localmente.
5.  **Push & Pull Request**: Comita e faz push da branch de release para o remote origin, criando um Pull Request no **Marmelo Hub** (via Marmelo MCP), **GitHub** (`gh`) ou **Azure DevOps** (`az`).
6.  **Limpeza**: Retorna para a branch principal local mantendo a área de trabalho limpa.

---

## 3. DDD & Gestão de Projetos 🚧 _Desenvolvimento Alpha_

O Shepherd ajuda você a manter uma arquitetura limpa gerenciando domínios, responsáveis e verificações de saúde.

### Análise de Saúde de Domínio
```sh
shepherd analyze
```
Verifica seu projeto em busca de violações arquiteturais, responsáveis ausentes ou problemas de estrutura.

### Gestão de Domínio
```sh
# Configurar domínios e responsáveis interativamente
shepherd config

# Adicionar um responsável a um domínio específico
shepherd add-owner <domínio>
```

### Persistência
```sh
shepherd export-yaml
```
Exporta todos os domínios e responsáveis registrados para `devops/domains.yaml`, permitindo que você versione as configurações de estrutura do seu projeto.

---

## 4. Shepherd AI

Faça perguntas sobre seu projeto (ou sobre todo o workspace multi-repo) direto do terminal, com o Gemini.

### Configuração
`marmelo` é um atalho para o mesmo agente: `marmelo`, `marmelo "o que este projeto faz?"`, `marmelo mcp connect`. No chat, `/mcp` lista os servidores MCP e `/exit` sai.

A IA do chat usa os servidores MCP configurados em `~/.shepherd` (Marmelo Hub, Agenda, Drive, Observer e outros). Ela pergunta antes de alterar qualquer coisa (só desta vez, sempre para essa ação, ou não); cancelar, apagar, enviar a outras pessoas e rodar comandos perguntam sempre. `/permissions` lista e revoga o que foi liberado, `--no-tools` desliga as ferramentas e, num repositório do Marmelo Hub, as ferramentas do Hub ficam no dono desse repositório (`--hub-owner` troca). Servidores da pasta `.shepherd/` de um projeto não são abertos pelo chat.

```sh
# Requer uma sessão ativa
shepherd login

# Configura o modelo e a API Key (ou defina a variável de ambiente GEMINI_API_KEY)
shepherd ai config
```

### Uso
```sh
# Pergunta única
shepherd ai "o que este projeto faz?"

# Enviando conteúdo de arquivo via pipe
cat CHANGELOG.md | shepherd ai "resuma as últimas mudanças"

# Chat interativo — rode sem pergunta num terminal de verdade
shepherd ai

# Criar ou alterar arquivos: --plan só planeja, --auto grava sem perguntar
shepherd ai --auto "crie uma landing page no projeto site"

# Limita o contexto (e os arquivos que a IA pode alterar) a alguns projetos
shepherd ai --projects loja,blog "como funciona o checkout?"

# Escolhe o modelo numa pergunta, ou desliga o contexto do workspace
shepherd ai -p ollama -m gemma3:12b --no-rag "explique este erro"
```
Dentro do chat: `/run`, `/plan`, `/auto`, `/fast`, `/model`, `/projects a,b`, `/help`.

#### Como funciona
A IA não roda dentro deste comando: o `shepherd ai` confere o seu login, instala o **motor do Shepherd AI** no primeiro uso (baixado de uma lista assinada e conferido por SHA-256, em `~/.shepherd/bin`) e conversa com ele. `shepherd ai --update-engine` procura uma versão nova agora; `shepherd ai --engine-path` mostra onde ele está. Os outros comandos (`clean`, `changelog`, `deploy`, …) funcionam sem ele.

- **O login é obrigatório** para a IA, mesmo com modelo local: rode `shepherd login` antes. O motor confere a sessão com o Shepherd Union cerca de uma vez por dia e continua funcionando por até 7 dias sem conexão.
- **O seu código fica na sua máquina.** Com modelo local (Ollama) ou chave de API própria, o único tráfego de rede é para o provedor que você escolheu, mais a checagem do login. O motor lê o workspace (projetos do `.shepherd/workspace.yaml`, a Wiki da empresa, `.shepherd/SHEPHERD.md`, skills e specs) localmente.
- **Números de uso** (provedor, modelo, contagem de tokens, duração) são enviados à conta Shepherd da sua empresa para ela ver como a IA é usada. Perguntas, respostas, nomes de arquivo e código nunca são enviados. Desligue com `telemetry: false` em `.shepherd/ai_config.yaml`.

---

## 5. Marmelo Hub & Marmelo MCP

Conecte a Shepherd CLI diretamente ao **Marmelo MCP** (`https://mcp.marmelo.tech/mcp`) via OAuth 2.1 (PKCE no navegador com renovação automática do token) ou usando um token do Marmelo Hub (`mhub_...`):

```sh
# Conectar via OAuth 2.1 no navegador (salva credenciais com permissão 0600)
shepherd hub connect

# Ou conectar com um token do Marmelo Hub
shepherd hub connect --token mhub_...

# Conferir conta conectada e ferramentas MCP disponíveis
shepherd hub whoami
shepherd mcp status

# Gerenciar repositórios, PRs, Actions e deploy no Marmelo Hub
shepherd hub repos --owner marmelotech
shepherd hub info
shepherd hub create meu_app --owner marmelotech --init-remote
shepherd hub prs
shepherd hub pr create --title "feat: nova tela" --base main
shepherd hub pr view 12
shepherd hub runs
shepherd hub logs <run_id> <job>
shepherd hub checks
shepherd hub deploy-detect

# Desconectar e remover credenciais OAuth salvas
shepherd hub disconnect
```

Os comandos `shepherd init --repo hub`, `shepherd flow` e `shepherd deploy` também detectam automaticamente remotes do Marmelo Hub (`https://hub.marmelo.tech/...`, `https://marmelo.tech/...`, `git@hub.marmelo.tech:...`) e criam repositórios e Pull Requests pelo Marmelo MCP.

---

## Documentação

-   [**Guia de Contribuição**](CONTRIBUTING.md): Fluxo de trabalho, padrões de código e configuração.
-   [**Guia de Arquitetura**](doc/ARCHITECTURE.md): DDD, Clean Architecture e estrutura do projeto.

## Licença

MIT © 2026 Vinicius Cruvinel
