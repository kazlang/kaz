# Changelog — Kaz Language Extension (VS Code & Lumina IDE)

## [1.7.3] - 2026-12-20

### Melhorias & Compatibilidade
- Atualizado para a toolchain **Kaz v1.7.3-stable** (`kaz-lsp 1.7.3-stable`).
- Aprimorado isolamento de arquivos por workspace (`rootUri`) e resiliência a mensagens JSON-RPC malformadas no servidor LSP.
- Empacotamento VSIX migrado para utilitário nativo em Kaz puro.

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
