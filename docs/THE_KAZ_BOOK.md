# The Kaz Programming Language Book
### *The Official Comprehensive Guide & Technical Reference — Version 1.8.0-stable (Self-Hosted x86-64)*

> **Author:** Armando Soares
> **Target Toolchain:** `kaz` (`1.8.0-stable`, self-hosted x86-64) + `kaz-lsp` + `kaz_ai` + `libkazrt_{core,ai,db}.a`
> **Architecture:** Self-Hosted Compiler (`compiler/*.kaz`: Typed TAC/CFG IR → Optimizer → Linear-Scan RegAlloc → System V / Win64 AOT via NASM + Modular C Runtime)
> **License:** KSL-1.0 (Kaz Software License 1.0 — Proprietary)

---

## Table of Contents

- [Chapter 1: Introduction & Architectural Philosophy](#chapter-1-introduction--architectural-philosophy)
- [Chapter 2: Getting Started & Ecosystem Setup](#chapter-2-getting-started--ecosystem-setup)
- [Chapter 3: Lexical Structure, Primitive Types & Variables](#chapter-3-lexical-structure-primitive-types--variables)
- [Chapter 4: Operators, Expressions & Control Flow](#chapter-4-operators-expressions--control-flow)
- [Chapter 5: Functions, Methods (`impl`), Exceptions & `defer`](#chapter-5-functions-methods-impl-exceptions--defer)
- [Chapter 6: Composite & Algebraic Data Types](#chapter-6-composite--algebraic-data-types)
- [Chapter 7: Modular Programming & Project Configuration](#chapter-7-modular-programming--project-configuration)
- [Chapter 8: Standard Library Reference](#chapter-8-standard-library-reference)
- [Chapter 9: CLI Tooling & Native Unit Testing](#chapter-9-cli-tooling--native-unit-testing)
- [Chapter 10: Self-Hosted AOT Compiler & Bootstrap Sovereignty](#chapter-10-self-hosted-aot-compiler--bootstrap-sovereignty)
- [Chapter 11: Deterministic Slab ARC Memory & Security Guarantees](#chapter-11-deterministic-slab-arc-memory--security-guarantees)
- [Chapter 12: The Sovereign AI Engine (`kaz_ai`, `.kzm` & Cross-GPU Vulkan)](#chapter-12-the-sovereign-ai-engine-kaz_ai-kzm--cross-gpu-vulkan)

---

# Chapter 1: Introduction & Architectural Philosophy

## 1.1 What is Kaz?

**Kaz** is a statically typed, ahead-of-time (AOT) compiled systems and AI programming language written in itself (**self-hosted**). It combines clean C-family ergonomics (`function`, `struct`, `enum`, `match`, `map[K, V]`, `try`/`catch`, `defer`) with deterministic Automatic Reference Counting (ARC) over a 64 KiB slab allocator and a native x86-64 System V ABI code generator.

Kaz compiles directly into standalone native ELF64 (Linux) and PE32+ (Windows x64 via `--target win64`) executables with small footprints (a "Hello, World!" links to **< 40 KB** via `--gc-sections` on Linux), and ships with a unified Language Server (`kaz-lsp`) and native AI/Vulkan inference binary (`kaz_ai`) capable of running quantized dense and Mixture-of-Experts (MoE) LLMs on NVIDIA, AMD, and Intel GPUs without CUDA, ROCm, or Python.

## 1.2 The Four Pillars of Kaz Engineering

1. **Strict Static Safety (`compiler/sema.kaz`):** Every variable, struct field, enum variant, cast, and return path is type-checked before code generation, reporting exact `file:line:col` diagnostics with source carets (`^`).
2. **Native Register-Allocated Speed (`compiler/ir.kaz`, `opt.kaz`, `regalloc.kaz`, `aot_x64.kaz`):** Typed Three-Address Code (TAC) + CFG optimizations (constant folding, copy propagation, DCE, loop bounds-check elimination, leaf inlining) and linear-scan register allocation across 12 GPRs and 14 XMM registers.
3. **Deterministic Zero-GC Memory (`runtime/kazrt_mem.c`):** Thread-safe deterministic ARC backed by a 64 KiB slab allocator (`O(1)` bitmap), Copy-on-Write arrays, explicit arenas, and configurable heap ceilings (`heap_set_limit`).
4. **Bootstrap Sovereignty & Native AI (`bootstrap_sovereign.sh`, `tools/kaz_ai.kaz`, `tools/kaz_lsp.kaz`):** The compiler compiles itself in **~1.4 seconds** with byte-for-byte fixed-point verification (`stage1.asm == stage2.asm`), emitting zero direct Linux `syscall` instructions and linking modularly against `libkazrt_core.a` (plus `libkazrt_db.a` for SQLite and `libkazrt_ai.a` only when AI builtins are referenced).

## 1.3 Real Compilation Architecture

Kaz follows the **Go/Zig single-pipeline model**: there is no separate interpreter or second runtime to drift out of sync. Commands like `kaz run` and `kaz test` compile natively through the exact same AOT pipeline in a fraction of a second and execute the resulting binary directly:

```text
Source (.kaz)
  └─> Lexer & Parser (compiler/lexer.kaz, compiler/parser.kaz)
        └─> Module Graph Loader (compiler/loader.kaz: DFS cycle check, kaz.json, pub)
              └─> Static Semantic Analyzer (compiler/sema.kaz: types, exhaustiveness)
                    └─> Typed IR Lowering (compiler/ir.kaz: TAC + CFG)
                          └─> Optimizer (compiler/opt.kaz: fold, copy-prop, DCE, BCE, inline)
                                └─> Linear-Scan RegAlloc (compiler/regalloc.kaz: 12 GPR, 14 XMM)
                                      └─> x86-64 Emitter (compiler/aot_x64.kaz -> NASM ELF64 / Win64)
                                            └─> nasm + ld / mingw-w64 + libkazrt_{core,ai,db}.a
                                                  └─> Standalone Native Executable
```

> **Note on Retired & Archived Components:** The original Rust bootstrap prototype (`src/`, containing the legacy bytecode VM and Cranelift JIT) has been officially retired from `main` and archived in the immutable Git tag `legacy-rust-v1.6.0`. Experimental prototypes (`compiler/ai/`, early binary ELF/PE writers) live strictly in `archive/experimental/` and are not part of the production compiler.

---

# Chapter 2: Getting Started & Ecosystem Setup

## 2.1 Installation

### Linux (Official Release Tarball or Repository)

Prerequisites on the target machine for native linking: `nasm` and `binutils` (`ld`), plus `gcc` if rebuilding the C runtime from source.

```bash
# Debian / Ubuntu
sudo apt install nasm binutils

# Arch / CachyOS
sudo pacman -S nasm binutils

# Install from an extracted release archive or cloned repository:
./install.sh
```

`install.sh` installs the complete sovereign toolchain into `~/.kaz/` (overridable via `KAZ_HOME` or `--prefix=`):

- `~/.kaz/bin/kaz` (plus `kaz_soberano` symlink) — self-hosted AOT compiler
- `~/.kaz/bin/kaz_ai` (plus `kaz-ai` symlink) — native AI/Vulkan engine
- `~/.kaz/bin/kaz-lsp` — self-hosted JSON-RPC Language Server (`1.8.0-stable`)
- `~/.kaz/lib/libkazrt_core.a`, `libkazrt_ai.a`, and `libkazrt_db.a` — modular C/ARC, AI/Vulkan, and SQLite runtimes
- `~/.kaz/stdlib/` — global standard library modules

### Linux Packages (`.deb`, Arch `.pkg.tar.zst`, Fedora/RPM `.rpm`)

```bash
sudo apt install ./dist/kaz_1.8.0-stable_amd64.deb
```

Official packages (`.deb`, `.pkg.tar.zst`, and `.rpm`) install to `/usr/local/bin/{kaz,kaz_soberano,kaz_ai,kaz-ai,kaz-lsp}`, `/usr/local/lib/kaz/`, and `/usr/local/share/kaz/stdlib/`.

### Windows x64 (`--target win64`)

Native Windows x64 binaries (`kaz.exe`, `kaz_ai.exe`, `kaz-lsp.exe`) and static runtimes (`libkazrt_{core,ai,db}.a`) are generated natively via `kaz build --target win64` (using `nasm -f win64` and `x86_64-w64-mingw32-gcc` with `KAZ_ABI` Win32 shims, WinSock2, WinHTTP TLS 1.3, BCryptGenRandom CSPRNG, and pure-C Thompson NFA regex). On Windows, `install.ps1` / `install.bat` (and the NSIS installer) standardize on `%USERPROFILE%\.kaz\{bin,lib,stdlib}` and update `KAZ_HOME` and `PATH`.

## 2.2 Verifying Your Installation

```bash
kaz --version
# kaz 1.8.0-stable (self-hosted x86-64)

kaz-lsp --version
# kaz-lsp 1.8.0-stable (self-hosted x86-64)

kaz_ai info --hw
# {"vulkan_available":true,"vulkan_device":"...","lora_supported":true,"moe_supported":true}
```

## 2.3 Your First Program: `Hello, World!` and `runoff()`

Create a file named `hello.kaz`:

```kaz
function main() {
    string name = "Kaz";
    int year = 2026;
    runoff("Hello, " + name + " " + to_string(year) + "!");
}
```

Run, check, or build it from **any directory** on your machine:

```bash
# 1. Fast type-check only (no assembly or linking):
kaz check hello.kaz

# 2. Compile to /tmp and execute natively:
kaz run hello.kaz

# 3. Compile to a standalone native binary:
kaz build hello.kaz -o hello
./hello
```

## 2.4 IDE Support & Ecosystem Integration

`editors/vscode/` (`version: 1.8.0`) provides syntax highlighting, snippets, and zero-dependency CommonJS LSP integration (`editors/vscode/extension.js`) communicating with `kaz-lsp` over stdio JSON-RPC for live diagnostics (including variable shadowing warnings), hover signatures, go-to-definition, and `kaz fmt` document formatting. **Architect-Agentic** automatically discovers `~/.kaz/bin/kaz_ai` (and `kaz` in `PATH`) for local Vulkan/AVX2 model inspection, chat, and OpenAI-compatible serving.

---

# Chapter 3: Lexical Structure, Primitive Types & Variables

## 3.1 Comments & Statements

Kaz uses C-style comments (`//` for single-line and `/* ... */` for multi-line blocks), semicolons `;` to terminate statements, and curly braces `{ ... }` for lexical scopes.

## 3.2 Strict Static Type System

Every expression and declaration has a compile-time type verified by `compiler/sema.kaz`:

| Type | Size / Storage | Description | Literal Example |
| :--- | :--- | :--- | :--- |
| `bool` | 64-bit slot (`0`/`1`) | Boolean truth value | `true`, `false` |
| `i8`, `i16`, `i32`, `i64`, `int` | Signed integers (`int` = `i64`) | Fixed-width signed integers with literal range checks | `-42`, `1024` |
| `u8`, `u16`, `u32`, `u64` | Unsigned integers | Fixed-width unsigned integers | `255`, `0` |
| `f32`, `f64`, `float` | IEEE-754 floating point (`float` = `f64`) | Hardware SSE2 scalar floats (`xmm`) | `3.14159`, `-0.5` |
| `decimal` | 64-bit signed fixed-point (scale 10⁴) | Exact 4-decimal fixed-point arithmetic | `19.99m`, `0.075m` |
| `char` | UTF-8 Unicode codepoint | Single character literal | `'A'`, `'\n'` |
| `string` | Length-headed UTF-8 (ARC / `.rodata`) | `O(1)` length + null-terminated for C FFI | `"Hello"` |
| `void` | — | Return type of procedures with no return value | *(omitted return type)* |

## 3.3 Explicit Conversions (`as`)

Kaz forbids silent narrowing or mixed int/float arithmetic. Use the explicit `as` operator:

```kaz
function main() {
    int count = 42;
    float ratio = (count as float) / 4.0;
    u8 byte_val = 300.5 as u8;     // truncates to 44
    i8 signed_b = 300.5 as i8;     // truncates to 44
    int back = ratio as int;       // 10

    assert(back == 10, "float to int cast");
    assert(byte_val == 44, "float to u8 narrowing cast");
    assert(signed_b == 44, "float to i8 narrowing cast");
    runoff("casts ok:", back, byte_val);
}
```

## 3.4 Exact Fixed-Point Arithmetic (`decimal`)

Unlike binary floating point (`0.1 + 0.2 != 0.3`), Kaz provides a built-in **`decimal`** type backed by a **64-bit signed integer with fixed scale 10⁴** (four decimal places) and the **`m`** literal suffix:

```kaz
function main() {
    decimal price = 19.99m;
    decimal qty = 3.00m;
    decimal subtotal = price * qty;      // 59.9700m
    decimal discount = 0.97m;
    decimal total = subtotal - discount; // 59.0000m

    assert(total == 59.00m, "exact decimal math");
    assert((total as int) == 59, "decimal to int");
    runoff("Total:", total);
}
```

## 3.5 Variables, Immutability (`const`), and Scope

Variables are mutable by default; prefix with `const` to make a binding immutable (enforced by `sema.kaz` on assignments, compound assignments, and `++`/`--`):

```kaz
const int MAX_RETRIES = 3;

function main() {
    int attempts = 0;
    attempts = attempts + 1;
    assert(attempts == 1 && MAX_RETRIES == 3, "const and mutable vars");
    runoff("attempts:", attempts, "max:", MAX_RETRIES);
}
```

---

# Chapter 4: Operators, Expressions & Control Flow

## 4.1 Arithmetic, Bitwise, Compound & Short-Circuit Operators

Kaz supports:
- **Arithmetic:** `+`, `-`, `*`, `/`, `%` (supported for both `int` and `float` via hardware/libm `fmod`).
- **Bitwise:** `&`, `|`, `^`, `~`, `<<`, `>>`.
- **Compound Assignments & Inc/Dec:** `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`, `++`, `--`.
- **Comparisons:** `==`, `!=`, `<`, `<=`, `>`, `>=` (typed inline `cmp` for integers, `ucomisd` for floats, `kazrt_str_eq`/`kazrt_str_order` for strings).
- **Short-Circuit Logic:** `&&` and `||` only evaluate the right-hand operand when needed.
- **Ternary Operator:** `cond ? expr_true : expr_false` (both branches must have compatible types).

```kaz
function main() {
    float rem = 7.5 % 2.0;
    int bits = (1 << 4) | 3; // 19
    int acc = 10;
    acc += 5;
    acc++;

    int safe_div = (0 != 0) && ((10 / 0) == 1) ? 99 : 7;
    assert(math.abs(rem - 1.5) < 0.000001, "float modulo");
    assert(bits == 19 && acc == 16 && safe_div == 7, "ops and short-circuit");
    runoff("ops ok:", bits, acc, safe_div);
}
```

## 4.2 Conditional Branching & Loops

Kaz supports `if` / `else if` / `else`, `for (item in col)`, classic C-style `for (init; cond; step)`, and `while`, all with `break` and `continue`:

```kaz
function main() {
    array[int] nums = [10, 20, 30, 40];

    // 1. for..in over array elements
    int sum_in = 0;
    for (n in nums) {
        sum_in += n;
    }

    // 2. Classic C-style for loop (eligible for BCE optimization)
    int sum_idx = 0;
    for (int i = 0; i < nums.len; i = i + 1) {
        sum_idx += nums[i];
    }

    // 3. while loop with continue and break
    int k = 0;
    int odd_sum = 0;
    while (k < 10) {
        k++;
        if (k % 2 == 0) { continue; }
        if (k > 7) { break; }
        odd_sum += k;
    }

    assert(sum_in == 100 && sum_idx == 100 && odd_sum == 16, "loops");
    runoff("loops ok:", sum_in, odd_sum);
}
```

---

# Chapter 5: Functions, Methods (`impl`), Exceptions & `defer`

## 5.1 Functions & Procedures

Functions declare parameter types and an optional `: ReturnType`. Omitting `: ReturnType` declares a `void` procedure. The entry point is `function main()`.

```kaz
function add(int a, int b): int {
    return a + b;
}

function log_pair(string tag, int val) {
    runoff(tag + "=" + to_string(val));
}

function main() {
    int total = add(19, 23);
    assert(total == 42, "add");
    log_pair("total", total);
}
```

The backend implements the full **System V AMD64 ABI**: up to 6 integer/pointer arguments in `rdi..r9`, up to 8 float arguments in `xmm0..xmm7`, and arbitrary additional arguments passed on a 16-byte aligned stack.

## 5.2 Struct Methods with `impl`

Attach methods directly to structs using `impl StructName { ... }` with `self` as the first parameter:

```kaz
struct Vec2 {
    float x;
    float y;
}

impl Vec2 {
    function length_sq(Vec2 self): float {
        return self.x * self.x + self.y * self.y;
    }

    function length(Vec2 self): float {
        return math.sqrt(self.length_sq());
    }
}

function main() {
    Vec2 v = Vec2 { x: 3.0, y: 4.0 };
    assert(math.abs(v.length() - 5.0) < 0.000001, "impl method");
    runoff("len:", v.length());
}
```

## 5.3 Exceptions (`try` / `catch` / `throw`) & Deterministic `defer`

`try`/`catch` catches explicit `throw` statements as well as runtime traps (division by zero, array out-of-bounds, and failed `assert`). `defer { ... }` blocks execute deterministically on normal exit, early `return`, `break`/`continue`, and exception unwinding — while releasing all ARC-managed frames with zero leaks:

```kaz
function guarded_divide(int a, int b): int {
    int steps = 0;
    try {
        defer {
            steps = steps + 1;
        }
        if (b == 0) {
            throw "division by zero";
        }
        return (a / b) + steps;
    } catch (err) {
        assert(err == "division by zero", "caught message");
        return -steps;
    }
}

function main() {
    int ok = guarded_divide(20, 4);
    int err = guarded_divide(20, 0);
    assert(ok == 5 && err == -1, "try/catch/defer");
    runoff("try/defer ok:", ok, err);
}
```

## 5.4 Closures & First-Class Functions (`fn(...)`)

Kaz supports expression lambdas (`fn(int x): int => x + k`), block lambdas (`fn(int x): int { ... }`), and first-class function values (`fn(T): U`). Captured outer variables are stored immutably in ARC-managed closure objects (`KAZ_TAG_CLOSURE`):

```kaz
function apply_twice(fn(int): int f, int x): int {
    return f(f(x));
}

function main() {
    int delta = 5;
    fn(int): int add_delta = fn(int v): int => v + delta;
    assert(apply_twice(add_delta, 10) == 20, "closure capture");
}
```

---

# Chapter 6: Composite & Algebraic Data Types

## 6.1 Typed Structs (`struct`) & Nested Assignment

Struct fields compile to **static `O(1)` byte offsets** (`[obj + 16 + field_idx * 8]`), and Kaz supports arbitrary-depth nested lvalue assignment (`a.b[i].c = v`):

```kaz
struct Leaf {
    array[int] scores;
}

struct Container {
    Leaf leaf;
}

function main() {
    Container box = Container { leaf: Leaf { scores: [10, 20, 30] } };
    box.leaf.scores[1] = 99;
    assert(box.leaf.scores[1] == 99, "nested set");
    runoff("score[1]:", box.leaf.scores[1]);
}
```

## 6.2 Algebraic Tagged Unions (`enum`) & Exhaustive `match`

Zero-payload enum variants are emitted as immutable **`.rodata` singletons** (zero heap allocation, pointer-identity equality). Variants with payloads carry typed fields destructured safely by `match`, whose exhaustiveness is checked statically by `sema.kaz`:

```kaz
enum Shape {
    Point,
    Circle(float),
    Rect(float, float)
}

function area(Shape s): float {
    match (s) {
        Shape::Point => { return 0.0; }
        Shape::Circle(r) => { return 3.14159265 * r * r; }
        Shape::Rect(w, h) => { return w * h; }
    }
    return 0.0;
}

function main() {
    Shape p = Shape::Point;
    Shape r = Shape::Rect(3.0, 4.0);
    Shape c = Shape::Circle(2.0);
    assert(p == Shape::Point, "singleton eq");
    assert(math.abs(area(r) - 12.0) < 0.000001, "rect area");
    assert(area(c) > 12.5, "circle area");
    runoff("areas:", area(p), area(r), area(c));
}
```

## 6.3 Contiguous Dynamic Arrays (`array[T]`)

Arrays store elements contiguously with deterministic ARC, native slice syntax (`arr[start:end]`, `arr[:n]`, `arr[n:]`, also supported on `string` and via `buf_slice`), and Copy-on-Write (CoW) semantics on `.push()` / `.pop()` when aliased (`refcount > 1`):

```kaz
function main() {
    array[string] tags = ["aot", "arc"];
    tags.push("vulkan");
    array[string] sub = tags.slice(0, 2);
    string joined = sub.join("-");

    assert(tags.len == 3, "push len");
    assert(joined == "aot-arc", "slice and join");
    tags.pop();
    assert(tags.len == 2, "pop len");
    runoff("tags:", joined);
}
```

## 6.4 Native Hash Maps (`map[K, V]`)

Maps are native open-addressing hash tables (`KAZ_TAG_MAP`) with full ARC management of keys and values:

```kaz
function main() {
    map[string, int] scores = { "alice": 95, "bob": 88 };
    scores["carol"] = 91;
    scores.set("bob", 90);

    int sum = 0;
    for (k in scores) {
        sum += scores[k];
    }

    assert(scores.len == 3 && scores.has("carol"), "map has/len");
    assert(scores.get("missing", -1) == -1, "map get default");
    assert(sum == 276, "map iteration sum");
    scores.remove("alice");
    assert(scores.len == 2, "map remove");
    runoff("map sum:", sum, "remaining:", scores.len);
}
```

## 6.5 Generics, `Option[T]`, `Result[T, E]` & `?`

Generic `struct`, `enum`, `function`, and `impl` declarations are monomorphized at compile time with zero runtime overhead. The built-in prelude defines `Option[T]` (`Some`/`None`) and `Result[T, E]` (`Ok`/`Err`) with `.is_ok()`, `.is_err()`, `.is_some()`, `.is_none()`, `.unwrap_or(...)`, and the postfix `?` error-propagation operator:

```kaz
struct Pair[K, V] {
    K first;
    V second;
}

function parse_port(string raw): Result[int, string] {
    int p = to_int(raw);
    if (p <= 0) { return Result[int, string]::Err("invalid port"); }
    return Result[int, string]::Ok(p);
}

function load_pair(string host, string port_s): Result[Pair[string, int], string] {
    int p = parse_port(port_s)?;
    return Result[Pair[string, int], string]::Ok(Pair[string, int] { first: host, second: p });
}

function main() {
    Result[Pair[string, int], string] r = load_pair("127.0.0.1", "8080");
    assert(r.is_ok(), "generic result ok");
}
```

---

# Chapter 7: Modular Programming & Project Configuration

## 7.1 Multi-File Architecture & Visibility (`pub`)

The module graph loader (`compiler/loader.kaz`) resolves imports in topological post-order with DFS cycle detection and real namespace isolation:

- **Direct relative import:** `import "utils.kaz";`
- **Aliased namespace import:** `import "math_helpers.kaz" as mh;` → accessed via `mh.fn_name(...)`
- **Bare module / stdlib import:** `import collections;`
- **Built-in namespaces:** `import math;`, `import fs;`, `import crypto;`, `import str;`, `import time;` (resolved natively with zero disk lookup)
- **Export visibility:** Mark symbols `pub function`, `pub struct`, or `pub` methods inside `impl` to expose them across module boundaries; private symbols in modules that declare `pub` exports are rejected at compile time by `sema.kaz`.

## 7.2 Project Manifest (`kaz.json`) & Global `stdlib/` Search

When compiling a file inside a project, `loader.kaz` walks up to **16 parent directories** looking for `kaz.json` to anchor the project root:

```json
{
  "name": "my-kaz-app",
  "version": "0.1.0",
  "entry": "src/main.kaz"
}
```

For bare imports (`import foo;`), the loader searches in order:
1. Current file directory (`foo.kaz`, `foo/mod.kaz`)
2. Project root (`<project_root>/foo.kaz`, `<project_root>/stdlib/foo.kaz`)
3. Local `stdlib/`
4. `$KAZ_STDLIB`, `$KAZ_HOME/stdlib/`, `$HOME/.kaz/stdlib/` (and `%USERPROFILE%\.kaz\stdlib\`, `%LOCALAPPDATA%\Kaz\stdlib\` on Windows), `/usr/local/share/kaz/stdlib/`, and `/usr/share/kaz/stdlib/`.

Create a project scaffold automatically with `kaz new my-kaz-app`, which generates `kaz.json`, `src/main.kaz`, and `tests/test_main.kaz`. Running `kaz check`, `kaz run`, or `kaz build` inside that directory automatically resolves `"entry"` / `"main"` from `kaz.json`.

### Verified Local Modules (`kmod`)

Kaz uses **local, SHA-256-pinned `kmod` packages** (no open public registry). Import modules via `import "kmod:mykit" as mk;` or submodules via `import "kmod:mykit/extra" as ex;`:

```json
{
  "name": "my-kaz-app",
  "version": "0.1.0",
  "entry": "src/main.kaz",
  "mods": {
    "mykit": { "path": "../mykit", "sha256": "<64-char-hex>" }
  }
}
```

Resolution order for `kmod:<name>[/<subpath>]`:
1. `"mods"` section in the project's `kaz.json` (verifying deterministic SHA-256 before loading any `.kaz` file)
2. `<project_root>/mods/<name>/`
3. `$HOME/.kaz/mods/<name>/` (`%USERPROFILE%\.kaz\mods\<name>\` on Windows)

Manage `kmod` packages with `kaz mod init <name>`, `kaz mod add <name> <path>`, `kaz mod list`, and `kaz mod verify`. Module names must match `[A-Za-z0-9_-]+`, and any path-traversal attempt (`..`, `\`, leading `/`) is rejected.

---

# Chapter 8: Standard Library Reference

Every function listed in Sections 8.1–8.9 is **implemented and active today** in `kaz 1.8.0-stable` + `libkazrt_core.a` (plus optional `libkazrt_db.a` for `db.*`). Items in Section 8.10 are part of the **Phase 7 Roadmap**.

## 8.1 Console I/O, CLI, Environment & Process Control

- `runoff(a, b, ...)`, `println(...)`, `print(...)` — typed stdout output (`string`, `int`, `float`, `decimal`, `bool`, `char`).
- `read_line(): string` — reads a line from stdin (managed ARC string), plus binary-safe stdio primitives `stdin_read_line()`, `stdin_read_exact(int n)`, and `stdout_write(string s)`.
- `assert(cond, msg)` — throws a catchable assertion error inside `try`, or exits with status `1` and stderr message.
- `args_len(): int`, `argv(i): string`, `env_get(name): string` — command-line arguments and environment variables.
- `sys_exec(array[string] argv): int` and `proc_run(array[string] argv, string stdin): map[string, any]` — safe pipe-based process execution (`fork` + `execvp` on Linux / `CreateProcessA` on Win64, zero shell injection), returning exit status or `{"rc", "stdout", "stderr"}`.
- `sys_exit(code)`, `sys_getcwd(): string`, `sys_chdir(path): int`.

## 8.2 Type Conversions & Bit-Level Casts

- `to_string(val): string`, `to_int(str): int`, `to_float(val): float`
- `to_char(code): char` / `chr(code)`, `to_char_code(c): int` / `ord(c)`
- `f32_to_bits(float): int`, `f32_from_bits(int): float`, `f64_to_bits(float): int`, `f64_from_bits(int): float`

## 8.3 Mathematics (`math.*` and Builtins)

- Hardware SSE2 / `libm`: `math.sqrt`, `math.pow`, `math.floor`, `math.ceil`, `math.round`, `math.sin`, `math.cos`, `math.tan`, `math.exp`, `math.log`
- Polymorphic `int`/`float`: `abs(x)` / `math.abs(x)`, `min(a, b)` / `math.min(a, b)`, `max(a, b)` / `math.max(a, b)`, `clamp(x, lo, hi)` / `math.clamp(...)`, `lerp(a, b, t)` / `math.lerp(...)`

## 8.4 Strings & `StringBuilder`

- `O(1)` UTF-8 byte length: `s.len` / `str_len(s)`; UTF-8 codepoint iteration (1–4 bytes): `str_chars(s)`, `str_split(s, "")`, and `for (ch in s)`; string interpolation: `"v=${expr}"` (use `\${` for literal `${`)
- Methods & functions: `.substring(a, b)`, `.index_of(sub)`, `.contains(sub)`, `.starts_with(pfx)`, `.ends_with(sfx)`, `.trim()`, `.upper()` / `.lower()`, `.replace(old, new)`, `.split(sep)`, `str_byte_at(s, idx)`, `str_from_char(code)`
- Mutable `O(N)` `StringBuilder`: `sb_new()`, `sb_append(sb, str)`, `sb_append_byte(sb, b)`, `sb_append_int(sb, n)`, `sb_finish(sb): string`

```kaz
function main() {
    int sb = sb_new();
    sb_append(sb, "Kaz-");
    sb_append_int(sb, 2);
    string built = sb_finish(sb);
    assert(built == "Kaz-2" && built.starts_with("Kaz"), "StringBuilder");
    runoff("sb:", built.upper());
}
```

## 8.5 Filesystem (`fs.*` / `file_*`)

- `fs.read(path)` / `file_read(path): string`, `fs.read_bytes(path): array[u8]`
- `fs.write(path, content)` / `file_write(path, content): int`
- `fs.write_bytes(path, array[int] bytes)` / `file_write_bytes(...)`, `fs.append(path, content)`
- `fs.exists(path)` / `file_exists(path): bool`, `fs.remove(path)` / `file_delete(path): int`
- `fs.mkdir(path)`, `fs.rmdir(path)`, `fs.read_dir(path): array[string]`, `fs.copy(src, dst)`, `fs.rename(src, dst)`, `fs.is_dir(path)`, `fs.size(path)`, `fs.stat_size(path)`
- Streaming & atomic storage handles: `file_open(path, mode)`, `file_read_chunk(h, n)`, `file_write_chunk(h, s)`, `file_pread(h, buf, off, len)`, `file_pwrite(h, buf, off, len)`, `file_sync(h)`, `file_truncate(h, size)`, `file_lock(h, excl)`, `file_unlock(h)`, `file_close(h)`

## 8.6 Cryptography & Security (`crypto.*` / `crypto_*`)

- `crypto_sha256(str): string`, `crypto_md5(str): string`, `crypto_hmac_sha256(key, msg): string`
- `crypto_base64_encode(str): string`, `crypto_base64_decode(str): string`
- `crypto_random_bytes(n): array[u8]` — OS CSPRNG (`getrandom` Linux / `BCryptGenRandom` Win64)
- `crypto_const_time_equal(a, b): bool` — timing-attack-resistant comparison

```kaz
function main() {
    string h = crypto_sha256("kaz");
    array[u8] rnd = crypto_random_bytes(16);
    bool eq = crypto_const_time_equal("secret", "secret");
    assert(h.len == 64 && rnd.len == 16 && eq, "crypto builtins");
    runoff("sha256:", h);
}
```

## 8.7 High-Resolution Time (`time_*`)

- `time_now_us(): int`, `time_now_ms(): int`, `time_now_secs(): int`, `sleep_ms(ms)`
- `time_format_iso8601(ms): string`, `time_parse_iso8601(iso): int`

## 8.8 Bounds-Checked Raw Buffers (`buf_*`) & Explicit Arenas (`arena_*`)

Raw buffers allocate heap memory guarded by a `'KAZB'` magic header and byte-length bounds check on every load/store; `buf_free` invalidates the magic header to catch use-after-free immediately:

- `buf_alloc(bytes): int`, `buf_slice(ptr, start, end): int`, `buf_free(ptr): int`
- `buf_load_{u8,u16_le,u32_le,i32_le,i64_le,f32_le,f64_le}(ptr, offset)`
- `buf_store_{u8,u16_le,u32_le,i32_le,i64_le,f32_le,f64_le}(ptr, offset, val)`
- `arena_new(cap): int`, `arena_alloc(a, size): int`, `arena_reset(a)`, `arena_free(a)`
- `heap_used(): int`, `heap_set_limit(bytes)`

```kaz
function main() {
    int buf = buf_alloc(16);
    buf_store_u32_le(buf, 0, 123456);
    buf_store_f64_le(buf, 8, 3.25);
    int v1 = buf_load_u32_le(buf, 0);
    float v2 = buf_load_f64_le(buf, 8);
    buf_free(buf);
    assert(v1 == 123456 && math.abs(v2 - 3.25) < 0.000001, "raw buffer");
    runoff("buf ok:", v1, v2);
}
```

## 8.9 JSON, Regex, Sets, Networking/TLS, Embedded SQLite & Concurrency *(Active in v1.8.0-stable)*

- **`json.*`:** `json_parse(raw): any`, `json_stringify(val): string` (with struct metadata serialization).
- **`regex.*`:** `regex_match(pat, text)`, `regex_find(pat, text)`, `regex_replace(pat, text, repl)` (POSIX `<regex.h>` on Linux, Thompson NFA on Win64).
- **Sets & Array Helpers:** `Set[T]` (`set_new`, `set_add`, `set_has`, `set_remove`, `set_len`, `set_values`), `arr_sort`, `arr_reverse`, `arr_slice`, `arr_join`, `str_chars`, `str_format`, `math.random()`.
- **`net.*`:** `net_http_get`, `net_http_post` (with CRLF guard + verified native OS TLS 1.2/1.3 HTTPS via `dlopen("libssl.so.*")` on Linux and `winhttp.dll` on Windows), `net_tcp_{listen,port,accept,connect,read,write,close}`.
- **`db.*` (`libkazrt_db.a`):** `db_open(path)`, `db_exec(h, sql)`, `db_query(h, sql)`, `db_close(h)`.
- **Concurrency:** `thread_spawn(fn, arg?)`, `thread_join(h)`, `mutex_{new,lock,unlock,free}`, `chan_{new,send,recv,close,free}`.

```kaz
function main() {
    any doc = json.parse("{\"ok\":true,\"ver\":\"1.8.0-stable\"}");
    assert(doc != null && doc["ver"] == "1.8.0-stable", "json");
    assert(regex.match("^v[0-9]+$", "v17"), "regex");

    int conn = db.open(":memory:");
    db.exec(conn, "CREATE TABLE kv (k TEXT, v TEXT);");
    db.exec(conn, "INSERT INTO kv VALUES ('lang', 'kaz');");
    array[map[string, string]] rows = db.query(conn, "SELECT k, v FROM kv;");
    assert(rows.len == 1 && rows[0]["v"] == "kaz", "sqlite");
    db.close(conn);
}
```

## 8.10 Phase 7 Roadmap *(Future Work)*

- Asymmetric cryptography: Ed25519 / X25519 signatures and server-side TLS listeners
- Structured async/await runtime over non-blocking event loops
- Expanded AI ecosystem (`lora-merge`, Multi-LoRA, `moe-prune`, native `pretrain`, multimodal vision encoders)

---

# Chapter 9: CLI Tooling & Native Unit Testing

## 9.1 Active CLI Commands (`kaz` & `kaz-lsp`)

| Command | Action |
| :--- | :--- |
| `kaz build [--target linux\|win64] [--release] [--debug\|-g] [file\|kaz.json] [-o out]` | Compiles to native x86-64 ELF64 or Win64 PE32+ binary (with `--strip-all` or DWARF `.debug_*`) |
| `kaz run [file\|kaz.json] [-- args...]` | Compiles to `/tmp`, executes natively forwarding args, cleans up |
| `kaz check [file\|kaz.json]` | Runs Loader + Parser + Sema type-checking only (resolves `kaz.json` entry if omitted) |
| `kaz test [dir\|file.kaz]` (or `kaz --test`) | Discovers `test_*.kaz` / `*_test.kaz` (or single file) and executes natively |
| `kaz new <name>` | Scaffolds `<name>/kaz.json`, `src/main.kaz`, and `tests/test_main.kaz` |
| `kaz fmt [--check] <file.kaz\|dir>` | Formats Kaz code (4-space, trivia-preserving, idempotent) |
| `kaz <file.kaz> <out.asm>` | Emits optimized x86-64 NASM assembly directly |
| `kaz-lsp [--version\|--help]` | Self-hosted JSON-RPC 2.0 Language Server (`stdin`/`stdout`) |
| `kaz --version` / `kaz --help` | Prints compiler version (`kaz 1.8.0-stable`) and usage |

Runtime panics (`assert`, OOB, division by zero, stack overflow) automatically report exact `file:line` coordinates on `stderr` when unhandled by `try/catch`.

## 9.2 Built-In Native Unit Testing (`test "..." { ... }`)

Tests are first-class language declarations compiled natively when invoked with `kaz test <file.kaz>`:

```kaz
test "arithmetic and decimal precision" {
    assert(2 + 2 == 4, "basic int math");
    assert(0.10m + 0.20m == 0.30m, "exact decimal");
}

test "array and map operations" {
    array[int] xs = [1, 2, 3];
    xs.push(4);
    assert(xs.len == 4 && xs[3] == 4, "array push");

    map[string, int] m = { "a": 10 };
    m["b"] = 20;
    assert(m["a"] + m["b"] == 30, "map sum");
}
```

---

# Chapter 10: Self-Hosted AOT Compiler & Bootstrap Sovereignty

## 10.1 The Phase 5 Self-Hosted Pipeline

The production compiler lives entirely in `compiler/`:

- `token.kaz`, `lexer.kaz` — zero-copy byte scanner with `StringBuilder` string assembly
- `ast.kaz`, `parser.kaz` — arena-allocated AST with fail-fast error tracking
- `loader.kaz` — module graph resolver with DFS cycle detection, `kaz.json`, and `stdlib/` search
- `sema.kaz` — static type checker, literal range validation, enum match exhaustiveness, `pub` enforcement
- `ir.kaz` — typed Three-Address Code (TAC) + Control-Flow Graph (CFG) lowering
- `opt.kaz` — 5 optimization passes:
  1. Constant folding & constant branch folding (`opt_const_fold`)
  2. Copy propagation & temporary coalescing (`opt_copy_prop`)
  3. Jump-chain simplification & Dead Code Elimination (`opt_dce_and_jumps`)
  4. Sound Loop Bounds-Check Elimination (`opt_elim_bounds_checks`)
  5. Small leaf-function inlining (`opt_inline_into_func`)
- `regalloc.kaz` — linear-scan allocator over 12 GPRs (`rcx, rdx, rsi, rdi, r8..r10` caller-saved; `rbx, r12..r15` callee-saved) and 14 XMMs (`xmm2..xmm15`), reserving `rax, r11, rsp, rbp, xmm0, xmm1` as scratch and spilling in `try`/`catch` frames
- `aot_x64.kaz` — System V AMD64 NASM emitter with native 16-byte stack alignment (no `-mstackrealign` hacks), `Cmp + BrIf` fusion, `.rodata` enum singletons, and typed inline comparisons

## 10.2 Modular Linking & Binary Size

The portable C runtime is split into three static libraries compiled with `-ffunction-sections -fdata-sections` and `KAZ_ABI`:
- `libkazrt_core.a`: OS/process (`kazrt_os_*`), slab ARC memory, length-headed strings, maps, sets, `try`/`defer`, math, CSPRNG/crypto, regex, JSON, HTTP/TCP, threads.
- `libkazrt_ai.a`: KZM loader, AVX2/F16C CPU kernels, Vulkan 1.1 GPU engine + embedded SPIR-V shaders, tokenizer, LoRA, HTTP server.
- `libkazrt_db.a`: Modular SQLite3 bridge (linked automatically only when `db_*` calls appear).

Linking with `ld --gc-sections` strips every unreferenced symbol: a standard Linux Kaz executable is **< 40 KB** and contains **zero** Vulkan/AI/SQLite symbols (`vk_syms = 0`, `sqlite_deps = 0`).

## 10.3 Transactional LKG Fixed-Point Bootstrap

`./bootstrap_sovereign.sh` enforces a strict transactional gate:
1. Compiles `libkazrt_core.a`, `libkazrt_ai.a`, and `libkazrt_db.a` in an isolated `/tmp` workspace.
2. Builds `Stage 1` using the verified LKG compiler (`bootstrap/lkg/kaz_soberano.lkg`, verified by `sha256sum -c bootstrap/lkg/SHA256SUMS`).
3. Builds `Stage 2` using `Stage 1` and demands **byte-for-byte identical assembly** (`cmp -s stage1.asm stage2.asm`, or `stage2.asm == stage3.asm` under `--allow-upgrade`).
4. Runs the entire 109-test sovereign suite (`scripts/test_sovereign.sh`, including `lsp:e2e`, `net:tls-https-e2e`, and PIE+Full RELRO checks) and compiles `tools/kaz_ai` and `tools/kaz-lsp`.
5. Only if every check exits `0`, atomically promotes the new binaries.

**Empirical Performance (v1.8.0-stable Verified):**
- Full self-compilation (`./kaz_soberano compiler/main.kaz /tmp/out.asm`): **~1.39 s** (zero direct `syscall` instructions).
- `fib(40)`: **~813 ms** (**5.77×** faster than Phase 4's stack-machine AOT).
- `benches/suite_kaz.kaz` (`fib(26)` + 50k float loop + 10k structs): **~2.2 ms total**.

> **Roadmap Note (Phase 7):** Direct binary ELF64/PE64 emission without external NASM/LD is a future Phase 7+ backend optimization layered onto `aot_x64.kaz`. Windows x64 (`--target win64`) cross-compilation via `scripts/build_win64.sh` is active in v1.8.0-stable.

---

# Chapter 11: Deterministic Slab ARC Memory & Security Guarantees

## 11.1 64 KiB Slab Allocator & Object Layout

Every heap-allocated Kaz object (`string`, `array`, `struct`, `enum` with payload, `map`) in `runtime/kazrt_mem.c` carries a 32-byte prefix immediately before the payload pointer `p`:

```text
[p - 32]  u64 alloc_size     (tracked in s_heap_used for heap_set_limit)
[p - 24]  u32 refcount       (thread-safe deterministic ARC; 0xFFFFFFFF = static .rodata)
[p - 20]  u16 tag            (1=STR, 2=ARR, 3=STRUCT, 4=ENUM, 5=MAP)
[p - 18]  u16 flags          (bit 0: static, bit 1: slab, bit 2: managed_elems)
[p - 16]  u64 len            (O(1) string byte length / map len)
[p -  8]  u64 cap            (capacity / auxiliary)
[p +  0]  payload ...        (null-terminated UTF-8 for strings -> zero-copy C FFI)
```

- **Small Objects (`<= 256 B`):** Served in `O(1)` from **64 KiB slab pages** partitioned into size classes (`64 B`, `128 B`, `192 B`, `256 B`) with a `live_bits` bitmap — avoiding `malloc`/`free` churn in tight struct/string loops.
- **Large Objects (`> 256 B`):** Backed by `calloc`/`realloc`/`free` with an open-addressing pointer set (`KazPtrSet`, load factor `<= 50%`) to validate managed pointers safely during frame unwinding.
- **Zero-Allocation Constants:** String literals and zero-payload enum variants reside in `.rodata` with `refcount = 0xFFFFFFFF`, so `retain` and `release` skip them with a single range check.

## 11.2 Deterministic Cleanup & Zero-Leak Guarantee

The compiler emits precise ARC ownership transfers (`ir_take_owned_for_transfer`, `IrRelease` on statement temporaries, `kazrt_release_frame` on function return and `throw` unwinding), guaranteeing `heap_used()` returns to a **0-byte delta** across loops, `map[k] = v`, `array[Struct]`, `try`/`catch`, and `defer`:

```kaz
struct Item {
    int id;
    string name;
}

function work_step(int n): int {
    array[Item] items = [];
    for (int i = 0; i < 50; i = i + 1) {
        items.push(Item { id: n + i, name: "item_" + to_string(i) });
    }
    return items.len;
}

function main() {
    int warm = work_step(0);
    int h0 = heap_used();
    int total = 0;
    for (int r = 1; r <= 20; r = r + 1) {
        total += work_step(r);
    }
    int h1 = heap_used();
    assert(warm == 50 && total == 1000 && h1 == h0, "zero-leak slab ARC");
    runoff("ARC delta:", h1 - h0);
}
```

## 11.3 Security & Resource Hardening

- **Active Heap Ceiling (`heap_set_limit`):** Cap total managed heap bytes to prevent OOM/DoS attacks in long-running services; exceeding the ceiling triggers a clean abort.
- **Stack Overflow Guard (`kaz_stack_limit`):** Every function prologue checks `rsp` against a 7 MB guard threshold initialized at `_start`.
- **Bounds-Checked Arrays & Raw Buffers:** Out-of-bounds array accesses and `'KAZB'` raw buffer overruns trap deterministically (and can be caught by `try`/`catch`).
- **Safe Process Execution:** `sys_exec(array[string])` invokes `execvp` directly without `/bin/sh` string interpolation.

---

# Chapter 12: The Sovereign AI Engine (`kaz_ai`, `.kzm` & Cross-GPU Vulkan)

## 12.1 Production Architecture (Zero `llama.cpp`, Zero CUDA, Zero ROCm, Zero Python)

Kaz's universal AI stack is built from `tools/kaz_ai.kaz` linked against `runtime/libkazrt_ai.a` into a single standalone **~718 KB** (Linux) / **~819 KB** (Win64) binary (`kaz_ai`):

- **CPU Backend (`kazrt_cpu_engine.c`, `kazrt_cpu_kernels.c`):** Multi-threaded futex thread pool (< 0.5% idle CPU) with AVX2, FMA, and F16C 4-row tiled GEMV kernels, in-place growing KV-cache, and persistent scratch buffers.
- **Cross-Vendor Vulkan 1.1 GPU Backend (`kazrt_vk_core.c`, `kazrt_vk_engine.c`, `runtime/shaders/*.comp`):**
  - **30 embedded 64-byte-aligned SPIR-V shaders** with 1-submit per-token compute graph and automatic **Hybrid VRAM + CPU/RAM layer offload** (`KAZ_GPU_LAYERS`, `KAZ_VRAM_MB`).
  - Online softmax GQA, Sliding Window + Dual RoPE, Llama 3 / YaRN / LongRoPE scaling, and **DeepSeek-V2/V3 MLA** (no fixed 2048-token context ceiling).
  - Subgroup-agnostic shaders using `gl_SubgroupSize` / `gl_SubgroupID` / `gl_SubgroupInvocationID` (plus `VK_EXT_subgroup_size_control` when available), mathematically verified across **Wave32 (NVIDIA)** and **Wave8/16/64 (Intel/AMD/llvmpipe)** with `|ΔNLL| = 0.000000` and **0 Khronos SyncVal hazards**.
- **Universal Architectures, GGUF v2/v3, FP8/MXFP4 & LoRA:** Pure-C **GGUF v2/v3 importer** (`kazrt_gguf.c`, 11 GGML types), SafeTensors `BF16`/`F16`/`F32`/`FP8`/`MXFP4` ingestion, Gemma 1/2/3 (RMSNorm +1, Quad-Norm, GeGLU, softcaps), GPT-NeoX/Pythia/StarCoder2/Falcon, Sparse MoE (up to 256 experts, softmax & sigmoid routing), Unigram/ByteFallback tokenizer, 7 chat templates, dynamic LoRA inference (`lora_load`, `lora_clear`), and native QLoRA/LoRA training (`kaz_ai lora-train` with `--save-every` / `--resume`).

> **Phase 7 Roadmap:** The historical 7-phase `compiler/ai/` prototype is archived under `archive/experimental/`. `lora-merge`, Multi-LoRA, `moe-prune`, native `pretrain`, and multimodal vision encoders are part of **Phase 7**.

## 12.2 The `.kzm` Binary Format (`"KAZM"`)

Models are stored in `.kzm` containers mapped directly with zero-copy `mmap` (`runtime/kazrt_model.c`):

- **64-Byte File Header:**
  - `0x00`: 4-byte magic `"KAZM"`
  - `0x04`: `u32 version`, `0x08`: `u32 arch`, `0x0C`: `u32 layers`, `0x10`: `u32 hidden_dim`, `0x14`: `u32 heads`, `0x18`: `u32 vocab`
  - `0x20`: `u32 tensor_count`
  - `0x28`: `u64 tensor_dir_offset` (array of 128-byte tensor descriptors, indexed at load time into an `O(1)` FNV-1a open-addressing hash table)
  - `0x38`: `u64 data_offset` (64-byte aligned tensor payloads)

## 12.3 KZQ Hardware-Aligned Quantization Formats

Every quantized block encodes **32 weights** with a **2-byte BF16 block scale**:

| `qtype` | Format | Block Size (32 weights) | Effective bpw | Notes |
| :---: | :--- | :---: | :---: | :--- |
| `0` | `F32` | 128 B | 32.0 | Full precision |
| `1` | `BF16` / `F16` | 64 B | 16.0 | Native lossless packing from `.safetensors` |
| `2` | `KZQ8` | 34 B (2B BF16 + 32B int8) | 8.50 | Near-lossless 8-bit (`mode=8`, CPU AVX2 + Vulkan GPU) |
| `8` | `KZQ6` | 26 B (2B FP16 + 24B 6-bit) | 6.50 | High-precision 6-bit (`mode=6`, CPU AVX2 + Vulkan GPU) |
| `7` | `KZQ4A` | 20 B (2B FP16 scale + 2B FP16 min + 16B u4) | 5.00 | Asymmetric FP16 4-bit (`mode=4a`, optimal with `--imatrix`) |
| `3` | `KZQ4` (`KZQ-4B`) | 18 B (2B BF16 + 16B 4-bit) | 4.50 | Standard 4-bit (CPU AVX2 + Vulkan GPU) |
| `4` | `KZQ4S` | 14 B (2B BF16 + 12B 3-bit) | 3.50 | High-compression 3.5-bit (CPU AVX2 + Vulkan GPU) |
| `3+4` | `KZQ-37` | Hybrid 18B / 14B | ~3.7–4.0 | MSE-guided mixed quantization per tensor |
| `5` | `KZQ-2X` | 12 B | 3.00 | Experimental ultra-compact (CPU fallback) |

## 12.4 `kaz_ai` CLI Reference & Verified Benchmarks

```bash
# Import GGUF v2/v3 directly to KZQ4A .kzm (zero llama.cpp / zero Python)
kaz_ai import-gguf ./model-Q4_K_M.gguf model-kzq4a.kzm 4a 8

# Or convert HuggingFace .safetensors (BF16/FP8/MXFP4) with optional imatrix
kaz_ai convert ./hf_model_dir model-kzq4s.kzm 4s 8

# Inspect hardware (Vulkan GPU) or model metadata as JSON
kaz_ai info --hw
kaz_ai info model-kzq4s.kzm

# Interactive / single-prompt inference (KAZ_GPU=0 forces CPU AVX2)
kaz_ai chat model-kzq4s.kzm tokenizer.json "Explain x86-64 System V ABI" 128 0.7

# OpenAI-compatible HTTP server (/v1/chat/completions, /v1/models, /generate)
kaz_ai serve model-kzq4s.kzm tokenizer.json 8080 my_secret_token

# GPU throughput benchmark & perplexity evaluation
kaz_ai bench-gpu model-kzq4s.kzm 16 64
kaz_ai eval-ppl model-kzq4s.kzm tokenizer.json questions.txt - 0
```

**Verified Hardware Results (v1.8.0-stable — NVIDIA GTX 1660, Vulkan 1.1):**
- **OLMoE-1B-7B (`KZQ4S`, 64 experts, top-8 active):** **208.7 tok/s prefill**, **194.3 tok/s decode**
- **Cross-GPU Mathematical Parity (Wave32 GTX 1660 vs. Wave8 `llvmpipe`):** **`|ΔNLL| = 0.000000`**, **0 Vulkan validation / SyncVal errors**.

---

*Built and verified against `kaz 1.8.0-stable (self-hosted x86-64)`. Every ` ```kaz ` code block in this book is validated directly by `scripts/test_doctests.kaz`.*
