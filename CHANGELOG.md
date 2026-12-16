# Changelog 🦅

All notable public changes to the **Kaz Programming Language** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.7.1-stable] - 2026-12-16

### Added
- **Native OS TLS 1.2 / 1.3 HTTPS (`net.http_get` / `net.http_post`):**
  - Full verified HTTPS support using native OS TLS stacks (`dlopen` of system OpenSSL `libssl`/`libcrypto` on Linux; native `winhttp.dll` on Windows x64) with mandatory certificate verification (`SSL_VERIFY_PEER`), OS CA store + optional `KAZ_TLS_CA_FILE`, SNI, DNS & IP SAN validation, 15s timeouts, and `Transfer-Encoding: chunked` decoding — while keeping non-network stripped binaries under 40 KB with zero `libssl` dependency.
- **Hybrid VRAM + CPU/RAM Inference (`kaz_ai`):**
  - Automatic VRAM planner (`82%` of device-local Vulkan VRAM) with explicit overrides (`KAZ_GPU_LAYERS=<0|N|all|auto>`, `KAZ_VRAM_MB=<MB>`) and OOM auto-shrink retry, splitting transformer layers seamlessly between Vulkan GPU and CPU AVX2 with bit-exact greedy parity and live telemetry on `kaz_ai info --hw` and `GET /info`.
- **Language Ergonomics (`L1`–`L4`):**
  - Real string interpolation `"v=${expr}"` supporting arbitrary expressions, nested strings/braces, `\${` literal escaping, `kaz fmt` preservation, and compile-time rejection of unclosed/empty/`void` interpolations.
  - Consistent UTF-8 codepoint iteration across `str_chars(s)`, `str_split(s, "")`, and `for (ch in s)` (1–4 byte Unicode codepoints) while keeping `str_len(s)` / `s.len` as `O(1)` UTF-8 byte length.
  - Exact shortest round-trip IEEE-754 `float` formatting (Linux/Windows parity) plus scientific notation literals (`1e-9`, `1e20`, `2.5E-3`).
  - Non-fatal compiler & `kaz-lsp` (`severity: 2`) semantic warning when a nested block shadows an outer local variable.
- **Native Arch Linux & RPM Packages:**
  - Added official native **Arch Linux (`.pkg.tar.zst`)** and **Fedora/RHEL/openSUSE (`.rpm`)** packages alongside `.deb`, `.tar.gz`, Windows NSIS `.exe`, Windows `.zip`, and `.vsix`.

### Fixed & Hardened
- **Compiler & Runtime Security Hardening (`S1`–`S11`):**
  - Linux ELF64 **PIE (`ET_DYN`) + Full RELRO (`-z relro -z now`) + zero `TEXTREL`** on all compiled binaries.
  - Boxed & runtime type-checked `any` unboxing (`S2`), thread-safe ARC on globals (`S3`), exact `file:line` null dereference panics (`S4`), deep `const` immutability across fields/elements/mutating methods (`S5`), fixed-width integer wrapping (`u8..u32`, `i8..i32`) and full unsigned `u64` semantics (`S6`), malformed manifest/LSP resilience (`S7`), removal of shell-invoking `sys_run` in favor of `sys_exec` (`S8`), and `kaz_ai serve` timeouts/4 MB payload cap/constant-time Bearer auth (`S9`).
- **Windows x64 `> 2 GB` Safetensors / KZM Fix:**
  - Fixed 32-bit `off_t` seek overflow on Win64 (`_fseeki64`/`_ftelli64` + `-D_FILE_OFFSET_BITS=64` + strict bounds checks), guaranteeing byte-for-byte identical `.kzm` packing and KZQ4/KZQ4S quantization on multi-GB MoE models (e.g. `OLMoE-1B-7B`) between Windows 11 and Linux.
- **Windows Installer Safe `PATH` Update:**
  - Fixed NSIS / PowerShell installer `PATH` appending to preserve existing user entries and `REG_EXPAND_SZ` without NSIS's 1024-byte string truncation limit, and excluded internal archive/benchmark directories from release installers (reducing Windows `.exe` setup from 18 MB to 3.5 MB).

---

## [1.7.0-stable] - 2026-12-08

