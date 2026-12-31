# Shepherd

[Português (BR)](README.pt-br.md) | [English](README.md) | [Español](README.es.md)

Motor avanzado de automatización y productividad CLI para Flutter/Dart. Simplifica los flujos de trabajo de desarrollo (clean, deploy, changelog) y une el Design System con las pruebas mediante Atomic Design y Shepherd Tag.

## Instalación

### Vía Homebrew (macOS / Linux)
```sh
brew tap marmelotech/tap && brew install shepherd_cli
```

### Binario Standalone (Cero Dependencias)
```sh
# macOS / Linux
curl -fsSL https://raw.githubusercontent.com/cruvinelrv/shepherd/main/scripts/install.sh | bash

# Windows (PowerShell)
irm https://raw.githubusercontent.com/cruvinelrv/shepherd/main/scripts/install.ps1 | iex
```

### Vía Dart Pub (Global)
```sh
dart pub global activate shepherd
```

> **Consejo:** Homebrew y el binario standalone traen un ejecutable ya listo y no dependen de tu versión de Dart. La instalación con `dart pub global` la reconstruye pub cada vez que se actualiza Dart.
>
> **Solución de problemas:** tras actualizar Dart, `Invalid kernel binary format version (expected …, found …)` no es un error de Shepherd: la copia instalada fue compilada por el Dart anterior. Pub la reconstruye solo en la próxima ejecución (unos segundos, una vez); para hacerlo ya, ejecuta `dart pub global activate shepherd`.

### Como Paquete Dart
Agrega a tu `pubspec.yaml`:

```yaml
dependencies:
  shepherd: ^0.18.0
```

## Contribuyendo & Arquitectura

-   [**Guía de Contribución**](CONTRIBUTING.md): Flujo de trabajo, estándares de código y configuración.
-   [**Guía de Arquitectura**](doc/ARCHITECTURE.md): DDD, Clean Architecture y estructura del proyecto.

---

## Arquitectura de Dominios Shepherd

Shepherd está organizado en dominios principales, cada uno responsable por una parte del flujo de gestión y automatización:

```
+-------------------+
|     Shepherd      |
+-------------------+
         |
         +-----------------------------+
         |                             |
+--------+--------+         +----------+---------+
|    Dominios     |         |     Funciones      |
+-----------------+         +--------------------+
|                 |         |                    |
|  config         |<------->|  Configuración     |
|  deploy         |<------->|  Despliegue        |
|  init           |<------->|  Inicialización    |
|  domains        |<------->|  Lógica de negocio |
|  menu           |<------->|  Menús & CLI UX    |
|  tools          |<------->|  Utilidades        |
|  sync           |<------->|  Sincronización    |
+-----------------+         +--------------------+
```

**Detalles de los dominios:**

- **config**  - Gestiona configuraciones del proyecto, ambientes, usuarios.
- **deploy**  - Gestiona el flujo de despliegue, PRs, versionado.
- **init**    - Onboarding, creación e inicialización de proyectos.
- **domains** - Lógica de negocio, entidades, casos de uso de dominio.
- **menu**    - Menús, navegación y experiencia de usuario en la CLI.
- **tools**   - Utilidades, helpers, servicios auxiliares.
- **sync**    - Sincronización de datos, import/export, integración con base de datos.

> Los dominios se comunican principalmente a través de la capa de dominio y servicios, manteniendo el código modular y fácil de mantener.

---

## Inicio Rápido

Comenzar con Shepherd es fácil, ya sea iniciando un nuevo proyecto o uniéndote a uno existente.

### Inicio Rápido
```sh
# Simplemente ejecuta Shepherd - te guiará a través de la configuración
shepherd
```

Cuando ejecutas Shepherd por primera vez en un proyecto, detecta automáticamente que falta la configuración y presenta opciones:

1.  **Inicializar un nuevo proyecto** - Configurar Shepherd desde cero
2.  **Importar desde proyecto existente** - Importar configuración de un repositorio del equipo

