# Referência da Biblioteca Padrão (Stdlib v1.8.0-stable) 📚

> 📚 **Referência Unificada:** Para o livro completo de 12 capítulos cobrindo toda a Biblioteca Padrão, compilação AOT soberana, `kaz-lsp` e motor de IA `.kzm`, leia **[O Livro da Linguagem Kaz (O_LIVRO_KAZ.pt-BR.md)](O_LIVRO_KAZ.pt-BR.md)** ([English: THE_KAZ_BOOK.md](THE_KAZ_BOOK.md)).

Todas as funções aqui documentadas são compiladas estaticamente no seu binário nativo a partir de `libkazrt_core.a` (mais `libkazrt_db.a` quando `db.*` é usado e `libkazrt_ai.a` quando builtins `.kzm`/Vulkan são utilizados). Tanto os nomes planos (`json_parse`) quanto namespaces (`json.parse`) são suportados.

---

## 📑 Módulos Disponíveis

1. [Console, Stdio Binário & Asserções (`io`)](#1-console-stdio-binário--asserções-io)
2. [Conversão de Tipos (`convert`)](#2-conversão-de-tipos-convert)
3. [Matemática (`math.*` & Builtins)](#3-matemática-math--builtins)
4. [Strings & `StringBuilder` (`str.*`)](#4-strings--stringbuilder-str)
5. [Arrays e Conjuntos (`arr_*` & `Set[T]`)](#5-arrays-e-conjuntos-arr_--sett)
6. [Sistema de Arquivos & Streaming (`fs.*` / `file_*`)](#6-sistema-de-arquivos--streaming-fs--file_)
7. [Criptografia & Segurança (`crypto.*`)](#7-criptografia--segurança-crypto)
8. [Expressões Regulares (`regex.*`)](#8-expressões-regulares-regex)
9. [Rede & HTTP (`net.*`)](#9-rede--http-net)
10. [Banco de Dados SQLite Embutido (`db.*`)](#10-banco-de-dados-sqlite-embutido-db)
11. [Serialização & Parsing JSON (`json.*`)](#11-serialização--parsing-json-json)
12. [Tempo & Controle de Processos (`time.*` / `sys_*`)](#12-tempo--controle-de-processos-time--sys_)
13. [Concorrência (`thread_*`, `mutex_*`, `chan_*`)](#13-concorrência-thread_-mutex_-chan_)
14. [Buffers Brutos, Arenas & Motor de IA (`buf_*`, `arena_*`, `kzm_*`)](#14-buffers-brutos-arenas--motor-de-ia-buf_-arena_-kzm_)

---

## 1. Console, Stdio Binário & Asserções (`io`)

- `println(...args)` / `runoff(...args)`: Imprime argumentos formatados em `stdout` com quebra de linha (`runoff` é o alias canônico de `println` em Kaz).
- `print(...args)`: Imprime em `stdout` sem quebra de linha.
- `read_line(): string`: Lê uma linha de `stdin` sem `\r\n` (retorna `"__TERMIKAZ_EOF__"` no EOF).
- `stdin_read_line(): string`: Leitura binária de linha preservando `\n` (`""` somente no EOF).
- `stdin_read_exact(int n): string`: Leitura binária exata de até `n` bytes (teto de 16 MiB).
- `stdout_write(string s): int`: Escrita binária direta em `stdout` com flush (usada pelo JSON-RPC / `kaz-lsp`).
- `assert(bool cond, string msg?)`: Dispara pânico `Erro de execucao (<arquivo>:<linha>): erro de assertion` (capturável por `try/catch`).

```kaz
function main() {
    print("Status: ");
    println("OK");
    assert(10 + 5 == 15, "assertion matematica");
}
```

---

## 2. Conversão de Tipos (`convert`)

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
    assert(n == 42 && f > 3.4 && s == "42", "conversoes falharam");
}
```

---

## 3. Matemática (`math.*` & Builtins)

- `math_sqrt(float x)` (`sqrt`), `math_pow(float b, float e)` (`pow`), `math_abs(x)` (`abs`), `math_floor`, `math_ceil`, `math_round`, `math_min`, `math_max`, `math_sin`, `math_cos`, `math_tan`, `math_exp`, `math_log` (também via `math.*`).
- `math_random(): float`: Número aleatório `[0.0, 1.0)` alimentado pelo CSPRNG do SO.

```kaz
function main() {
    float r = math.sqrt(81.0);
    float rnd = math.random();
    assert(r == 9.0 && rnd >= 0.0 && rnd < 1.0, "math falhou");
}
```

---

## 4. Strings & `StringBuilder` (`str.*`)

- `len(s)` / `str_len(s)` (comprimento em bytes UTF-8 em $O(1)$), `str_chars(s)` / `str_split(s, "")` / `for (ch in s)` (codepoints Unicode UTF-8 de 1 a 4 bytes), `str_join(arr, sep)`, `str_format(fmt, args)`, `str_split(s, sep)`, `str_trim(s)`, `str_upper(s)`, `str_lower(s)`, `str_replace(s, old, new)`, `str_starts_with(s, pfx)`, `str_ends_with(s, sfx)`, `str_contains(s, sub)`, `str_substring(s, start, end)`, `str_index_of(s, sub)`, `str_byte_at(s, idx)`, `str_from_char(code)`.
- `sb_new()`, `sb_append(sb, s)`, `sb_append_byte(sb, b)`, `sb_append_int(sb, n)`, `sb_finish(sb)`.

```kaz
function main() {
    array[string] parts = str.split("  Kaz,1.7,LSP  ", ",");
    assert(parts.len == 3 && str.trim(parts[0]) == "Kaz", "str falhou");
    int sb = sb_new();
    sb_append(sb, "v");
    sb_append_int(sb, 17);
    assert(sb_finish(sb) == "v17", "sb falhou");
}
```

---

## 5. Arrays e Conjuntos (`arr_*` & `Set[T]`)

- Arrays (`array[T]`): `arr.push(v)`, `arr.pop()`, `arr.len`, `arr_sort(arr)`, `arr_reverse(arr)`, `arr_remove(arr, idx)`, `arr_insert(arr, idx, val)`, `arr_slice(arr, start, end)`, `arr_join(arr, sep)`.
- Conjuntos (`Set[T]`): `set_new()`, `set_add(s, v)`, `set_has(s, v)`, `set_remove(s, v)`, `set_len(s)`, `set_values(s)`.

```kaz
function main() {
    array[int] a = [5, 2, 8];
    array[int] s = arr_sort(a);
    assert(s[0] == 2 && arr_join(["a", "b"], "-") == "a-b", "arr falhou");

    Set[int] uniq = set_new();
    set_add(uniq, 10);
    set_add(uniq, 10);
    set_add(uniq, 20);
    assert(set_len(uniq) == 2 && set_has(uniq, 20), "set falhou");
}
```

---

## 6. Sistema de Arquivos & Streaming (`fs.*` / `file_*`)

- Arquivos inteiros e metadados: `fs_read` (`file_read`), `fs_read_bytes`, `fs_write` (`file_write`), `fs_write_bytes` (`file_write_bytes`), `fs_append`, `fs_exists` (`file_exists`), `fs_remove` (`file_delete`), `fs_mkdir`, `fs_rmdir`, `fs_read_dir`, `fs_copy`, `fs_rename`, `fs_is_dir`, `fs_size`, `fs_stat_size`.
- Streaming e storage atômico: `file_open(path, mode)`, `file_read_chunk(handle, max_bytes)`, `file_write_chunk(handle, data)`, `file_pread(h, buf, offset, len)`, `file_pwrite(h, buf, offset, len)`, `file_sync(h)`, `file_truncate(h, size)`, `file_lock(h, exclusive)`, `file_unlock(h)`, `file_close(handle)` (também via `fs.*`).

```kaz
function main() {
    assert(!fs.exists("/tmp/__kaz_missing_doc_check__"), "fs_exists falhou");
}
```

---

## 7. Criptografia & Segurança (`crypto.*`)

- `crypto_sha256(s)`, `crypto_md5(s)`, `crypto_hmac_sha256(key, msg)`
- `crypto_base64_encode(s)`, `crypto_base64_decode(s)`
- `crypto_random_bytes(n)`: Bytes aleatórios CSPRNG (`getrandom` Linux / `BCryptGenRandom` Win64)
- `crypto_const_time_equal(a, b)`: Comparação em tempo constante resistente a timing attacks.

```kaz
function main() {
    string h = crypto.sha256("kaz");
    string mac = crypto.hmac_sha256("chave", "dados");
    assert(len(h) == 64 && len(mac) == 64, "tamanho hash falhou");
    assert(crypto.const_time_equal(h, h), "const time falhou");
}
```

---

## 8. Expressões Regulares (`regex.*`)

Baseado em `<regex.h>` POSIX no Linux e motor Thompson NFA em C puro no Windows (`depth <= 64`, `{m,n}`, classes de caracteres, `REG_NOTBOL` e proteção contra loops zero-length).

- `regex_match(pat, text): bool` (`regex.match`)
- `regex_find(pat, text): string` (`regex.find`)
- `regex_replace(pat, text, repl): string` (`regex.replace`)

```kaz
function main() {
    assert(regex.match("^[a-z]+-[0-9]+$", "kaz-170"), "regex match falhou");
    assert(regex.find("[0-9]+", "v1.8.0-stable") == "1", "regex find falhou");
    assert(regex.replace("[0-9]+", "v1_2", "X") == "vX_X", "regex replace falhou");
}
```

---

## 9. Rede & HTTP (`net.*`)

- Cliente HTTP/HTTPS: `net_http_get(url): string`, `net_http_post(url, body, content_type?): string` (validação rígida contra injeção CRLF / bytes de controle + TLS 1.2/1.3 nativo do SO via `dlopen("libssl.so.*")` no Linux e `winhttp.dll` no Windows com verificação obrigatória de CA, SNI, hostname/IP SAN e decodificação chunked; erros TLS disparam exceções capturáveis via `try/catch`).
- Sockets TCP: `net_tcp_listen(host, port)`, `net_tcp_port(listener)`, `net_tcp_accept(listener)`, `net_tcp_connect(host, port)`, `net_tcp_read(sock, max_bytes)`, `net_tcp_write(sock, data)`, `net_tcp_close(sock)`.

```kaz
function main() {
    // Rejeita injecao CRLF na validacao do protocolo
    string res = net.http_get("http://127.0.0.1\r\nInjected: 1/");
    assert(res == "", "protecao CRLF falhou");
}
```

---

## 10. Banco de Dados SQLite Embutido (`db.*`)

Linka automaticamente `libkazrt_db.a` (`-lsqlite3` no Linux, `sqlite3.dll` dinâmica no Windows) apenas quando há chamadas `db_*` no programa.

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
    assert(rows.len == 1 && rows[0]["name"] == "Armando", "db_query falhou");
    assert(db.close(conn), "db_close falhou");
}
```

---

## 11. Serialização & Parsing JSON (`json.*`)

- `json_parse(raw): any` (`json.parse`): Retorna `map[string, any]`, `array[any]`, `int`, `float`, `bool`, `string`, ou `null` em JSON inválido.
- `json_stringify(val): string` (`json.stringify`): Serializa mapas, arrays, structs (via metadado `KAZKINDS`) e primitivos.

```kaz
function main() {
    any doc = json.parse("{\"tool\":\"kaz-lsp\",\"ver\":\"1.8.0-stable\",\"ok\":true}");
    assert(doc != null && doc["tool"] == "kaz-lsp" && doc["ok"] == true, "json falhou");
    string out = json.stringify(doc);
    assert(str.contains(out, "\"tool\":\"kaz-lsp\""), "stringify falhou");
}
```

---

## 12. Tempo & Controle de Processos (`time.*` / `sys_*`)

- `time_now_us()`, `time_now_ms()`, `time_now_secs()`, `sleep_ms(ms)`
- `time_format_iso8601(ms): string`, `time_parse_iso8601(iso): int` (validação real de calendário e anos bissextos)
- `env_get(name)`, `args_len()`, `argv(i)`, `sys_getcwd()`, `sys_chdir(p)`, `sys_exec(argv_arr)`, `proc_run(argv_arr, stdin_str): map[string, any]` (`{"rc", "stdout", "stderr"}`, zero shell), `sys_exit(code)`.

```kaz
function main() {
    string iso = time.format_iso8601(0);
    int parsed = time.parse_iso8601("2026-12-08T12:00:00Z");
    assert(iso == "1970-01-01T00:00:00Z" && parsed > 0, "time iso8601 falhou");
}
```

---

## 13. Concorrência (`thread_*`, `mutex_*`, `chan_*`)

- `thread_spawn(fn, arg?)`, `thread_join(handle): int` (guarda semântica rejeita parâmetros `float` e retornos `float`/gerenciados).
- `mutex_new()`, `mutex_lock(m)`, `mutex_unlock(m)`, `mutex_free(m)`.
- `chan_new(cap?)`, `chan_send(ch, val)`, `chan_recv(ch)`, `chan_close(ch)`, `chan_free(ch)`.

```kaz
function worker(int x): int {
    return x * 2;
}

function main() {
    int th = thread_spawn(worker, 21);
    int res = thread_join(th);
    assert(res == 42, "thread_join falhou");
}
```

---

## 14. Buffers Brutos, Arenas & Motor de IA (`buf_*`, `arena_*`, `kzm_*`)

- **Buffers com Tag (`buf_*`):** `buf_alloc(bytes)`, `buf_slice(b, start, end)`, `buf_free(b)`, `buf_load_u8`, `buf_load_u16_le`, `buf_load_u32_le`, `buf_load_i32_le`, `buf_load_i64_le`, `buf_load_f32_le`, `buf_load_f64_le` e variantes `buf_store_*`.
- **Arenas e Limites:** `heap_set_limit(bytes)`, `heap_used()`, `heap_checkpoint()`, `heap_rewind(cp)`, `arena_new(bytes)`, `arena_alloc(a, bytes)`, `arena_reset(a)`, `arena_free(a)`.
- **IA / `.kzm` / Vulkan (`libkazrt_ai.a`):** `model_open`, `model_close`, `kzm_dim`, `kzm_layers`, `kzm_heads`, `kzm_vocab`, `kzm_tensor_ptr`, `cpu_forward_step`, `vk_forward_step`, `mat_vec_mul_auto`, `vec_dot_f32`, `rms_norm_f32`, `silu_mul_f32`, `attn_rope_gqa_f32`, `tokenizer_load`, `tokenizer_encode`, `tokenizer_decode`, `sample_token`, `lora_load`, `vk_init`, `vk_device_name`.

```kaz
function main() {
    int b = buf_alloc(8);
    buf_store_f32_le(b, 0, 2.5);
    assert(buf_load_f32_le(b, 0) == 2.5, "buf f32 falhou");
    buf_free(b);
}
```
