# Changelog 🦅

All notable public changes to the **Kaz Programming Language** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.8.0-stable] - 2026-12-27

### Added — General-Purpose Language Milestone (Generics, Closures, `Option`/`Result`/`?`, Slices, `kmod`) & Native LoRA / Vulkan Phase 2
- **Compile-Time Monomorphized Generics:** Full support for generic `struct Name[T, U]`, `enum Name[T]`, `function name[T](...)`, and `impl[T] Name[T]` with structural type-argument inference (including `fn(T): U`), zero runtime overhead, and recursion guards.
- **`Option[T]`, `Result[T, E]`, `impl` on `enum` & Postfix `?` Operator:** Built-in prelude `Option[T]` (`Some`/`None`) and `Result[T, E]` (`Ok`/`Err`) with `.is_ok()`/`.is_err()`/`.is_some()`/`.is_none()`/`.unwrap_or(...)` and deterministic `?` error propagation fully integrated with `defer`, `try/catch`, and Slab ARC.
- **First-Class Closures & Lambdas (`fn(...)`):** Expression (`fn(int x): int => ...`) and block (`fn(int x): int { ... }`) lambdas with ARC-managed immutable captures, higher-order functions, and zero-`TEXTREL` PIE + Full RELRO x86-64 codegen on Linux & Win64.
- **Native Slices:** Safe clamped `arr[start:end]` and `str[start:end]` syntax (`[:]`, `[start:]`, `[:end]`) plus atomic `buf_slice(buf, start, end)`.
- **Atomic Storage, Filesystem & Process Pipes:** `file_pread`, `file_pwrite`, `file_sync`, `file_truncate`, `file_lock`/`file_unlock`, `fs_rename`, `fs_is_dir`, `fs_rmdir`, `fs_stat_size`, and zero-shell `proc_run(argv, stdin) -> {"rc", "stdout", "stderr"}` on Linux and Windows x64.
- **Official `kmod` Verified Module System:** Local SHA-256-pinned packages (`import "kmod:<name>[/<subpath>]" as alias;`), CLI management (`kaz mod init|add|list|verify`), anti path-traversal/hijack protection, transitive module resolution, and `kmod` Go to Definition in `kaz-lsp 1.8.0-stable`.
- **Vulkan Phase 2 & Native Zero-Python LoRA Training (`kaz_ai`):**
  - Batched Tiled Shared-Memory GEMM prefill on Vulkan (`2×` to `4.75×` speedup across all formats) + GPU Top-K Sampling + `TCP_NODELAY`.
  - Native zero-Python `kaz_ai lora-train` (analytic backward pass, AdamW, gradient checkpointing, PEFT export) for Dense and Sparse MoE `.kzm` models.
- **Sanitizer & Real-App Validation:** Verified on 3 standalone real-world applications outside the repository (HTTP+JSON+SQLite server, CLI file auditor, reusable `kmod` library) with **ASan + UBSan + LSan (0 leaks)** and **Wine Win64**, plus `136/136` sovereign tests and `96/96` doc-tests.

---

## [1.7.3-stable] - 2026-12-20

### Hardening, Verification & Sovereign Tooling
- **Comprehensive Runtime, TLS & Parser Hardening:**
  - Broad security and stability hardening across the native runtime, OS TLS/HTTPS transport (OpenSSL on Linux, WinHTTP on Windows x64), `kaz_ai serve` HTTP engine, GGUF/tokenizer/LoRA loaders, and `kaz-lsp`.
  - Validated with **AddressSanitizer + UndefinedBehaviorSanitizer**, **ThreadSanitizer** (zero data races), and **2.3M+ libFuzzer executions** across core parsers with zero crashes or hangs.
- **Compiler Alignment & Thread Pool Improvements:**
  - Enforced strict 8-byte alignment on AOT-emitted global `.bss`/`.data` sections and refined thread-pool initialization and concurrency safety.
- **Language Server (`kaz-lsp 1.7.3-stable`) & IDE Extension (`1.7.3`):**
  - Workspace-scoped file access (`rootUri` confinement), strict JSON-RPC framing bounds, and enhanced resilience to malformed client requests.
- **100% Zero-Python / Zero-Rust Toolchain & Verification:**
  - Retired all remaining Python helper scripts from validation and VSIX packaging in favor of pure **Kaz** and **C** native tooling.

---

## [1.7.2-stable] - 2026-12-19

### Added (`kaz_ai` Universal Engine — Zero `llama.cpp`, Zero Python, Zero CUDA, Zero ROCm)
- **Native Pure-C GGUF v2/v3 Importer (`kaz_ai import-gguf`):**
  - Parses GGUF v2/v3 headers and metadata natively in C, synthesizes `__kzm_config__`, `__kzm_tok_config__` (preserving `tokenizer.chat_template`), and `__kzm_gen_config__`, and automatically extracts `<out>.tokenizer.json` (ByteLevel BPE, SentencePiece Metaspace BPE, or Unigram with scores and `added_tokens`).
  - Streaming pure-C dequantizers for **11 GGML quantization types**: `F32`, `F16`, `BF16`, `Q4_0`, `Q4_1`, `Q5_0`, `Q5_1`, `Q8_0`, `Q4_K`, `Q5_K`, and `Q6_K` (`Q2_K`, `Q3_K`, `IQ4_*` fail cleanly as unsupported), with automatic tied `lm_head`, 3D MoE unpack, `attn_qkv` weight & 1D bias splitting, Gemma 2/3 Quad-Norm mapping, and auto-detection of `.gguf` in `kaz_ai pack` and `kaz_ai convert`.
