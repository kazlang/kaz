# Kaz Programming Language — VS Code & Lumina IDE 🦅

Official extension for the **Kaz Programming Language (`v1.8.0-stable`)** — a 100% self-hosted, statically typed systems & sovereign AI language for **Linux x86-64** and **Windows x64**.

Extensão oficial da linguagem de programação **Kaz (`v1.8.0-stable`)** para **VS Code** e **Lumina IDE**.

---

## Features / Recursos

- **Native Self-Hosted Language Server (`kaz-lsp`):** Zero-dependency CommonJS client connecting directly to `kaz-lsp` over JSON-RPC 2.0 stdio:
  - Real-time diagnostics while typing (`didOpen` / `didChange` / `didSave`), including variable shadowing warnings
  - Hover type signatures for functions, structs, enums, methods, and variables
  - Local, cross-file, and `kmod` Go to Definition (`F12`) across `import` and `import "kmod:..."` graphs
  - Document formatting (`Shift+Alt+F`) powered by `kaz fmt`
- **Complete Syntax Highlighting:** Primitive & fixed-width types (`int`, `i8`..`u64`, `f32`, `float`, exact 64-bit `decimal` with `m` suffix, `string` with `"${expr}"` interpolation, `bool`), generics (`struct`/`enum`/`function`/`impl`), `Option[T]`/`Result[T, E]` + `?`, closures (`fn(...)`), slices (`a[start:end]`), collections (`array[T]`, `map[K, V]`, `Set[T]`), `defer`, `try`/`catch`/`throw`, and modular stdlib namespaces (`fs.*`, `json.*`, `regex.*`, `net.*`, `db.*`, `time.*`, `crypto.*`).
- **Smart Snippets:** Fast templates for `main`, `fn`, `struct`, `forin`, `foridx`, and standard library calls.
- **Language Configuration:** Auto-closing brackets/quotes and quick line/block comments (`//`, `/* */`).

## Settings / Configurações

| Setting | Default | Description |
|---|---|---|
| `kaz.lsp.enabled` | `true` | Enables the native `kaz-lsp` Language Server. |
| `kaz.lsp.path` | `""` | Optional explicit path to `kaz-lsp` / `kaz-lsp.exe` (auto-detected in `~/.kaz/bin`, `%USERPROFILE%\.kaz\bin`, `/usr/local/bin`, or `PATH`). |

## Installing the Kaz Toolchain (`v1.8.0-stable`)

To enable live diagnostics, hover, go-to-definition, and formatting, install the **Kaz v1.8.0-stable** toolchain (includes `kaz`, `kaz_ai`, and `kaz-lsp`):

- **Linux (`x86_64`) — One-line installer:**
  ```bash
  curl -fsSL https://raw.githubusercontent.com/kazlang/kaz/main/install.sh | bash
  ```
  Native packages (`.deb`, `.pkg.tar.zst`, `.rpm`, `.tar.gz`) are available at [kazlang.xyz](https://kazlang.xyz) and [GitHub Releases](https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable).
- **Windows (`x64`) — PowerShell or Setup Installer:**
  ```powershell
  irm https://raw.githubusercontent.com/kazlang/kaz/main/install.ps1 | iex
  ```
  Or run the graphical installer `kaz-v1.8.0-stable-windows-x64-setup.exe` from [kazlang.xyz](https://kazlang.xyz) / [GitHub Releases](https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable).

## Links

- **Official Website & Downloads:** [https://kazlang.xyz](https://kazlang.xyz)
- **Official Book & Docs (EN / PT-BR):** [https://kazlang.xyz/book/](https://kazlang.xyz/book/)
- **Releases & Changelog:** [https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable](https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable)
