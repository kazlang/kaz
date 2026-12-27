# Kaz 🦅
### Native Self-Hosted Systems Programming Language & Sovereign AI Runtime

<p align="center">
    <img src="assets/kaz_logo_branco.png" width="420" alt="Kaz Logo">
</p>

<p align="center">
    <a href="https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable"><img src="https://img.shields.io/badge/version-1.8.0--stable-purple.svg" alt="Version"></a>
    <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/changelog-v1.8.0--stable-informational.svg" alt="Changelog"></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-KSL--1.0%20(Proprietary)-red.svg" alt="License: KSL-1.0 (Proprietary)"></a>
    <img src="https://img.shields.io/badge/platforms-Linux%20x86__64%20%7C%20Windows%20x64-blue.svg" alt="Platforms">
    <img src="https://img.shields.io/badge/compiler-Self--Hosted%20AOT%20x86--64-brightgreen.svg" alt="Self-Hosted AOT">
</p>

<p align="center">
    <b>🌐 Language / Idioma:</b>
    <b>English</b> |
    <a href="README.pt-BR.md"><b>Português (Brasil)</b></a> |
    <a href="https://kazlang.xyz"><b>Official Website (kazlang.xyz)</b></a>
</p>

---

## About Kaz

**Kaz** is an independent, strongly-typed, compiled systems programming language built around a **100% self-hosted native x86-64 AOT compiler** targeting **Linux x86-64** and **Windows x64**, with deterministic **zero-GC Slab ARC memory management**, a complete batteries-included standard library, a native Language Server (`kaz-lsp`), and a compact cross-vendor **CPU AVX2 + Vulkan GPU AI inference engine** (`kaz_ai`, `.kzm`) with zero CUDA or Python dependencies.

