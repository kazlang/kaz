# Standard Library Reference (Stdlib v1.8.0-stable) 📚

> 📚 **Unified Reference:** For the complete 12-chapter book covering all Standard Library modules, Sovereign AOT compilation, `kaz-lsp`, and the `.kzm` AI engine, read **[The Official Kaz Programming Language Book (THE_KAZ_BOOK.md)](THE_KAZ_BOOK.md)** ([Português: O_LIVRO_KAZ.pt-BR.md](O_LIVRO_KAZ.pt-BR.md)).

Every function documented here is statically compiled into your native binary from `libkazrt_core.a` (plus `libkazrt_db.a` when `db.*` is used, and `libkazrt_ai.a` when `.kzm`/Vulkan AI builtins are used). Both flat builtin names (`json_parse`) and namespace forms (`json.parse`) are supported.

---

## 📑 Available Modules

1. [Console, Binary Stdio & Assertions (`io`)](#1-console-binary-stdio--assertions-io)
2. [Type Conversions (`convert`)](#2-type-conversions-convert)
3. [Mathematics (`math.*` & Builtins)](#3-mathematics-math--builtins)
4. [Strings & `StringBuilder` (`str.*`)](#4-strings--stringbuilder-str)
5. [Arrays & Sets (`arr_*` & `Set[T]`)](#5-arrays--sets-arr_--sett)
6. [Filesystem & Streaming (`fs.*` / `file_*`)](#6-filesystem--streaming-fs--file_)
7. [Cryptography & Security (`crypto.*`)](#7-cryptography--security-crypto)
8. [Regular Expressions (`regex.*`)](#8-regular-expressions-regex)
9. [Networking & HTTP (`net.*`)](#9-networking--http-net)
10. [Embedded SQLite Database (`db.*`)](#10-embedded-sqlite-database-db)
11. [JSON Serialization & Parsing (`json.*`)](#11-json-serialization--parsing-json)
12. [Time & Process Control (`time.*` / `sys_*`)](#12-time--process-control-time--sys_)
13. [Concurrency (`thread_*`, `mutex_*`, `chan_*`)](#13-concurrency-thread_-mutex_-chan_)
14. [Raw Buffers, Arenas & AI Engine (`buf_*`, `arena_*`, `kzm_*`)](#14-raw-buffers-arenas--ai-engine-buf_-arena_-kzm_)

---

## 1. Console, Binary Stdio & Assertions (`io`)

- `println(...args)` / `runoff(...args)`: Prints formatted values to `stdout` with a trailing newline (`runoff` is the canonical Kaz output alias of `println`).
- `print(...args)`: Prints to `stdout` without newline.
- `read_line(): string`: Reads one trimmed line from `stdin` (or `"__TERMIKAZ_EOF__"` on EOF).
- `stdin_read_line(): string`: Binary-safe line reader preserving `\n` (`""` strictly on EOF).
- `stdin_read_exact(int n): string`: Binary-safe read of up to `n` bytes (capped at 16 MiB).
- `stdout_write(string s): int`: Binary-safe write directly to `stdout` + flush (used by JSON-RPC / `kaz-lsp`).
- `assert(bool cond, string msg?)`: Triggers panic `Erro de execucao (<file>:<line>): erro de assertion` (catchable by `try/catch`).

```kaz
function main() {
    print("Status: ");
    println("OK");
    assert(10 + 5 == 15, "math assertion");
}
```

---

## 2. Type Conversions (`convert`)

- `to_string(any v): string`
- `to_int(any v): int`
- `to_float(any v): float`
- `to_char(int code): char` / `to_char_code(char c): int`
- `f32_to_bits(float v): int` / `f32_from_bits(int b): float`
- `f64_to_bits(float v): int` / `f64_from_bits(int b): float`

```kaz
function main() {
    int n = to_int("42");
    float f = to_float("3.5");
    string s = to_string(n);
    assert(n == 42 && f > 3.4 && s == "42", "conversions failed");
}
```

---

## 3. Mathematics (`math.*` & Builtins)

- `math_sqrt(float x)` (`sqrt`), `math_pow(float b, float e)` (`pow`), `math_abs(x)` (`abs`), `math_floor`, `math_ceil`, `math_round`, `math_min`, `math_max`, `math_sin`, `math_cos`, `math_tan`, `math_exp`, `math_log` (also callable via `math.*`).
- `math_random(): float`: OS CSPRNG-backed uniform float in `[0.0, 1.0)`.

```kaz
function main() {
    float r = math.sqrt(81.0);
    float rnd = math.random();
    assert(r == 9.0 && rnd >= 0.0 && rnd < 1.0, "math failed");
}
```

---

## 4. Strings & `StringBuilder` (`str.*`)

- `len(s)` / `str_len(s)` (UTF-8 byte length in $O(1)$), `str_chars(s)` / `str_split(s, "")` / `for (ch in s)` (UTF-8 Unicode codepoints 1–4 bytes), `str_join(arr, sep)`, `str_format(fmt, args)`, `str_split(s, sep)`, `str_trim(s)`, `str_upper(s)`, `str_lower(s)`, `str_replace(s, old, new)`, `str_starts_with(s, pfx)`, `str_ends_with(s, sfx)`, `str_contains(s, sub)`, `str_substring(s, start, end)`, `str_index_of(s, sub)`, `str_byte_at(s, idx)`, `str_from_char(code)`.
- `sb_new()`, `sb_append(sb, s)`, `sb_append_byte(sb, b)`, `sb_append_int(sb, n)`, `sb_finish(sb)`.

```kaz
function main() {
    array[string] parts = str.split("  Kaz,1.7,LSP  ", ",");
    assert(parts.len == 3 && str.trim(parts[0]) == "Kaz", "str failed");
    int sb = sb_new();
    sb_append(sb, "v");
    sb_append_int(sb, 17);
    assert(sb_finish(sb) == "v17", "sb failed");
}
```

---

## 5. Arrays & Sets (`arr_*` & `Set[T]`)

- Arrays (`array[T]`): `arr.push(v)`, `arr.pop()`, `arr.len`, `arr_sort(arr)`, `arr_reverse(arr)`, `arr_remove(arr, idx)`, `arr_insert(arr, idx, val)`, `arr_slice(arr, start, end)`, `arr_join(arr, sep)`.
- Sets (`Set[T]`): `set_new()`, `set_add(s, v)`, `set_has(s, v)`, `set_remove(s, v)`, `set_len(s)`, `set_values(s)`.

```kaz
function main() {
    array[int] a = [5, 2, 8];
    array[int] s = arr_sort(a);
    assert(s[0] == 2 && arr_join(["a", "b"], "-") == "a-b", "arr failed");

    Set[int] uniq = set_new();
    set_add(uniq, 10);
    set_add(uniq, 10);
    set_add(uniq, 20);
    assert(set_len(uniq) == 2 && set_has(uniq, 20), "set failed");
}
```

---

## 6. Filesystem & Streaming (`fs.*` / `file_*`)

- Whole-file & metadata: `fs_read` (`file_read`), `fs_read_bytes`, `fs_write` (`file_write`), `fs_write_bytes` (`file_write_bytes`), `fs_append`, `fs_exists` (`file_exists`), `fs_remove` (`file_delete`), `fs_mkdir`, `fs_rmdir`, `fs_read_dir`, `fs_copy`, `fs_rename`, `fs_is_dir`, `fs_size`, `fs_stat_size`.
- Streaming & atomic storage handles: `file_open(path, mode)`, `file_read_chunk(handle, max_bytes)`, `file_write_chunk(handle, data)`, `file_pread(h, buf, offset, len)`, `file_pwrite(h, buf, offset, len)`, `file_sync(h)`, `file_truncate(h, size)`, `file_lock(h, exclusive)`, `file_unlock(h)`, `file_close(handle)` (also via `fs.*`).

```kaz
function main() {
    assert(!fs.exists("/tmp/__kaz_missing_doc_check__"), "fs_exists failed");
}
```

---

## 7. Cryptography & Security (`crypto.*`)

- `crypto_sha256(s)`, `crypto_md5(s)`, `crypto_hmac_sha256(key, msg)`
- `crypto_base64_encode(s)`, `crypto_base64_decode(s)`
- `crypto_random_bytes(n)`: CSPRNG bytes (`getrandom` Linux / `BCryptGenRandom` Win64)
- `crypto_const_time_equal(a, b)`: Constant-time comparison resistant to timing attacks.

```kaz
function main() {
    string h = crypto.sha256("kaz");
    string mac = crypto.hmac_sha256("secret", "payload");
    assert(len(h) == 64 && len(mac) == 64, "hash length failed");
    assert(crypto.const_time_equal(h, h), "const time failed");
}
```

---

## 8. Regular Expressions (`regex.*`)

Backed by POSIX `<regex.h>` on Linux and a pure-C Thompson NFA engine on Windows (`depth <= 64`, `{m,n}`, character classes, `REG_NOTBOL` and zero-length anchor protection).

- `regex_match(pat, text): bool` (`regex.match`)
- `regex_find(pat, text): string` (`regex.find`)
- `regex_replace(pat, text, repl): string` (`regex.replace`)

```kaz
function main() {
    assert(regex.match("^[a-z]+-[0-9]+$", "kaz-170"), "regex match failed");
    assert(regex.find("[0-9]+", "v1.8.0-stable") == "1", "regex find failed");
    assert(regex.replace("[0-9]+", "v1_2", "X") == "vX_X", "regex replace failed");
}
```

---

## 9. Networking & HTTP (`net.*`)

- HTTP/HTTPS client: `net_http_get(url): string`, `net_http_post(url, body, content_type?): string` (strict CRLF/control-byte header-injection validation + native OS TLS 1.2/1.3 via runtime `dlopen("libssl.so.*")` on Linux and `winhttp.dll` on Windows with mandatory CA verification, SNI, hostname/IP SAN checks, and chunked transfer decoding; TLS errors raise catchable `try/catch` exceptions).
- TCP sockets: `net_tcp_listen(host, port)`, `net_tcp_port(listener)`, `net_tcp_accept(listener)`, `net_tcp_connect(host, port)`, `net_tcp_read(sock, max_bytes)`, `net_tcp_write(sock, data)`, `net_tcp_close(sock)`.

```kaz
function main() {
    // Rejects CRLF injection at protocol validation layer
    string res = net.http_get("http://127.0.0.1\r\nInjected: 1/");
    assert(res == "", "CRLF guard failed");
}
```

---

## 10. Embedded SQLite Database (`db.*`)

Automatically links `libkazrt_db.a` (`-lsqlite3` on Linux, dynamic `sqlite3.dll` on Windows) only when `db_*` calls appear in the program.

- `db_open(path): int`
- `db_exec(handle, sql): int`
- `db_query(handle, sql): array[map[string, string]]`
- `db_close(handle): bool`

```kaz
function main() {
    int conn = db.open(":memory:");
    db.exec(conn, "CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT);");
    db.exec(conn, "INSERT INTO users (name) VALUES ('Armando');");
    array[map[string, string]] rows = db.query(conn, "SELECT id, name FROM users;");
    assert(rows.len == 1 && rows[0]["name"] == "Armando", "db_query failed");
    assert(db.close(conn), "db_close failed");
}
```

---

## 11. JSON Serialization & Parsing (`json.*`)

- `json_parse(raw): any` (`json.parse`): Returns nested `map[string, any]`, `array[any]`, `int`, `float`, `bool`, `string`, or `null` on invalid JSON.
- `json_stringify(val): string` (`json.stringify`): Serializes maps, arrays, structs (`KAZKINDS` metadata), and primitives cleanly.

```kaz
function main() {
    any doc = json.parse("{\"tool\":\"kaz-lsp\",\"ver\":\"1.8.0-stable\",\"ok\":true}");
    assert(doc != null && doc["tool"] == "kaz-lsp" && doc["ok"] == true, "json failed");
    string out = json.stringify(doc);
    assert(str.contains(out, "\"tool\":\"kaz-lsp\""), "stringify failed");
}
```

---

## 12. Time & Process Control (`time.*` / `sys_*`)

- `time_now_us()`, `time_now_ms()`, `time_now_secs()`, `sleep_ms(ms)`
- `time_format_iso8601(ms): string`, `time_parse_iso8601(iso): int` (calendar & leap-year validated)
- `env_get(name)`, `args_len()`, `argv(i)`, `sys_getcwd()`, `sys_chdir(p)`, `sys_exec(argv_arr)`, `proc_run(argv_arr, stdin_str): map[string, any]` (`{"rc", "stdout", "stderr"}`, zero shell), `sys_exit(code)`.

```kaz
function main() {
    string iso = time.format_iso8601(0);
    int parsed = time.parse_iso8601("2026-12-08T12:00:00Z");
    assert(iso == "1970-01-01T00:00:00Z" && parsed > 0, "time iso8601 failed");
}
```

---

## 13. Concurrency (`thread_*`, `mutex_*`, `chan_*`)

- `thread_spawn(fn, arg?)`, `thread_join(handle): int` (compile-time ABI guard rejects `float` parameters and `float`/managed returns).
- `mutex_new()`, `mutex_lock(m)`, `mutex_unlock(m)`, `mutex_free(m)`.
- `chan_new(cap?)`, `chan_send(ch, val)`, `chan_recv(ch)`, `chan_close(ch)`, `chan_free(ch)`.

```kaz
function worker(int x): int {
    return x * 2;
}

function main() {
    int th = thread_spawn(worker, 21);
    int res = thread_join(th);
    assert(res == 42, "thread_join failed");
}
```

---

## 14. Raw Buffers, Arenas & AI Engine (`buf_*`, `arena_*`, `kzm_*`)

- **Tagged Buffers (`buf_*`):** `buf_alloc(bytes)`, `buf_slice(b, start, end)`, `buf_free(b)`, `buf_load_u8`, `buf_load_u16_le`, `buf_load_u32_le`, `buf_load_i32_le`, `buf_load_i64_le`, `buf_load_f32_le`, `buf_load_f64_le`, and `buf_store_*`.
- **Memory Arenas & Limits:** `heap_set_limit(bytes)`, `heap_used()`, `heap_checkpoint()`, `heap_rewind(cp)`, `arena_new(bytes)`, `arena_alloc(a, bytes)`, `arena_reset(a)`, `arena_free(a)`.
- **AI / `.kzm` / Vulkan (`libkazrt_ai.a`):** `model_open`, `model_close`, `kzm_dim`, `kzm_layers`, `kzm_heads`, `kzm_vocab`, `kzm_tensor_ptr`, `kzm_forward_step` (via `cpu_forward_step` / `vk_forward_step`), `mat_vec_mul_auto`, `vec_dot_f32`, `rms_norm_f32`, `silu_mul_f32`, `attn_rope_gqa_f32`, `tokenizer_load`, `tokenizer_encode`, `tokenizer_decode`, `sample_token`, `lora_load`, `vk_init`, `vk_device_name`.

```kaz
function main() {
    int b = buf_alloc(8);
    buf_store_f32_le(b, 0, 2.5);
    assert(buf_load_f32_le(b, 0) == 2.5, "buf f32 failed");
    buf_free(b);
}
```