### Modos de Configuración

Si eliges inicializar, seleccionarás un **modo de configuración**:

1.  **Solo Automatización**: Configuración ligera para automatización CI/CD.
    -   Configura: Información del proyecto, ambientes, detalles del usuario
    -   Habilita: comandos `clean`, `changelog`, `deploy`
    -   Omite: Modelado de dominio y gestión de equipo
    
2.  **Configuración Completa**: Gestión completa de proyecto DDD.
    -   Todo del modo Automatización, más:
    -   Registro de dominio y seguimiento de salud
    -   Mapeo de propiedad y responsabilidad del equipo
    -   Menú interactivo para gestión continua

**Resultado**: Genera archivos de configuración (`.shepherd/project.yaml`, `.shepherd/environments.yaml`, etc.)

### Alternativa: Init Directo
```sh
# También puedes ejecutar init directamente
shepherd init
```
**Recomendado para nuevos miembros del equipo.** Este comando sincroniza tu base de datos local con el archivo `devops/domains.yaml` del proyecto, importando todos los dominios y responsables para que estés listo para trabajar inmediatamente.

---

## 1. Automatización & CI/CD

### Limpieza de Proyecto
```sh
# Limpiar todos los proyectos y microfrontends a la vez
shepherd clean

# Limpiar un microfrontend o proyecto específico por nombre
shepherd clean AuthMicrofrontend

# Limpiar solo el proyecto actual
shepherd clean project
```
Útil para mono-repos y arquitecturas de microfrontends donde necesitas ejecutar `flutter clean` en múltiples paquetes.

> **Nota**: Este comando escanea automáticamente `.shepherd/microfrontends.yaml` y `.shepherd/workspace.yaml` para localizar y limpiar todos los microfrontends y proyectos del workspace de forma segura.

### Changelog Automático
```sh
shepherd changelog
```
Gestiona automáticamente tu `CHANGELOG.md` usando dos modos distintos basados en tu rama actual:

1.  **Modo de Generación** (Ramas de Feature):
    -   **Contexto**: Estás trabajando en una feature (ej: `feature/new-login`).
    -   **Acción**: Escanea tus commits que están adelante de `develop`.
    -   **Resultado**: Agrega nuevas entradas a `CHANGELOG.md` bajo una sección "No Lanzado".

2.  **Modo de Actualización** (Ramas de Release/Main):
    -   **Contexto**: Estás en `release` o `main`.
    -   **Acción**: Copia el changelog de la rama de referencia (ej: `develop`).
    -   **Resultado**: Actualiza el encabezado con la versión y fecha actuales.

> **Nota**: El versionado es gestionado por el comando `shepherd deploy`, no por `changelog`.

### Generación de Pruebas Automatizadas
```sh
shepherd test gen
```
Escanea su proyecto en busca de anotaciones `@ShepherdTag` e `ShepherdPageKey` e genera automáticamente flujos de prueba para **Shepherd Tag**.
- **Enriquecimiento**: Utiliza datos de `.shepherd/shepherd_activity.yaml` para añadir contexto a los flujos.
- **Resultado**: Os flows se guardan en `.shepherd/flows/`.

### Generación de Tags
```sh
# Genera clases wrapper de tags a partir de anotaciones
shepherd tag gen
```
Escanea su código en busca de `@ShepherdPageKey` e `@ShepherdTag` para generar clases wrapper tipadas. Asegura que sus claves de UI coincidan con el contrato de interacción definido en las historias de usuario.

### Gestión de Historias y Atomic Design
```sh
# Gestionar Historias de Usuario
shepherd story add <id> <título> <dominio> <descripción>
shepherd story list

# Gestionar Elementos de Diseño (Átomos, Moléculas, etc.)
shepherd element add <storyId> <elementId> <título> <tipo>
shepherd element list

# Gestionar Tareas Ágiles
shepherd task add <storyId> <título>
```
Organice su ciclo de desarrollo con principios de **Atomic Design**. Categorice elementos como `atom`, `molecule`, `organism` o `token` para guiar la generación inteligente de pruebas.

