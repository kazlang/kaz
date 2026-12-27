# Official Kaz Language Guide (v1.8.0-stable) 🦅

> 📚 **Unified Reference:** For the complete 12-chapter book covering the language, standard library, Sovereign AOT compilers, `kaz-lsp`, and `.kzm` AI engine, read **[The Official Kaz Programming Language Book (THE_KAZ_BOOK.md)](THE_KAZ_BOOK.md)** ([Português: O_LIVRO_KAZ.pt-BR.md](O_LIVRO_KAZ.pt-BR.md)).

Welcome to the reference guide for the **Kaz `1.8.0-stable`** programming language — a statically typed, self-hosted systems and AI language compiling directly to native **x86-64 binaries on Linux and Windows (`--target win64`)** with deterministic Slab ARC memory management.

---

## 📑 Table of Contents

1. [Overview & Architecture](#1-overview--architecture)
2. [Basic Syntax & Comments](#2-basic-syntax--comments)
3. [Type System & Literals](#3-type-system--literals)
4. [Variables, Constants & Scoping](#4-variables-constants--scoping)
5. [Operators & Expressions](#5-operators--expressions)
6. [Control Flow](#6-control-flow)
7. [Functions & Entry Point](#7-functions--entry-point)
8. [Structs, Methods (`impl`), Enums & `match`](#8-structs-methods-impl-enums--match)
9. [Arrays, Maps & Sets](#9-arrays-maps--sets)
10. [Exceptions (`try`/`catch`/`throw`) & `defer`](#10-exceptions-trycatchthrow--defer)
11. [Modular Programming (`import` / `pub` / `kaz.json`)](#11-modular-programming-import--pub--kazjson)
12. [Built-in Native Testing (`test`)](#12-built-in-native-testing-test)
13. [Generics, `Option`/`Result`/`?`, Slices & Closures](#13-generics-optionresult-slices--closures)

---

## 1. Overview & Architecture

Kaz v1.8.0-stable is built around four pillars:
- **Self-Hosted Native Pipeline**: Written in Kaz (`compiler/*.kaz`), generating x86-64 NASM assembly linked against modular static C runtimes (`libkazrt_core.a`, `libkazrt_ai.a`, `libkazrt_db.a`) with zero Rust or Cargo dependencies.
- **Strict Static Typing**: Explicit declarations (`type name = value;`), explicit `as` casts, checked `pub` visibility, and exhaustive `match` over enums.
- **Deterministic Slab ARC**: 64 KiB page-aligned slabs with reference counting (`defer` + scope cleanup), zero GC stop-the-world pauses, and configurable `heap_set_limit(bytes)`.
- **Cross-Platform Tooling**: Complete CLI (`kaz build`, `run`, `test`, `check`, `fmt`, `new`) and self-hosted `kaz-lsp` (`1.8.0-stable`) for Linux and Windows x64.

---

## 2. Basic Syntax & Comments

```kaz
// Single-line comment

/*
   Multi-line comment block
*/

function main() {
    println("Hello, Kaz 1.8.0-stable!");
}
```

Statements are terminated with `;`. Explicit conversion with `to_string(...)` (or string interpolation `"v=${x}"`) is used to format numbers into strings.

---

## 3. Type System & Literals

| Type | Description | Example |
| :--- | :--- | :--- |
| `int` / `i64` | 64-bit signed integer (two's complement) | `42`, `-10`, `0xFF`, `0b1010` |
| `u8`..`u64`, `i8`..`i32` | Fixed-width integer types (with checked literals) | `255 as u8`, `1024 as u16` |
| `float` / `double` | 64-bit IEEE-754 floating-point (shortest round-trip formatting) | `3.14159`, `-0.5`, `1e-9` |
| `f32` | 32-bit IEEE-754 single-precision float | `1.5 as f32` |
| `decimal` | Exact fixed-point base-10 (scale $10^4$, 128-bit mul/div) | `12.34m`, `0.05m`, `-1.50m` |
| `bool` | Boolean value | `true`, `false` |
| `char` | Unicode code point | `'A'`, `'\n'` |
| `string` | Immutable length-headed UTF-8 string | `"Kaz"`, `"v=${x}"` |
| `array[T]` | Contiguous dynamic array | `[1, 2, 3]` |
| `map[K, V]` | Native hash map | `{"host": "localhost"}` |
| `Set[T]` | Typed unique-element set | `set_new()` |

```kaz
function main() {
    int count = 42;
    decimal price = 19.95m;
    decimal total = price * 3m;
    float pi = 3.14159;
    bool ok = true;
    string msg = "Total=${total} ok=${ok} pi=${pi}";
    assert(count == 42 && total == 59.85m && msg == "Total=59.85 ok=true pi=3.14159", msg);
}
```

---

## 4. Variables, Constants & Scoping

Variables require an explicit type declaration (`type name = expr;`). Compile-time constants use `const` (`const NAME = expr;` or `const type NAME = expr;`) and cannot be reassigned. Redeclaring a variable in the same scope is a compile-time error; shadowing an outer local variable in a nested block emits a compiler/LSP semantic warning.

```kaz
const string APP_VERSION = "1.8.0-stable";
const int MAX_RETRIES = 3;

function main() {
    int current = 0;
    current += 1;
    {
        int inner = current + 10;
        assert(inner == 11, "block scope failed");
    }
    assert(APP_VERSION == "1.8.0-stable" && MAX_RETRIES == 3, "const check failed");
}
```

---

## 5. Operators & Expressions

- **Arithmetic:** `+`, `-`, `*`, `/`, `%`, compound (`+=`, `-=`, `*=`, `/=`, `%=`), increment/decrement (`++`, `--`).
- **Comparison & Logical:** `==`, `!=`, `<`, `<=`, `>`, `>=`, short-circuit `&&`, `||`, `!`.
- **Bitwise:** `&`, `|`, `^`, `~`, `<<`, `>>` (shifts masked `0..63`), compound (`&=`, `|=`, `^=`, `<<=`, `>>=`).
- **Ternary:** `cond ? expr_true : expr_false`.

```kaz
function main() {
    int age = 20;
    string status = (age >= 18) ? "Adult" : "Minor";
    int mask = (0b1010 | 0b0101) & 0xFF;
    assert(status == "Adult" && mask == 15, "operators failed");
}
```

---

## 6. Control Flow

Kaz supports `if` / `else if` / `else`, `while`, `for..in`, classic C-style `for (init; cond; step)`, `break`, and `continue`.

```kaz
function main() {
    int score = 92;
    string grade = "C";
    if (score >= 90) {
        grade = "A";
    } else if (score >= 80) {
        grade = "B";
    }
    assert(grade == "A", "if check failed");

    array[string] langs = ["Kaz", "C", "NASM"];
    int count = 0;
    for (lang in langs) {
        if (lang == "C") { continue; }
        count++;
    }
    assert(count == 2, "for..in continue failed");

    int sum = 0;
    for (int i = 1; i <= 4; i++) {
        sum += i;
    }
    assert(sum == 10, "classic for failed");
}
```

---

## 7. Functions & Entry Point

Functions are declared with `function name(params): ReturnType { ... }` (`: void` may be omitted). Standalone executables automatically start at `function main()`.

```kaz
function add(int a, int b): int {
    return a + b;
}

function log_pair(string label, int value) {
    println(label + ": " + to_string(value));
}

function main() {
    int res = add(19, 23);
    log_pair("Answer", res);
    assert(res == 42, "add failed");
}
```

---

## 8. Structs, Methods (`impl`), Enums & `match`

Structs define product types; `impl` blocks attach methods with `self`; enums support tagged payloads with exhaustive `match`.

```kaz
struct ServerConfig {
    string host;
    int port;
}

impl ServerConfig {
    function endpoint(self): string {
        return self.host + ":" + to_string(self.port);
    }
}

enum ConnState {
    Connected(int),
    Failed(string)
}

function describe(ConnState st): string {
    match (st) {
        ConnState::Connected(code) => { return "HTTP " + to_string(code); }
        ConnState::Failed(err) => { return "ERR: " + err; }
    }
}

function main() {
    ServerConfig cfg = ServerConfig { host: "127.0.0.1", port: 8080 };
    assert(cfg.endpoint() == "127.0.0.1:8080", "impl method failed");
    assert(describe(ConnState::Connected(200)) == "HTTP 200", "match failed");
}
```

---

## 9. Arrays, Maps & Sets

```kaz
function main() {
    array[int] nums = [3, 1, 2];
    nums.push(4);
    array[int] sorted = arr_sort(nums);
    assert(sorted[0] == 1 && sorted.len == 4, "array failed");

    map[string, int] ports = {"http": 80, "https": 443};
    ports["ssh"] = 22;
    assert(ports["https"] == 443 && ports["ssh"] == 22, "map failed");

    Set[string] tags = set_new();
    set_add(tags, "aot");
    set_add(tags, "aot");
    assert(set_len(tags) == 1 && set_has(tags, "aot"), "set failed");
}
```

---

## 10. Exceptions (`try`/`catch`/`throw`) & `defer`

`try` / `catch` unwinds deterministically, and `defer` executes cleanup blocks in LIFO order on every exit path (normal return or exception).

```kaz
function risky(bool fail): int {
    defer {
        // Always runs before function exits
    }
    if (fail) {
        throw "invalid input";
    }
    return 7;
}

function main() {
    string caught = "";
    try {
        int v = risky(true);
        assert(v == 0, "unreachable");
    } catch (err) {
        caught = to_string(err);
    }
    assert(caught == "invalid input", "try/catch failed");
}
```

---

## 11. Modular Programming (`import` / `pub` / `kaz.json`)

- Split code across files using `import "path/to/mod.kaz";`, `import "mod.kaz" as alias;`, or SHA-256-verified local packages via `import "kmod:name" as alias;` (`kaz mod init|add|list|verify`).
- Symbols (`function`, `struct`, `enum`, `const`, `impl` methods) are module-private by default; mark exported symbols with `pub`.
- Project root manifests use `kaz.json`:

```json
{
  "name": "my_app",
  "version": "0.1.0",
  "entry": "src/main.kaz",
  "src_dir": "src"
}
```

Create and manage projects with:
```bash
kaz new my_app
cd my_app
kaz check
kaz test
kaz build --release -o my_app_bin
```

---

## 12. Built-in Native Testing (`test`)

First-class `test "..." { ... }` blocks compile cleanly with `kaz test [dir|file.kaz]`:

```kaz
test "arithmetic and decimal" {
    assert(2 + 2 == 4, "int failed");
    assert(0.1m + 0.2m == 0.3m, "decimal failed");
}
```

---

## 13. Generics, `Option`/`Result`/`?`, Slices & Closures

Kaz `1.8.0-stable` includes zero-cost compile-time monomorphized **generics** (`struct`/`enum`/`function`/`impl`), prelude **`Option[T]` / `Result[T, E]`** with the postfix **`?`** propagation operator, native **slices** (`arr[start:end]`, `str[start:end]`, `buf_slice`), and ARC-managed **closures** (`fn(T): U => ...` or block lambdas):

```kaz
struct Box[T] {
    T value;
}

function map_ints(array[int] xs, fn(int): int f): array[int] {
    array[int] out = [];
    for (x in xs) { out.push(f(x)); }
    return out;
}

function parse_pos(string s): Result[int, string] {
    int n = to_int(s);
    if (n <= 0) { return Result[int, string]::Err("not positive"); }
    return Result[int, string]::Ok(n);
}

function sum_two(string a, string b): Result[int, string] {
    int x = parse_pos(a)?;
    int y = parse_pos(b)?;
    return Result[int, string]::Ok(x + y);
}

function main() {
    Box[string] b = Box[string] { value: "kaz-1.8.0" };
    assert(b.value[:3] == "kaz", "string slice");

    int factor = 3;
    array[int] nums = [1, 2, 3, 4];
    array[int] mid = nums[1:3];
    array[int] scaled = map_ints(mid, fn(int v): int => v * factor);
    assert(scaled.len == 2 && scaled[0] == 6 && scaled[1] == 9, "slice + closure");

    Result[int, string] total = sum_two("10", "32");
    assert(total.is_ok() && total.unwrap_or(0) == 42, "result ?");
}
```
