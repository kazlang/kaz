# Guia Oficial da Linguagem Kaz (v1.8.0-stable) 🦅

> 📚 **Referência Unificada:** Para o livro completo de 12 capítulos cobrindo a linguagem, biblioteca padrão, compilação AOT soberana, `kaz-lsp` e motor de IA `.kzm`, leia **[O Livro da Linguagem Kaz (O_LIVRO_KAZ.pt-BR.md)](O_LIVRO_KAZ.pt-BR.md)** ([English: THE_KAZ_BOOK.md](THE_KAZ_BOOK.md)).

Bem-vindo ao guia de referência do **Kaz `1.8.0-stable`** — uma linguagem de programação de sistemas e IA estaticamente tipada e self-hosted que compila diretamente para **binários nativos x86-64 no Linux e Windows (`--target win64`)** com gerenciamento determinístico de memória Slab ARC.

---

## 📑 Sumário

1. [Visão Geral & Arquitetura](#1-visão-geral--arquitetura)
2. [Sintaxe Básica & Comentários](#2-sintaxe-básica--comentários)
3. [Sistema de Tipos & Literais](#3-sistema-de-tipos--literais)
4. [Variáveis, Constantes e Escopo](#4-variáveis-constantes-e-escopo)
5. [Operadores e Expressões](#5-operadores-e-expressões)
6. [Controle de Fluxo](#6-controle-de-fluxo)
7. [Funções e Ponto de Entrada](#7-funções-e-ponto-de-entrada)
8. [Structs, Métodos (`impl`), Enums e `match`](#8-structs-métodos-impl-enums-e-match)
9. [Arrays, Mapas e Conjuntos (`Set[T]`)](#9-arrays-mapas-e-conjuntos-sett)
10. [Exceções (`try`/`catch`/`throw`) e `defer`](#10-exceções-trycatchthrow-e-defer)
11. [Sistema Modular (`import` / `pub` / `kaz.json`)](#11-sistema-modular-import--pub--kazjson)
12. [Testes Unitários Nativos (`test`)](#12-testes-unitários-nativos-test)
13. [Genéricos, `Option`/`Result`/`?`, Slices e Closures](#13-genéricos-optionresult-slices-e-closures)

---

## 1. Visão Geral & Arquitetura

O Kaz v1.8.0-stable apoia-se em quatro pilares:
- **Pipeline Nativo Self-Hosted:** Compilador escrito em Kaz (`compiler/*.kaz`), emitindo assembly NASM x86-64 linkado com runtimes C estáticos modulares (`libkazrt_core.a`, `libkazrt_ai.a`, `libkazrt_db.a`), sem dependência de Rust ou Cargo.
- **Tipagem Estática Estrita:** Declarações explícitas (`tipo nome = valor;`), conversões explícitas `as`, visibilidade `pub` verificada entre módulos e `match` exaustivo em `enum`.
- **Slab ARC Determinístico:** Slabs alinhados de 64 KiB com contagem de referências (`defer` + limpeza de escopo), zero pausas de GC e teto ativo via `heap_set_limit(bytes)`.
- **Ecossistema Multiplataforma:** CLI completa (`kaz build`, `run`, `test`, `check`, `fmt`, `new`) e Language Server self-hosted `kaz-lsp` (`1.8.0-stable`) no Linux e Windows x64.

---

## 2. Sintaxe Básica & Comentários

```kaz
// Comentário de linha única

/*
   Comentário em bloco
*/

function main() {
    println("Olá, Kaz 1.8.0-stable!");
}
```

As sentenças terminam com `;`. Para converter números para texto em concatenações, utilize `to_string(...)` ou interpolação `"v=${x}"`.

---

## 3. Sistema de Tipos & Literais

| Tipo | Descrição | Exemplo |
| :--- | :--- | :--- |
| `int` / `i64` | Inteiro com sinal de 64 bits | `42`, `-10`, `0xFF`, `0b1010` |
| `u8`..`u64`, `i8`..`i32` | Inteiros de largura fixa (com verificação literal) | `255 as u8`, `1024 as u16` |
| `float` / `double` | Ponto flutuante IEEE-754 de 64 bits (formatação shortest round-trip) | `3.14159`, `-0.5`, `1e-9` |
| `f32` | Ponto flutuante IEEE-754 de 32 bits | `1.5 as f32` |
| `decimal` | Ponto fixo base-10 exato (escala $10^4$, mul/div 128-bit) | `12.34m`, `0.05m`, `-1.50m` |
| `bool` | Valor booleano | `true`, `false` |
| `char` | Code point Unicode | `'A'`, `'\n'` |
| `string` | String UTF-8 imutável com prefixo de tamanho | `"Kaz"`, `"v=${x}"` |
| `array[T]` | Array dinâmico contíguo | `[1, 2, 3]` |
| `map[K, V]` | Tabela hash nativa | `{"host": "localhost"}` |
| `Set[T]` | Conjunto tipado de elementos únicos | `set_new()` |

```kaz
function main() {
    int qtd = 42;
    decimal preco = 19.95m;
    decimal total = preco * 3m;
    float pi = 3.14159;
    bool ok = true;
    string msg = "Total=${total} ok=${ok} pi=${pi}";
    assert(qtd == 42 && total == 59.85m && msg == "Total=59.85 ok=true pi=3.14159", msg);
}
```

---

## 4. Variáveis, Constantes e Escopo

Variáveis exigem declaração explícita (`tipo nome = expr;`). Constantes usam `const` (`const NOME = expr;` ou `const tipo NOME = expr;`) e são imutáveis. Redeclarar uma variável no mesmo escopo é erro de compilação; sombrear uma variável local externa em um bloco aninhado emite um aviso semântico no compilador/LSP.

```kaz
const string APP_VERSION = "1.8.0-stable";
const int MAX_TENTATIVAS = 3;

function main() {
    int atual = 0;
    atual += 1;
    {
        int interno = atual + 10;
        assert(interno == 11, "falha de escopo de bloco");
    }
    assert(APP_VERSION == "1.8.0-stable" && MAX_TENTATIVAS == 3, "falha de const");
}
```

---

## 5. Operadores e Expressões

- **Aritméticos:** `+`, `-`, `*`, `/`, `%`, compostos (`+=`, `-=`, `*=`, `/=`, `%=`), incremento/decremento (`++`, `--`).
- **Comparação & Lógicos:** `==`, `!=`, `<`, `<=`, `>`, `>=`, curto-circuito `&&`, `||`, `!`.
- **Bitwise:** `&`, `|`, `^`, `~`, `<<`, `>>` (deslocamento mascarado `0..63`), compostos (`&=`, `|=`, `^=`, `<<=`, `>>=`).
- **Ternário:** `cond ? expr_true : expr_false`.

```kaz
function main() {
    int idade = 20;
    string status = (idade >= 18) ? "Maior" : "Menor";
    int mascara = (0b1010 | 0b0101) & 0xFF;
    assert(status == "Maior" && mascara == 15, "falha nos operadores");
}
```

---

## 6. Controle de Fluxo

Kaz oferece `if` / `else if` / `else`, `while`, `for..in`, `for` clássico em 3 cláusulas, `break` e `continue`.

```kaz
function main() {
    int nota = 92;
    string conceito = "C";
    if (nota >= 90) {
        conceito = "A";
    } else if (nota >= 80) {
        conceito = "B";
    }
    assert(conceito == "A", "if falhou");

    array[string] langs = ["Kaz", "C", "NASM"];
    int contagem = 0;
    for (lang in langs) {
        if (lang == "C") { continue; }
        contagem++;
    }
    assert(contagem == 2, "for..in continue falhou");

    int soma = 0;
    for (int i = 1; i <= 4; i++) {
        soma += i;
    }
    assert(soma == 10, "for classico falhou");
}
```

---

## 7. Funções e Ponto de Entrada

Funções são declaradas com `function nome(params): TipoRetorno { ... }` (`: void` pode ser omitido). Binários iniciam automaticamente em `function main()`.

```kaz
function somar(int a, int b): int {
    return a + b;
}

function exibir_par(string rotulo, int valor) {
    println(rotulo + ": " + to_string(valor));
}

function main() {
    int res = somar(19, 23);
    exibir_par("Resposta", res);
    assert(res == 42, "somar falhou");
}
```

---

## 8. Structs, Métodos (`impl`), Enums e `match`

Structs definem registros tipados; blocos `impl` associam métodos via `self`; enums suportam payload e `match` exaustivo.

```kaz
struct ConfigServidor {
    string host;
    int porta;
}

impl ConfigServidor {
    function endereco(self): string {
        return self.host + ":" + to_string(self.porta);
    }
}

enum EstadoConexao {
    Conectado(int),
    Falhou(string)
}

function descrever(EstadoConexao st): string {
    match (st) {
        EstadoConexao::Conectado(codigo) => { return "HTTP " + to_string(codigo); }
        EstadoConexao::Falhou(err) => { return "ERR: " + err; }
    }
}

function main() {
    ConfigServidor cfg = ConfigServidor { host: "127.0.0.1", porta: 8080 };
    assert(cfg.endereco() == "127.0.0.1:8080", "metodo impl falhou");
    assert(descrever(EstadoConexao::Conectado(200)) == "HTTP 200", "match falhou");
}
```

---

## 9. Arrays, Mapas e Conjuntos (`Set[T]`)

```kaz
function main() {
    array[int] nums = [3, 1, 2];
    nums.push(4);
    array[int] ordenados = arr_sort(nums);
    assert(ordenados[0] == 1 && ordenados.len == 4, "array falhou");

    map[string, int] portas = {"http": 80, "https": 443};
    portas["ssh"] = 22;
    assert(portas["https"] == 443 && portas["ssh"] == 22, "map falhou");

    Set[string] tags = set_new();
    set_add(tags, "aot");
    set_add(tags, "aot");
    assert(set_len(tags) == 1 && set_has(tags, "aot"), "set falhou");
}
```

---

## 10. Exceções (`try`/`catch`/`throw`) e `defer`

`try` / `catch` executa desenrolamento determinístico, e blocos `defer` executam em ordem LIFO ao sair da função (seja por `return` normal ou exceção).

```kaz
function operacao(bool falhar): int {
    defer {
        // Sempre executa ao sair da funcao
    }
    if (falhar) {
        throw "entrada invalida";
    }
    return 7;
}

function main() {
    string capturado = "";
    try {
        int v = operacao(true);
        assert(v == 0, "inalcancavel");
    } catch (err) {
        capturado = to_string(err);
    }
    assert(capturado == "entrada invalida", "try/catch falhou");
}
```

---

## 11. Sistema Modular (`import` / `pub` / `kaz.json`)

- Divida projetos em múltiplos arquivos com `import "caminho/mod.kaz";`, `import "mod.kaz" as alias;` ou pacotes locais verificados por SHA-256 com `import "kmod:nome" as alias;` (`kaz mod init|add|list|verify`).
- Símbolos (`function`, `struct`, `enum`, `const`, métodos em `impl`) são privados ao módulo por padrão; exponha-os com `pub`.
- O manifesto na raiz do projeto usa `kaz.json`:

```json
{
  "name": "meu_app",
  "version": "0.1.0",
  "entry": "src/main.kaz",
  "src_dir": "src"
}
```

Crie e compile projetos via CLI:
```bash
kaz new meu_app
cd meu_app
kaz check
kaz test
kaz build --release -o meu_app_bin
```

---

## 12. Testes Unitários Nativos (`test`)

Blocos `test "..." { ... }` são construtos nativos executados com `kaz test [diretorio|arquivo.kaz]`:

```kaz
test "aritmetica e decimal" {
    assert(2 + 2 == 4, "int falhou");
    assert(0.1m + 0.2m == 0.3m, "decimal falhou");
}
```

---

## 13. Genéricos, `Option`/`Result`/`?`, Slices e Closures

O Kaz `1.8.0-stable` traz **genéricos** por monomorfização compile-time com custo zero em runtime (`struct`/`enum`/`function`/`impl`), **`Option[T]` / `Result[T, E]`** no prelude com o operador pós-fixo **`?`**, **slices** nativos (`arr[start:end]`, `str[start:end]`, `buf_slice`) e **closures** gerenciadas por ARC (`fn(T): U => ...` ou lambdas de bloco):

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
    if (n <= 0) { return Result[int, string]::Err("nao positivo"); }
    return Result[int, string]::Ok(n);
}

function sum_two(string a, string b): Result[int, string] {
    int x = parse_pos(a)?;
    int y = parse_pos(b)?;
    return Result[int, string]::Ok(x + y);
}

function main() {
    Box[string] b = Box[string] { value: "kaz-1.8.0" };
    assert(b.value[:3] == "kaz", "slice string");

    int factor = 3;
    array[int] nums = [1, 2, 3, 4];
    array[int] mid = nums[1:3];
    array[int] scaled = map_ints(mid, fn(int v): int => v * factor);
    assert(scaled.len == 2 && scaled[0] == 6 && scaled[1] == 9, "slice + closure");

    Result[int, string] total = sum_two("10", "32");
    assert(total.is_ok() && total.unwrap_or(0) == 42, "result ?");
}
```