### Pipeline de Deploy
```sh
shepherd deploy
```
Automatiza el flujo completo de release:
-   Actualiza la versión en `pubspec.yaml`
-   Finaliza el `CHANGELOG.md`
-   Crea Pull Requests (con Marmelo Hub vía Marmelo MCP, GitHub CLI o Azure CLI)

> **Comportamiento por Rama**:
> -   **develop**: Crea PR para `release`.
> -   **release**: Crea PR para `main`.
> -   **main**: Producción (sin PR).

### Pipeline de Release TBD (Trunk Based Development)
```sh
shepherd flow
```
Ejecuta el flujo automatizado de release localmente en la rama principal (ej: `main`):

1.  **Validaciones Locales**: Garantiza que el desarrollador está en la rama principal y sin cambios pendientes.
2.  **Incremento de Versión**: Solicita elegir el tipo de incremento (patch, minor, major) o mantiene la versión actual.
3.  **Rama de Release**: Crea y cambia a la rama `release/vX.Y.Z` y actualiza el `pubspec.yaml` (root o de todos los microfrontends).
4.  **Changelog**: Genera el `CHANGELOG.md` y archiva el historial antiguo localmente.
5.  **Push & Pull Request**: Confirma y empuja la rama de release a remote origin, creando un Pull Request en **Marmelo Hub** (vía Marmelo MCP), **GitHub** (`gh`) o **Azure DevOps** (`az`).
6.  **Limpieza**: Regresa a la rama principal local manteniendo el área de trabajo limpia.

---

## 3. DDD & Gestión de Proyectos 🚧 _Desarrollo Alpha_

Shepherd te ayuda a mantener una arquitectura limpia gestionando dominios, responsables y verificaciones de salud.

### Análisis de Salud de Dominio
```sh
shepherd analyze
```
Verifica tu proyecto en busca de violaciones arquitecturales, responsables ausentes o problemas de estructura.

### Gestión de Dominio
```sh
# Configurar dominios y responsables interactivamente
shepherd config

# Agregar un responsable a un dominio específico
shepherd add-owner <dominio>
```

### Persistencia
```sh
shepherd export-yaml
```
Exporta todos los dominios y responsables registrados a `devops/domains.yaml`, permitiéndote versionar las configuraciones de estructura de tu proyecto.

---

## 4. Shepherd AI

Haz preguntas sobre tu proyecto (o sobre todo tu workspace multi-repo) directamente desde la terminal, con Gemini.

### Configuración
`marmelo` es un atajo al mismo agente: `marmelo`, `marmelo "¿qué hace este proyecto?"`, `marmelo mcp connect`. En el chat, `/mcp` lista los servidores MCP y `/exit` sale.

La IA del chat usa los servidores MCP configurados en `~/.shepherd` (Marmelo Hub, Agenda, Drive, Observer y otros). Pregunta antes de cambiar algo (solo esta vez, siempre para esa acción, o no); cancelar, borrar, enviar a otras personas y ejecutar comandos preguntan siempre. `/permissions` lista y revoca lo permitido, `--no-tools` desactiva las herramientas y, en un repositorio de Marmelo Hub, las herramientas del Hub se quedan en el dueño de ese repositorio (`--hub-owner` lo cambia). El chat no abre los servidores de la carpeta `.shepherd/` de un proyecto.

```sh
# Requiere una sesión activa
shepherd login

# Configura el modelo y la API Key (o define la variable de entorno GEMINI_API_KEY)
shepherd ai config
```