### Added & Completed (Full Self-Hosted Toolchain, Windows x64, LSP & Cross-GPU Vulkan)
- **100% Self-Hosted Native x86-64 AOT Toolchain:**
  - Complete transition to the self-hosted native compiler (`kaz 1.7.0`) for **Linux x86-64** and **Windows x64** (`--target win64`), retiring all legacy VM/host dependencies.
  - Strict static type checking (`i8`..`u64`, `f32`/`float`, exact 64-bit `decimal` with `m` suffix, `array[T]`, `map[K, V]`, `Set[T]`, `struct`/`impl`, algebraic `enum` with exhaustive `match`, `pub` visibility, and DFS circular-import detection).
  - Optimizing IR pipeline (constant folding, copy propagation, DCE, loop bounds-check elimination, leaf inlining) + linear-scan register allocation across 12 GPRs and 14 XMM registers.
  - Deterministic thread-safe **64 KiB Slab + ARC** memory management with `defer` LIFO cleanup, structured `try`/`catch`/`throw`, and configurable active heap ceilings (`heap_set_limit`).
- **Native Windows x64 Support (`--target win64`) & Installers:**
  - Native PE32+ x86-64 binaries (`kaz.exe`, `kaz_ai.exe`, `kaz-lsp.exe`) with full Win32 runtime parity (Winsock2, BCryptGenRandom CSPRNG, pure-C Thompson NFA regex, dynamic Vulkan & SQLite loading).
  - Official Windows NSIS Setup Installer (`kaz-v1.7.0-windows-x64-setup.exe`), Portable `.zip`, Linux `.deb`, and Linux `.tar.gz` packages with verified SHA-256 checksums.
- **Complete Modular Standard Library:**
  - Modular static linking (`libkazrt_core.a`, `libkazrt_db.a`, `libkazrt_ai.a`) keeping standard stripped Linux executables **< 40 KB** with zero unused AI or SQLite dependencies.
  - Full modules: `fs.*` (including streaming handles), UTF-8 `string`, `Set[T]` & array helpers, `json.*`, `regex.*`, `net.*` (TCP/HTTP), `db.*` (SQLite3), ISO-8601 `time.*`, `crypto.*` (CSPRNG, SHA-256, HMAC-SHA256, Base64), and OS concurrency (`thread_spawn`, `Mutex`, `Channel`).
- **Unified Developer CLI & Self-Hosted Language Server (`kaz-lsp`):**
  - Full CLI parity: `kaz new`, `kaz check`, `kaz run`, `kaz build [--target linux|win64] [--release] [-g]`, `kaz fmt [--check]`, and `kaz test [dir|file]`.
  - Exact `file:line` runtime panics on both Linux and Windows, plus DWARF debug symbols (`-g`).
  - Native self-hosted **`kaz-lsp` v1.7.0** (diagnostics, hover, cross-file go-to-definition, document formatting) integrated into the updated **VS Code / Lumina IDE extension v1.7.0**.
- **Sovereign AI Engine (`kaz_ai`) & Cross-Vendor Vulkan 1.1 GPU:**
  - Wave-agnostic Vulkan 1.1 compute shaders (NVIDIA Wave32 + AMD/Intel/llvmpipe Wave8–64) verified with zero Khronos Validation Layer errors and Online Softmax GQA (no fixed 2048-token ceiling).
  - Measured on NVIDIA GTX 1660: **~193–206 tok/s prefill / ~182–191 tok/s decode** on `OLMoE-1B-7B KZQ4S` (native 64-expert MoE, zero CUDA, zero Python), with GPU acceleration available on both Linux and Windows.
- **Hardened Release Binaries & Official Book v1.7.0-stable:**
  - Stripped LTO release binaries with preserved dynamic symbol tables, 64-byte aligned SPIR-V `.rodata`, and verified GPG / Authenticode signing support (zero UPX/packers).
  - Completely rewritten 1:1 mirrored **Official Kaz Book** (Markdown + PDF, EN & PT-BR), Language Guide, and Stdlib Reference with every code block verified against `kaz`.

---

## [1.6.0] - 2026-11-10

### Historical Milestone
- Introduced the `.kzm` model container, KZQ-4/KZQ-4S quantization, initial Vulkan GPU inference prototype, and first edition of the Official Kaz Book & IDE extension.
- Final release prior to completing the 100% self-hosted native AOT transition in `v1.7.0-stable`.

---

## [1.5.0] - 2026-10-20

### Added
- Achieved first self-hosted fixed-point AOT compilation (`stage1 == stage2`) and dynamic heap expansion.
- Updated VS Code / Lumina IDE extension to v1.5.0.

---

## [1.4.0] - 2026-10-12

### Added
- Initial direct x86-64 AOT compilation (`kaz build`) and native support for structs, arrays, strings, and tagged enums.

---

## [1.1.0] - 2026-09-25

### Added
- Project scaffolding (`kaz new`), `kaz.json` manifest discovery, embedded SQLite support, and initial VS Code / Lumina IDE extension.
