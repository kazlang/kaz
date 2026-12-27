# Changelog — Kaz Language Extension (VS Code & Lumina IDE)

## [1.8.0] - 2026-12-27

### Adicionado & Atualizado
- Atualizado para a toolchain **Kaz v1.8.0-stable** (`kaz 1.8.0-stable` e `kaz-lsp 1.8.0-stable`).
- Suporte a Go to Definition (`F12`) em pacotes **`kmod`** (`import "kmod:..." as alias;`) via `kaz-lsp 1.8.0-stable`.
- Destaque sintático atualizado para recursos da série 1.8 (`fn`, `impl`, `pub`, `defer`, `throw`, `as`, `decimal`, `i8..u64`, `f32`, `Set`, `Option`, `Result`, `proc_run`, `file_pread`/`file_pwrite`/`file_sync`/`file_lock`, `buf_slice`, `fs_rename`/`fs_is_dir`/`fs_stat_size`).
- Pacote VSIX construído com `zip -X -D` (compatível com **OpenVSX** e **Visual Studio Marketplace**).

## [1.7.3] - 2026-12-20

### Segurança & Compatibilidade
- Atualizado para a toolchain **Kaz v1.7.3-stable** (LSP self-hosted `kaz-lsp 1.7.3-stable`).
- `kaz-lsp` endurecido com confinamento ao `rootUri` do workspace, rejeição de URIs inválidas (`%00`, UNC remoto), limites estritos de framing `Content-Length` e sobrevivência a payloads JSON-RPC malformados.
- Empacotador VSIX portado para Kaz puro (`scripts/package_vsix.kaz`).

## [1.7.0] - 2026-12-08

### Adicionado
- **Integração LSP nativa (`extension.js` + `kaz-lsp`):**
  - Cliente JSON-RPC 2.0 em CommonJS puro (zero `node_modules`) conectado ao servidor self-hosted `kaz-lsp` v1.7.0.
  - Diagnósticos em tempo real (`textDocument/publishDiagnostics`) sem precisar salvar o arquivo.
  - Hover (`textDocument/hover`), Go to Definition cross-file (`textDocument/definition`) e formatação (`textDocument/formatting`).
  - Novas configurações: `kaz.lsp.enabled` e `kaz.lsp.path`, com descoberta automática de `kaz-lsp` / `kaz-lsp.exe` em `~/.kaz/bin`, `%USERPROFILE%\.kaz\bin`, `/usr/local/bin` e `PATH`.

### Alterado
- Metadados do manifesto VSIX atualizados para a toolchain **Kaz v1.7.0** (100% self-hosted, sem legado Rust).
- Adicionado mapeamento `.js` (`application/javascript`) em `[Content_Types].xml` e `ExtensionKind` atualizado para `ui,workspace`.

## [1.6.0] - 2026-11-10
- Atualização de destaque sintático e snippets para a série 1.6.x.

## [1.5.0] - 2026-10-20
- Suporte a opcodes AOT e builtins estendidos da Milestone 5.