> 🔒 **Kaz Software License 1.0 (`KSL-1.0`):** Closed-source proprietary software, free to download and use to build personal or commercial applications (you own 100% of your compiled output). Redistribution, modification, or reverse engineering of the Kaz toolchain is prohibited without written authorization. See [LICENSE](LICENSE) for full terms. Binary release artifacts are published under [GitHub Releases](https://github.com/kazlang/kaz/releases).

---

## Key Capabilities (`v1.8.0-stable`)

- **Self-Hosted Native x86-64 AOT Compiler (`kaz`):** Static type checking with `file:line:col` diagnostics, typed TAC/CFG optimizer, linear-scan register allocation, and native compilation for **Linux ELF64 (PIE + Full RELRO)** and **Windows PE32+ (`--target win64`)** producing stripped binaries **< 40 KB** with modular runtime linking.
- **Deterministic Zero-GC Memory:** Thread-safe deterministic ARC backed by a 64 KiB Slab Allocator, `defer` LIFO cleanup, structured `try`/`catch`/`throw`, and configurable active heap ceilings (`heap_set_limit`).
- **Expressive Type System, Generics & Closures:** Fixed-width integers (`i8`..`u64`), `f32`/`float`, exact 64-bit **`decimal`** (scale 10⁴, `19.95m` suffix), UTF-8 `string` with `"v=${expr}"` interpolation, native **slices** (`a[start:end]`, `buf_slice`), compile-time **generics** (`struct`/`enum`/`function`/`impl`), **`Option[T]`/`Result[T, E]` + `?`**, ARC-managed **closures** (`fn(T): U`), `array[T]`, `map[K, V]`, `Set[T]`, and `pub` encapsulation.
- **Complete Modular Standard Library:** Filesystem, streaming & atomic storage (`fs.*`/`file_pread`/`file_pwrite`/`file_sync`/`file_lock`/`fs_rename`), zero-shell piped `proc_run`, UTF-8 codepoint strings, collections, JSON (`json.*`), Regex (`regex.*`), TCP & native OS TLS 1.2/1.3 HTTP/HTTPS (`net.*`), embedded SQLite (`db.*`), ISO-8601 `time.*`, CSPRNG + SHA-256 + HMAC-SHA256 (`crypto.*`), and OS concurrency (`thread_spawn`, `Mutex`, `Channel`).
- **Unified Developer Tooling & `kmod`:** `kaz new` (`kaz.json`), `kaz check`, `kaz run`, `kaz build [--target linux|win64] [--release] [-g]`, `kaz fmt [--check]`, `kaz test [dir|file]`, and SHA-256-verified local modules (`kaz mod init|add|list|verify`, `import "kmod:..."`).
- **Native Language Server (`kaz-lsp`) & IDE Extension:** Real-time diagnostics (including shadowing warnings), hover, cross-file & `kmod` go-to-definition, and document formatting for **VS Code** and **Lumina IDE** ([editors/vscode/](editors/vscode/)).
- **Sovereign Local AI Engine (`kaz_ai`):** Standalone AVX2/FMA + Wave-agnostic Vulkan 1.1 GPU engine (**54 SPIR-V shaders**, Batched Tiled GEMM Prefill, GPU Top-K Sampling, **Hybrid VRAM + CPU/RAM layer offload**), native pure-C **GGUF v2/v3 importer**, `FP8`/`MXFP4`, **Quantization v2 (`imatrix`, `KZQ4A`, `KZQ6`, `KZQ8`)**, **native zero-Python LoRA/QLoRA training (`kaz_ai lora-train`)**, Gemma 2/3, DeepSeek-V3 MLA, and OpenAI-compatible HTTP streaming (`/v1/chat/completions`, `/v1/models`).

---

## Installation (`v1.8.0-stable`)

### Linux (`x86_64`)

**Option 1 — One-line installer (installs to `~/.kaz/`):**
```bash
curl -fsSL https://raw.githubusercontent.com/kazlang/kaz/main/install.sh | bash
```

**Option 2 — Debian / Ubuntu (`.deb`):**
Download `kaz_1.8.0-stable_amd64.deb` from [Releases](https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable) or [kazlang.xyz](https://kazlang.xyz) and run:
```bash
sudo dpkg -i kaz_1.8.0-stable_amd64.deb
```

**Option 3 — Arch Linux (`.pkg.tar.zst`):**
```bash
sudo pacman -U kaz-1.8.0-stable-x86_64.pkg.tar.zst
```

**Option 4 — Fedora / RHEL / openSUSE (`.rpm`):**
```bash
sudo rpm -Uvh kaz-1.8.0-stable.x86_64.rpm
```

**Option 5 — Portable Tarball (`.tar.gz`):**
```bash
tar -xzf kaz-1.8.0-stable-linux-x86_64.tar.gz
cd kaz-1.8.0-stable-linux-x86_64 && ./install.sh
```

> **Linux build prerequisites for compiling `.kaz` programs:** `nasm`, `binutils` (`ld`), and `libsqlite3-dev` (only if using `db.*`).

### Windows (`x64`)

**Option 1 — Graphical Setup Installer (Recommended):**
Download and run `kaz-v1.8.0-stable-windows-x64-setup.exe` from [Releases](https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable) or [kazlang.xyz](https://kazlang.xyz).

**Option 2 — PowerShell one-line installer (installs to `%USERPROFILE%\.kaz\`):**
```powershell
irm https://raw.githubusercontent.com/kazlang/kaz/main/install.ps1 | iex
```

**Option 3 — Portable Archive (`.zip`):**
Extract `kaz-1.8.0-stable-windows-x86_64.zip` and run `install.bat` or `.\install.ps1`.

### Uninstalling

- **Linux:** `./uninstall.sh` (or `sudo dpkg -r kaz`, `sudo pacman -R kaz`, `sudo rpm -e kaz`)
- **Windows:** Run `Uninstall.exe` from the Start Menu, or `.\uninstall.ps1`

---

## Quick Start

Create and run a new project:
```bash
kaz new hello_kaz
cd hello_kaz
kaz check
kaz test
kaz run
kaz build --release -o hello_kaz
```

Or compile a standalone `.kaz` file:
```kaz
enum Status {
    Ok(decimal),
    Err(string)
}

function main() {
    decimal price = 19.95m;
    decimal total = price * 3m;
    Status st = Status::Ok(total);

    match (st) {
        Status::Ok(amount) => {
            println("Kaz v1.8.0-stable | Total: ${amount}");
        }
        Status::Err(msg) => {
            println("Error: ${msg}");
        }
    }
}
```

```bash
kaz run hello.kaz
kaz build --release hello.kaz -o hello
kaz build --target win64 hello.kaz -o hello.exe
```

---

## Official Documentation

All documentation is available in **English** and **Português (Brasil)**:

| Resource | English | Português (Brasil) |
| :--- | :--- | :--- |
| **The Official Kaz Book (Markdown)** | [docs/THE_KAZ_BOOK.md](docs/THE_KAZ_BOOK.md) | [docs/O_LIVRO_KAZ.pt-BR.md](docs/O_LIVRO_KAZ.pt-BR.md) |
| **The Official Kaz Book (PDF v1.8.0-stable)** | [The_Kaz_Programming_Language_Book_v1.8.0-stable.pdf](docs/The_Kaz_Programming_Language_Book_v1.8.0-stable.pdf) | [O_Livro_da_Linguagem_Kaz_v1.8.0-stable.pdf](docs/O_Livro_da_Linguagem_Kaz_v1.8.0-stable.pdf) |
| **Language Reference Guide** | [docs/LANGUAGE_GUIDE.md](docs/LANGUAGE_GUIDE.md) | [docs/LANGUAGE_GUIDE.pt-BR.md](docs/LANGUAGE_GUIDE.pt-BR.md) |
| **Standard Library Reference** | [docs/STDLIB.md](docs/STDLIB.md) | [docs/STDLIB.pt-BR.md](docs/STDLIB.pt-BR.md) |
| **VS Code / Lumina IDE Extension** | [editors/vscode/README.md](editors/vscode/README.md) | [editors/vscode/CHANGELOG.md](editors/vscode/CHANGELOG.md) |
| **Release History** | [CHANGELOG.md](CHANGELOG.md) | [CHANGELOG.md](CHANGELOG.md) |

---

## Links & Ecosystem

- **Official Website & Browser Sandbox:** [https://kazlang.xyz](https://kazlang.xyz)
- **Download Releases & Checksums:** [https://github.com/kazlang/kaz/releases](https://github.com/kazlang/kaz/releases)
- **Report Issues:** [https://github.com/kazlang/kaz/issues](https://github.com/kazlang/kaz/issues)

---

© 2026 Armando Soares. All rights reserved.