- **Quantization v2 (`imatrix`, `KZQ4A`, `KZQ6`, `KZQ8`):**
  - Added `kaz_ai imatrix <model.kzm> <tokenizer.json> <corpus.txt> <out.imatrix>` (binary `"KZIM"` activation-importance table) and `--imatrix <file>` / `KAZ_IMATRIX` weighted quantization across all modes.
  - Added asymmetric FP16 4-bit **`KZQ4A`** (`mode=4a`), 6-bit **`KZQ6`** (`mode=6`), and 8-bit **`KZQ8`** (`mode=8`) kernels across CPU AVX2/F16C and Wave-agnostic Vulkan 1.1 cooperative compute shaders (now **30 embedded 64-byte aligned SPIR-V shaders**).
- **FP8 (`F8_E4M3`) & MXFP4 (`E2M1 + E8M0`) Checkpoint Ingestion:**
  - Native streaming dequantization during `kaz_ai pack` for HuggingFace FP8 (including block scales `128`/`64`/`32`, non-multiple-of-128 dims, and 3D row-major MoE experts with per-expert scale isolation) and MXFP4 (2D/3D/4D MoE checkpoints such as `gpt-oss`).
- **Universal Architecture & Long-Context Operators (CPU + Vulkan Full-GPU + Hybrid):**
  - **Pack Normalizer:** Fused `qkv_proj` (contiguous & interleaved), fused `gate_up_proj`, 3D MoE unpack, VLM `text_config` / vision-tower filtering, and explicit `head_dim != D / H`.
  - **Parametric Operators:** `RMSNorm +1`, Gemma 2/3 Quad-Norm, `embed_scale`, `query_pre_attn_scalar`, `attn_logit_softcapping` / `final_logit_softcapping`, `GeGLU` (`tanh` & exact `erf`), `LayerNorm`, non-gated MLPs with biases, parallel residual (`GPT-NeoX` / `Pythia` / `Falcon`), and `StarCoder2` (`c_fc`/`c_proj`) aliases.
  - **Long-Context & MLA:** `RoPE` scaling (`llama3`, `yarn`, `linear`, `dynamic`, `longrope`), per-layer Sliding Window Attention + Dual RoPE (Gemma 2/3), and **DeepSeek-V2/V3 Multi-Head Latent Attention (MLA)** with sigmoid MoE routing and `e_score_correction_bias`.
- **Universal Tokenizer, 7 Chat Templates & OpenAI-Compatible API (`kaz_ai serve`):**
  - Longest-match `added_tokens` scanning, SentencePiece Unigram Viterbi DP + `<0xNN>` ByteFallback, and 7 auto-detected chat templates (Llama 3, ChatML/Qwen, Gemma, Mistral, Phi-3, DeepSeek, Harmony) plus `kaz_ai chat --raw` / `--system`.
  - Added `POST /v1/chat/completions` (JSON + SSE streaming, multimodal text parts, `stop` sequences, `raw` mode), `GET /v1/models`, and default `KAZ_MAX_SEQ=4096`.

### Fixed & Hardened
- **Security & Parser Hardening (`kaz_ai`):**
  - Fixed remote `SIGSEGV` in `/v1/chat/completions` JSON parser on malformed inputs, oversized header rejection (`431`/`400`), prompt preservation when clients request `max_tokens: 4096`, `kt_sock_write_all()` full-write loop, and `np == 0` / `next_tok < 0` guards.
  - Hardened GGUF, tokenizer, FP8, `imatrix`, and `quantize` parsers against deeply nested GGUF arrays (depth cap `<= 16`), `uint64_t` dimension wrap-around, truncated payloads/EOF, empty JSON keys (`{"": 1}`), absurd token IDs, and OOB `token_id` / `rot_dim`.
  - Fixed BPE vs Metaspace detection for GGUF-extracted tokenizers containing `▁` or `"Metaspace"` in the vocabulary.
- **CPU KV-Cache & Vulkan Correctness:**
  - CPU KV-cache now grows in-place preserving all prior `0..old_seq-1` context entries instead of resetting past 1792 tokens.
  - Guarded optional `post_attention_layernorm` and non-gated MLP descriptor bindings in Vulkan (0 `VK_LAYER_KHRONOS_validation` errors), fixed MLA LoRA dimension checks, and cached `kazrt_kzm_is_eos`.
- **Uniform `1.7.2-stable` Release Packages:**
  - Standardized all 7 distribution artifacts (`.deb`, `.pkg.tar.zst`, `.rpm`, `.tar.gz`, Windows `.exe` setup, Windows `.zip`, and `.vsix`) to carry the `-stable` version tag consistently.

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
