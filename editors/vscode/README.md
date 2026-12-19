# Kaz Language Support for Lumina IDE & VS Code 🦅

Extensão oficial da linguagem de programação **Kaz v1.7.2-stable** (toolchain 100% self-hosted) para **Lumina IDE** e **VS Code**.

## Recursos

- **Servidor LSP Nativo (`kaz-lsp`)**: Integração nativa em CommonJS puro (zero dependências externas) com:
  - Diagnósticos em tempo real ao digitar (`didOpen` / `didChange` / `didSave`)
  - Hover com assinatura e tipos de funções, structs, enums e variáveis
  - Go to Definition (`F12`) local e cross-file via `import`
  - Formatação de documento (`Shift+Alt+F`) usando o formatador oficial `kaz fmt`
- **Syntax Highlighting Completo**: Tipos (`int`, `i8`..`u64`, `f32`, `float`, `decimal` com sufixo `m`, `string`, `bool`), `struct`/`impl`, `enum`/`match`, coleções (`array[T]`, `map[K, V]`, `Set[T]`), `defer`, `try/catch/throw` e módulos da stdlib (`fs.*`, `json.*`, `regex.*`, `net.*`, `db.*`, `time.*`, `crypto.*`).
- **Snippets Inteligentes**: Atalhos rápidos para `main`, `fn`, `struct`, `forin`, `foridx` e chamadas da biblioteca padrão.
- **Configuração de Linguagem**: Auto-fechamento de blocos, strings e comentários (`//`, `/* */`).

## Configurações

| Chave | Padrão | Descrição |
|---|---|---|
| `kaz.lsp.enabled` | `true` | Habilita o servidor de linguagem nativo `kaz-lsp`. |
| `kaz.lsp.path` | `""` | Caminho explícito para o executável `kaz-lsp` (opcional; detectado automaticamente em `~/.kaz/bin`, `/usr/local/bin` ou `PATH`). |

## Instalação

- **Marketplace / VSIX:** Instale `kaz-language-1.7.2.vsix` via *Extensions → Install from VSIX...* (ou `code --install-extension kaz-language-1.7.2.vsix`).
- **Com a toolchain Kaz v1.7.2-stable:**
  - **Linux:** `./install.sh` (instala `kaz`, `kaz_ai`, `kaz-lsp` e a extensão no Lumina IDE / VS Code).
  - **Windows:** Execute `kaz-v1.7.2-stable-windows-x64-setup.exe` ou `.\install.ps1`.