### Uso
```sh
# Pregunta única
shepherd ai "¿qué hace este proyecto?"

# Enviando contenido de archivo por pipe
cat CHANGELOG.md | shepherd ai "resume los últimos cambios"

# Chat interactivo — ejecuta sin pregunta en una terminal real
shepherd ai

# Crear o cambiar archivos: --plan solo planifica, --auto escribe sin preguntar
shepherd ai --auto "crea una landing page en el proyecto site"

# Limita el contexto (y los archivos que la IA puede cambiar) a algunos proyectos
shepherd ai --projects loja,blog "¿cómo funciona el checkout?"

# Elige el modelo en una pregunta, o desactiva el contexto del workspace
shepherd ai -p ollama -m gemma3:12b --no-rag "explica este error"
```
Dentro del chat: `/run`, `/plan`, `/auto`, `/fast`, `/model`, `/projects a,b`, `/help`.

#### Cómo funciona
La IA no se ejecuta dentro de este comando: `shepherd ai` comprueba tu sesión, instala el **motor de Shepherd AI** en el primer uso (descargado de una lista firmada y verificado con SHA-256, en `~/.shepherd/bin`) y habla con él. `shepherd ai --update-engine` busca una versión nueva ahora; `shepherd ai --engine-path` muestra dónde está. Los otros comandos (`clean`, `changelog`, `deploy`, …) funcionan sin él.

- **Se requiere iniciar sesión** para la IA, incluso con un modelo local: ejecuta `shepherd login` antes. El motor comprueba la sesión con Shepherd Union aproximadamente una vez al día y sigue funcionando hasta 7 días sin conexión.
- **Tu código se queda en tu máquina.** Con un modelo local (Ollama) o tu propia clave de API, el único tráfico de red es hacia el proveedor que elegiste, más la comprobación de la sesión. El motor lee el workspace (proyectos de `.shepherd/workspace.yaml`, la Wiki de la empresa, `.shepherd/SHEPHERD.md`, skills y specs) localmente.
- **Números de uso** (proveedor, modelo, conteo de tokens, duración) se envían a la cuenta Shepherd de tu empresa para que vea cómo se usa la IA. Nunca se envían preguntas, respuestas, nombres de archivo ni código. Desactívalo con `telemetry: false` en `.shepherd/ai_config.yaml`.

---

## 5. Marmelo Hub & Marmelo MCP

Conecta Shepherd CLI directamente a **Marmelo MCP** (`https://mcp.marmelo.tech/mcp`) mediante OAuth 2.1 (PKCE en el navegador con renovación automática del token) o usando un token de Marmelo Hub (`mhub_...`):

```sh
# Conectar vía OAuth 2.1 en el navegador (guarda credenciales con permisos 0600)
shepherd hub connect

# O conectar usando un token de Marmelo Hub
shepherd hub connect --token mhub_...

# Verificar la cuenta autenticada y las herramientas MCP disponibles
shepherd hub whoami
shepherd mcp status

# Gestionar repositorios, PRs, Actions y despliegue en Marmelo Hub
shepherd hub repos --owner marmelotech
shepherd hub info
shepherd hub create mi_app --owner marmelotech --init-remote
shepherd hub prs
shepherd hub pr create --title "feat: nueva pantalla" --base main
shepherd hub pr view 12
shepherd hub runs
shepherd hub logs <run_id> <job>
shepherd hub checks
shepherd hub deploy-detect

# Desconectar y eliminar credenciales OAuth guardadas
shepherd hub disconnect
```

Los comandos `shepherd init --repo hub`, `shepherd flow` y `shepherd deploy` también detectan automáticamente remotos de Marmelo Hub (`https://hub.marmelo.tech/...`, `https://marmelo.tech/...`, `git@hub.marmelo.tech:...`) y crean repositorios y Pull Requests a través de Marmelo MCP.

---

## Documentación

-   [**Guía de Contribución**](CONTRIBUTING.md): Flujo de trabajo, estándares de código y configuración.
-   [**Guía de Arquitectura**](doc/ARCHITECTURE.md): DDD, Clean Architecture y estructura del proyecto.

## Licencia

MIT © 2026 Vinicius Cruvinel
