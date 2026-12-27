# O Livro da Linguagem de Programação Kaz
### *Guia Oficial Completo e Referência Técnica — Versão 1.8.0-stable (Self-Hosted x86-64)*

> **Autor:** Armando Soares
> **Toolchain Alvo:** `kaz` (`1.8.0-stable`, self-hosted x86-64) + `kaz-lsp` + `kaz_ai` + `libkazrt_{core,ai,db}.a`
> **Arquitetura:** Compilador Self-Hosted (`compiler/*.kaz`: IR TAC/CFG Tipado → Otimizador → RegAlloc Linear-Scan → AOT System V / Win64 via NASM + Runtime C Modular)
> **Licença:** KSL-1.0 (Kaz Software License 1.0 — Proprietária)

---

## Sumário

- [Capítulo 1: Introdução e Filosofia Arquitetural](#capítulo-1-introdução-e-filosofia-arquitetural)
- [Capítulo 2: Primeiros Passos e Instalação do Ecossistema](#capítulo-2-primeiros-passos-e-instalação-do-ecossistema)
- [Capítulo 3: Estrutura Léxica, Tipos Primitivos e Variáveis](#capítulo-3-estrutura-léxica-tipos-primitivos-e-variáveis)
- [Capítulo 4: Operadores, Expressões e Controle de Fluxo](#capítulo-4-operadores-expressões-e-controle-de-fluxo)
- [Capítulo 5: Funções, Métodos (`impl`), Exceções e `defer`](#capítulo-5-funções-métodos-impl-exceções-e-defer)
- [Capítulo 6: Tipos Compostos e Algébricos](#capítulo-6-tipos-compostos-e-algébricos)
- [Capítulo 7: Programação Modular e Configuração de Projeto](#capítulo-7-programação-modular-e-configuração-de-projeto)
- [Capítulo 8: Referência da Biblioteca Padrão (Stdlib)](#capítulo-8-referência-da-biblioteca-padrão-stdlib)
- [Capítulo 9: Ferramentas CLI e Testes Unitários Nativos](#capítulo-9-ferramentas-cli-e-testes-unitários-nativos)
- [Capítulo 10: Compilador AOT Self-Hosted e Soberania de Bootstrap](#capítulo-10-compilador-aot-self-hosted-e-soberania-de-bootstrap)
- [Capítulo 11: Memória Slab ARC Determinística e Garantias de Segurança](#capítulo-11-memória-slab-arc-determinística-e-garantias-de-segurança)
- [Capítulo 12: Motor Soberano de IA (`kaz_ai`, `.kzm` e Vulkan Multi-GPU)](#capítulo-12-motor-soberano-de-ia-kaz_ai-kzm-e-vulkan-multi-gpu)

---

# Capítulo 1: Introdução e Filosofia Arquitetural

## 1.1 O que é Kaz?

**Kaz** é uma linguagem de programação de sistemas e IA, estaticamente tipada, compilada *ahead-of-time* (AOT) e escrita em si mesma (**self-hosted**). Ela combina ergonomia limpa da família C (`function`, `struct`, `enum`, `match`, `map[K, V]`, `try`/`catch`, `defer`) com gerenciamento determinístico por contagem automática de referências (ARC) sobre um alocador slab de 64 KiB e gerador nativo x86-64 seguindo a ABI System V AMD64.

Kaz compila diretamente para executáveis nativos ELF64 (Linux) e PE32+ (Windows x64 via `--target win64`) enxutos (um "Hello, World!" linka em **< 40 KB** via `--gc-sections` no Linux), e já acompanha o Language Server (`kaz-lsp`) e um binário nativo unificado de IA/Vulkan (`kaz_ai`) capaz de rodar LLMs densos e *Mixture-of-Experts* (MoE) quantizados em GPUs NVIDIA, AMD e Intel sem CUDA, ROCm ou Python.

## 1.2 Os Quatro Pilares de Engenharia do Kaz

1. **Segurança Estática Rigorosa (`compiler/sema.kaz`):** Toda variável, campo de struct, variante de enum, cast explícito e caminho de retorno é validado antes da geração de código, emitindo diagnósticos exatos `arquivo:linha:coluna` com marcador `^`.
2. **Velocidade Nativa em Registradores (`compiler/ir.kaz`, `opt.kaz`, `regalloc.kaz`, `aot_x64.kaz`):** IR tipado em *Three-Address Code* (TAC) + otimizações em CFG (dobramento de constantes, propagação de cópias, DCE, eliminação segura de *bounds checks* em loops e *inlining* de funções folha) com alocação linear-scan em 12 GPRs e 14 registradores XMM.
3. **Memória Determinística sem GC (`runtime/kazrt_mem.c`):** ARC determinístico thread-safe apoiado por alocador slab de 64 KiB com bitmap `O(1)`, arrays *Copy-on-Write*, arenas explícitas e teto ativo de heap (`heap_set_limit`).
4. **Soberania de Bootstrap e IA Nativa (`bootstrap_sovereign.sh`, `tools/kaz_ai.kaz`, `tools/kaz_lsp.kaz`):** O compilador se autocompila em **~1,4 segundos** com prova matemática de *fixed-point* byte-a-byte (`stage1.asm == stage2.asm`), emitindo zero instruções `syscall` diretas e linkando modularmente contra `libkazrt_core.a` (mais `libkazrt_db.a` para SQLite e `libkazrt_ai.a` somente quando builtins de IA são referenciados).

## 1.3 Arquitetura Real de Compilação

Kaz adota o **modelo de pipeline único estilo Go/Zig**: não existe uma segunda VM paralela desatualizada para divergir da linguagem. Comandos como `kaz run` e `kaz test` compilam nativamente pelo mesmo pipeline AOT em uma fração de segundo e executam o binário diretamente:

```text
Código-Fonte (.kaz)
  └─> Lexer & Parser (compiler/lexer.kaz, compiler/parser.kaz)
        └─> Loader em Grafo de Módulos (compiler/loader.kaz: ciclos DFS, kaz.json, pub)
              └─> Analisador Semântico Estático (compiler/sema.kaz: tipos, exaustividade)
                    └─> Lowering IR Tipado (compiler/ir.kaz: TAC + CFG)
                          └─> Otimizador (compiler/opt.kaz: fold, copy-prop, DCE, BCE, inline)
                                └─> RegAlloc Linear-Scan (compiler/regalloc.kaz: 12 GPR, 14 XMM)
                                      └─> Emissor x86-64 (compiler/aot_x64.kaz -> NASM ELF64 / Win64)
                                            └─> nasm + ld / mingw-w64 + libkazrt_{core,ai,db}.a
                                                  └─> Executável Nativo Standalone
```

> **Nota sobre Componentes Aposentados e Arquivados:** O protótipo original de bootstrap em Rust (`src/`, contendo a VM de bytecode e o Cranelift JIT antigos) foi aposentado oficialmente da `main` e preservado na tag Git imutável `legacy-rust-v1.6.0`. Protótipos experimentais (`compiler/ai/`, escritores diretos ELF/PE antigos) residem exclusivamente em `archive/experimental/` e não fazem parte do compilador de produção.

---

# Capítulo 2: Primeiros Passos e Instalação do Ecossistema

## 2.1 Instalação

### Linux (Pacote Oficial `.tar.gz` ou Repositório)

Pré-requisitos no sistema alvo para montagem e linkagem nativa: `nasm` e `binutils` (`ld`), além de `gcc` caso deseje recompilar o runtime C a partir do código-fonte.

```bash
# Debian / Ubuntu
sudo apt install nasm binutils

# Arch / CachyOS
sudo pacman -S nasm binutils

# Instalar a partir de um pacote extraído ou clone do repositório:
./install.sh
```

O `install.sh` instala o toolchain soberano completo em `~/.kaz/` (configurável via `KAZ_HOME` ou `--prefix=`):

- `~/.kaz/bin/kaz` (mais symlink `kaz_soberano`) — compilador AOT self-hosted
- `~/.kaz/bin/kaz_ai` (mais symlink `kaz-ai`) — motor nativo de IA/Vulkan
- `~/.kaz/bin/kaz-lsp` — Language Server JSON-RPC self-hosted (`1.8.0-stable`)
- `~/.kaz/lib/libkazrt_core.a`, `libkazrt_ai.a` e `libkazrt_db.a` — runtimes modulares C/ARC, IA/Vulkan e SQLite
- `~/.kaz/stdlib/` — módulos globais da biblioteca padrão

### Pacotes Linux (`.deb`, Arch `.pkg.tar.zst`, Fedora/RPM `.rpm`)

```bash
sudo apt install ./dist/kaz_1.8.0-stable_amd64.deb
```

Os pacotes oficiais (`.deb`, `.pkg.tar.zst` e `.rpm`) instalam em `/usr/local/bin/{kaz,kaz_soberano,kaz_ai,kaz-ai,kaz-lsp}`, `/usr/local/lib/kaz/` e `/usr/local/share/kaz/stdlib/`.

### Windows x64 (`--target win64`)

Binários nativos Windows x64 (`kaz.exe`, `kaz_ai.exe`, `kaz-lsp.exe`) e bibliotecas estáticas (`libkazrt_{core,ai,db}.a`) são gerados nativamente com `kaz build --target win64` (via `nasm -f win64` e `x86_64-w64-mingw32-gcc` com `KAZ_ABI`, shims Win32, WinSock2, WinHTTP TLS 1.3, BCryptGenRandom CSPRNG e Thompson NFA em C puro). No Windows, `install.ps1` / `install.bat` (e o instalador NSIS) padronizam a instalação em `%USERPROFILE%\.kaz\{bin,lib,stdlib}` e configuram `KAZ_HOME` e `PATH`.

## 2.2 Verificando a Instalação

```bash
kaz --version
# kaz 1.8.0-stable (self-hosted x86-64)

kaz-lsp --version
# kaz-lsp 1.8.0-stable (self-hosted x86-64)

kaz_ai info --hw
# {"vulkan_available":true,"vulkan_device":"...","lora_supported":true,"moe_supported":true}
```

## 2.3 Seu Primeiro Programa: `Hello, World!` e `runoff()`

Crie um arquivo chamado `hello.kaz`:

```kaz
function main() {
    string nome = "Kaz";
    int ano = 2026;
    runoff("Olá, " + nome + " " + to_string(ano) + "!");
}
```

Verifique, execute ou compile de **qualquer pasta** do computador:

```bash
# 1. Apenas checagem sintática e de tipos (sem gerar assembly nem linkar):
kaz check hello.kaz

# 2. Compilar em /tmp e executar nativamente:
kaz run hello.kaz

# 3. Compilar para um executável nativo standalone:
kaz build hello.kaz -o hello
./hello
```

## 2.4 Suporte a IDEs e Ecossistema

A extensão `editors/vscode/` (`version: 1.8.0`) fornece realce de sintaxe, snippets e cliente LSP CommonJS sem dependências externas (`editors/vscode/extension.js`) conectado ao `kaz-lsp` via JSON-RPC stdio para diagnósticos ao vivo (incluindo avisos de shadowing de variáveis), hover, go-to-definition e formatação via `kaz fmt`. O **Architect-Agentic** detecta automaticamente `~/.kaz/bin/kaz_ai` (e `kaz` no `PATH`) para inspeção de modelos, chat local e servidor HTTP compatível com OpenAI.

---

# Capítulo 3: Estrutura Léxica, Tipos Primitivos e Variáveis

## 3.1 Comentários e Sentenças

Kaz utiliza comentários estilo C (`//` para linha única e `/* ... */` para blocos), ponto e vírgula `;` ao final das sentenças e chaves `{ ... }` para delimitar escopos léxicos.

## 3.2 Sistema de Tipos Estático Rigoroso

Toda expressão e declaração tem tipo conhecido em tempo de compilação e validado pelo `compiler/sema.kaz`:

| Tipo | Tamanho / Armazenamento | Descrição | Exemplo Literal |
| :--- | :--- | :--- | :--- |
| `bool` | Slot de 64 bits (`0`/`1`) | Valor lógico booleano | `true`, `false` |
| `i8`, `i16`, `i32`, `i64`, `int` | Inteiros com sinal (`int` = `i64`) | Inteiros de largura fixa com validação de faixa | `-42`, `1024` |
| `u8`, `u16`, `u32`, `u64` | Inteiros sem sinal | Inteiros não-negativos de largura fixa | `255`, `0` |
| `f32`, `f64`, `float` | Ponto flutuante IEEE-754 (`float` = `f64`) | Floats escalares em hardware SSE2 (`xmm`) | `3.14159`, `-0.5` |
| `decimal` | Ponto fixo 64 bits com sinal (escala 10⁴) | Aritmética decimal exata com 4 casas decimais | `19.99m`, `0.075m` |
| `char` | Codepoint Unicode UTF-8 | Caractere literal único | `'A'`, `'\n'` |
| `string` | UTF-8 com header de tamanho (ARC / `.rodata`) | Comprimento `O(1)` + terminador `\0` para FFI C | `"Olá"` |
| `void` | — | Tipo de retorno de procedimentos sem retorno | *(tipo de retorno omitido)* |

## 3.3 Conversões Explícitas (`as`)

Kaz proíbe estreitamentos silenciosos ou operações mistas `int`/`float` implícitas. Use sempre o operador explícito `as`:

```kaz
function main() {
    int qtd = 42;
    float razao = (qtd as float) / 4.0;
    u8 valor_byte = 300.5 as u8;   // trunca para 44
    i8 byte_sinal = 300.5 as i8;   // trunca para 44
    int inteiro = razao as int;    // 10

    assert(inteiro == 10, "cast float para int");
    assert(valor_byte == 44, "cast float para u8");
    assert(byte_sinal == 44, "cast float para i8");
    runoff("casts ok:", inteiro, valor_byte);
}
```

## 3.4 Aritmética Financeira Exata em Ponto Fixo (`decimal`)

Diferente do ponto flutuante binário (`0.1 + 0.2 != 0.3`), Kaz oferece o tipo primitivo **`decimal`** baseado em um **inteiro de 64 bits com sinal e escala fixa 10⁴** (quatro casas decimais) usando o sufixo **`m`**:

```kaz
function main() {
    decimal preco = 19.99m;
    decimal qtd = 3.00m;
    decimal subtotal = preco * qtd;      // 59.9700m
    decimal desconto = 0.97m;
    decimal total = subtotal - desconto; // 59.0000m

    assert(total == 59.00m, "matematica decimal exata");
    assert((total as int) == 59, "decimal para int");
    runoff("Total:", total);
}
```

## 3.5 Variáveis, Imutabilidade (`const`) e Escopo

Variáveis são mutáveis por padrão; use o prefixo `const` para torná-las imutáveis (validado pelo `sema.kaz` contra reatribuição, atribuições compostas e `++`/`--`):

```kaz
const int MAX_TENTATIVAS = 3;

function main() {
    int tentativas = 0;
    tentativas = tentativas + 1;
    assert(tentativas == 1 && MAX_TENTATIVAS == 3, "const e mutaveis");
    runoff("tentativas:", tentativas, "max:", MAX_TENTATIVAS);
}
```

---

# Capítulo 4: Operadores, Expressões e Controle de Fluxo

## 4.1 Operadores Aritméticos, Bitwise, Compostos e Curto-Circuito

Kaz suporta:
- **Aritméticos:** `+`, `-`, `*`, `/`, `%` (suportado para `int` e também para `float` via `fmod`).
- **Bitwise:** `&`, `|`, `^`, `~`, `<<`, `>>`.
- **Atribuições Compostas e Inc/Dec:** `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`, `++`, `--`.
- **Relacionais:** `==`, `!=`, `<`, `<=`, `>`, `>=` (`cmp` inline para inteiros, `ucomisd` para floats, `kazrt_str_eq`/`kazrt_str_order` para strings).
- **Lógicos com Curto-Circuito Real:** `&&` e `||` só avaliam o lado direito quando necessário.
- **Operador Ternário:** `cond ? expr_verdadeira : expr_falsa` (com verificação de compatibilidade de tipos entre ramos).

```kaz
function main() {
    float resto = 7.5 % 2.0;
    int bits = (1 << 4) | 3; // 19
    int acc = 10;
    acc += 5;
    acc++;

    int seguro = (0 != 0) && ((10 / 0) == 1) ? 99 : 7;
    assert(math.abs(resto - 1.5) < 0.000001, "modulo float");
    assert(bits == 19 && acc == 16 && seguro == 7, "operadores e curto-circuito");
    runoff("ops ok:", bits, acc, seguro);
}
```

## 4.2 Ramificação Condicional e Laços

Kaz suporta `if` / `else if` / `else`, `for (item in col)`, `for` clássico estilo C (`for (init; cond; passo)`) e `while`, todos com `break` e `continue`:

```kaz
function main() {
    array[int] nums = [10, 20, 30, 40];

    // 1. for..in sobre elementos do array
    int soma_in = 0;
    for (n in nums) {
        soma_in += n;
    }

    // 2. for clássico estilo C (elegível à eliminação de bounds checks - BCE)
    int soma_idx = 0;
    for (int i = 0; i < nums.len; i = i + 1) {
        soma_idx += nums[i];
    }

    // 3. while com continue e break
    int k = 0;
    int soma_impares = 0;
    while (k < 10) {
        k++;
        if (k % 2 == 0) { continue; }
        if (k > 7) { break; }
        soma_impares += k;
    }

    assert(soma_in == 100 && soma_idx == 100 && soma_impares == 16, "lacos");
    runoff("lacos ok:", soma_in, soma_impares);
}
```

---

# Capítulo 5: Funções, Métodos (`impl`), Exceções e `defer`

## 5.1 Funções e Procedimentos

Funções declaram os tipos dos parâmetros e um tipo de retorno opcional `: TipoRetorno`. Omitir `: TipoRetorno` define um procedimento `void`. O ponto de entrada é `function main()`.

```kaz
function somar(int a, int b): int {
    return a + b;
}

function registrar_par(string tag, int val) {
    runoff(tag + "=" + to_string(val));
}

function main() {
    int total = somar(19, 23);
    assert(total == 42, "somar");
    registrar_par("total", total);
}
```

O backend implementa a **ABI System V AMD64 completa**: até 6 argumentos inteiros/ponteiros em `rdi..r9`, até 8 argumentos float em `xmm0..xmm7` e argumentos adicionais ilimitados em pilha alinhada a 16 bytes.

## 5.2 Métodos de Struct com `impl`

Anexe métodos diretamente às structs usando `impl NomeStruct { ... }` com `self` como primeiro parâmetro:

```kaz
struct Vetor2 {
    float x;
    float y;
}

impl Vetor2 {
    function norma_quad(Vetor2 self): float {
        return self.x * self.x + self.y * self.y;
    }

    function norma(Vetor2 self): float {
        return math.sqrt(self.norma_quad());
    }
}

function main() {
    Vetor2 v = Vetor2 { x: 3.0, y: 4.0 };
    assert(math.abs(v.norma() - 5.0) < 0.000001, "metodo impl");
    runoff("norma:", v.norma());
}
```

## 5.3 Exceções (`try` / `catch` / `throw`) e `defer` Determinístico

`try`/`catch` captura tanto instruções `throw` explícitas quanto falhas de runtime (divisão por zero, índice fora dos limites e falha em `assert`). Blocos `defer { ... }` executam deterministicamente na saída normal, em `return` antecipado, `break`/`continue` e no desempilhamento de exceções — liberando todos os frames gerenciados pelo ARC com vazamento zero:

```kaz
function dividir_seguro(int a, int b): int {
    int passos = 0;
    try {
        defer {
            passos = passos + 1;
        }
        if (b == 0) {
            throw "divisao por zero";
        }
        return (a / b) + passos;
    } catch (erro) {
        assert(erro == "divisao por zero", "mensagem capturada");
        return -passos;
    }
}

function main() {
    int ok = dividir_seguro(20, 4);
    int falha = dividir_seguro(20, 0);
    assert(ok == 5 && falha == -1, "try/catch/defer");
    runoff("try/defer ok:", ok, falha);
}
```

## 5.4 Closures e Funções de 1ª Classe (`fn(...)`)

O Kaz suporta lambdas de expressão (`fn(int x): int => x + k`), lambdas de bloco (`fn(int x): int { ... }`) e valores de função de 1ª classe (`fn(T): U`). Variáveis externas capturadas são armazenadas de forma imutável em objetos closure gerenciados por ARC (`KAZ_TAG_CLOSURE`):

```kaz
function aplicar_duas_vezes(fn(int): int f, int x): int {
    return f(f(x));
}

function main() {
    int delta = 5;
    fn(int): int somar_delta = fn(int v): int => v + delta;
    assert(aplicar_duas_vezes(somar_delta, 10) == 20, "captura closure");
}
```

---

# Capítulo 6: Tipos Compostos e Algébricos

## 6.1 Structs Tipadas (`struct`) e Atribuição Aninhada

Campos de `struct` compilam para **offsets estáticos `O(1)`** (`[obj + 16 + field_idx * 8]`), e Kaz suporta atribuição aninhada de profundidade arbitrária (`a.b[i].c = v`):

```kaz
struct Folha {
    array[int] pontos;
}

struct Caixa {
    Folha folha;
}

function main() {
    Caixa cx = Caixa { folha: Folha { pontos: [10, 20, 30] } };
    cx.folha.pontos[1] = 99;
    assert(cx.folha.pontos[1] == 99, "atribuicao aninhada");
    runoff("pontos[1]:", cx.folha.pontos[1]);
}
```

## 6.2 Uniões Algébricas (`enum`) e `match` Exaustivo

Variantes de `enum` sem payload são emitidas como **singletons imutáveis em `.rodata`** (zero alocação no heap, comparação por identidade de ponteiro). Variantes com payload carregam campos tipados desestruturados pelo `match`, cuja exaustividade é exigida pelo `sema.kaz`:

```kaz
enum Forma {
    Ponto,
    Circulo(float),
    Retangulo(float, float)
}

function area(Forma f): float {
    match (f) {
        Forma::Ponto => { return 0.0; }
        Forma::Circulo(r) => { return 3.14159265 * r * r; }
        Forma::Retangulo(w, h) => { return w * h; }
    }
    return 0.0;
}

function main() {
    Forma p = Forma::Ponto;
    Forma r = Forma::Retangulo(3.0, 4.0);
    Forma c = Forma::Circulo(2.0);
    assert(p == Forma::Ponto, "igualdade singleton");
    assert(math.abs(area(r) - 12.0) < 0.000001, "area retangulo");
    assert(area(c) > 12.5, "area circulo");
    runoff("areas:", area(p), area(r), area(c));
}
```

## 6.3 Arrays Dinâmicos Contíguos (`array[T]`)

Arrays armazenam elementos contiguamente com ARC determinístico, sintaxe nativa de slices (`arr[start:end]`, `arr[:n]`, `arr[n:]`, também suportada em `string` e via `buf_slice`) e semântica *Copy-on-Write* (CoW) em `.push()` / `.pop()` quando compartilhados (`refcount > 1`):

```kaz
function main() {
    array[string] tags = ["aot", "arc"];
    tags.push("vulkan");
    array[string] sub = tags.slice(0, 2);
    string unida = sub.join("-");

    assert(tags.len == 3, "push len");
    assert(unida == "aot-arc", "slice e join");
    tags.pop();
    assert(tags.len == 2, "pop len");
    runoff("tags:", unida);
}
```

## 6.4 Mapas Hash Nativos (`map[K, V]`)

Mapas são tabelas hash nativas de endereçamento aberto (`KAZ_TAG_MAP`) com gerenciamento ARC completo de chaves e valores:

```kaz
function main() {
    map[string, int] notas = { "alice": 95, "bob": 88 };
    notas["carol"] = 91;
    notas.set("bob", 90);

    int soma = 0;
    for (k in notas) {
        soma += notas[k];
    }

    assert(notas.len == 3 && notas.has("carol"), "map has/len");
    assert(notas.get("inexistente", -1) == -1, "map get padrao");
    assert(soma == 276, "soma iteracao map");
    notas.remove("alice");
    assert(notas.len == 2, "map remove");
    runoff("soma map:", soma, "restantes:", notas.len);
}
```

## 6.5 Genéricos, `Option[T]`, `Result[T, E]` e `?`

Declarações genéricas de `struct`, `enum`, `function` e `impl` são monomorfizadas em tempo de compilação com custo zero em runtime. O prelude embutido fornece `Option[T]` (`Some`/`None`) e `Result[T, E]` (`Ok`/`Err`) com `.is_ok()`, `.is_err()`, `.is_some()`, `.is_none()`, `.unwrap_or(...)` e o operador pós-fixo `?` para propagação de erros:

```kaz
struct Par[K, V] {
    K primeiro;
    V segundo;
}

function parse_porta(string raw): Result[int, string] {
    int p = to_int(raw);
    if (p <= 0) { return Result[int, string]::Err("porta invalida"); }
    return Result[int, string]::Ok(p);
}

function carregar_par(string host, string porta_s): Result[Par[string, int], string] {
    int p = parse_porta(porta_s)?;
    return Result[Par[string, int], string]::Ok(Par[string, int] { primeiro: host, segundo: p });
}

function main() {
    Result[Par[string, int], string] r = carregar_par("127.0.0.1", "8080");
    assert(r.is_ok(), "result generico ok");
}
```

---

# Capítulo 7: Programação Modular e Configuração de Projeto

## 7.1 Arquitetura Multi-Arquivo e Visibilidade (`pub`)

O carregador em grafo de módulos (`compiler/loader.kaz`) resolve importações em pós-ordem topológica com detecção de ciclos via pilha DFS e isolamento real por namespaces:

- **Import relativo direto:** `import "utils.kaz";`
- **Import com namespace:** `import "math_helpers.kaz" as mh;` → acessado via `mh.funcao(...)`
- **Import de módulo / stdlib:** `import collections;`
- **Namespaces embutidos:** `import math;`, `import fs;`, `import crypto;`, `import str;`, `import time;` (resolvidos nativamente sem busca em disco)
- **Controle de visibilidade:** Marque símbolos com `pub function`, `pub struct` ou métodos `pub` dentro de `impl` para expô-los entre módulos; símbolos privados em módulos que declaram exportações `pub` são rejeitados em tempo de compilação pelo `sema.kaz`.

## 7.2 Manifesto de Projeto (`kaz.json`) e Busca Global da `stdlib/`

Ao compilar um arquivo dentro de um projeto, o `loader.kaz` sobe até **16 diretórios pai** procurando `kaz.json` para definir a raiz do projeto:

```json
{
  "name": "meu-app-kaz",
  "version": "0.1.0",
  "entry": "src/main.kaz"
}
```

Para imports nominais (`import foo;`), o carregador procura nesta ordem:
1. Diretório do arquivo atual (`foo.kaz`, `foo/mod.kaz`)
2. Raiz do projeto (`<project_root>/foo.kaz`, `<project_root>/stdlib/foo.kaz`)
3. Pasta local `stdlib/`
4. `$KAZ_STDLIB`, `$KAZ_HOME/stdlib/`, `$HOME/.kaz/stdlib/` (e `%USERPROFILE%\.kaz\stdlib\`, `%LOCALAPPDATA%\Kaz\stdlib\` no Windows), `/usr/local/share/kaz/stdlib/` e `/usr/share/kaz/stdlib/`.

Crie a estrutura inicial automaticamente com `kaz new meu-app-kaz`, gerando `kaz.json`, `src/main.kaz` e `tests/test_main.kaz`. Ao executar `kaz check`, `kaz run` ou `kaz build` dentro dessa pasta, o campo `"entry"` / `"main"` do `kaz.json` é resolvido automaticamente.

### Módulos Locais Verificados (`kmod`)

O Kaz adota **pacotes `kmod` locais fixados por SHA-256** (sem registry público aberto). Importe módulos com `import "kmod:mykit" as mk;` ou submódulos com `import "kmod:mykit/extra" as ex;`:

```json
{
  "name": "meu-app-kaz",
  "version": "0.1.0",
  "entry": "src/main.kaz",
  "mods": {
    "mykit": { "path": "../mykit", "sha256": "<hex-64-chars>" }
  }
}
```

Ordem de busca para `kmod:<nome>[/<subcaminho>]`:
1. Seção `"mods"` do `kaz.json` do projeto (validando o SHA-256 determinístico antes de carregar qualquer `.kaz`)
2. `<project_root>/mods/<nome>/`
3. `$HOME/.kaz/mods/<nome>/` (`%USERPROFILE%\.kaz\mods\<nome>\` no Windows)

Gerencie pacotes `kmod` com `kaz mod init <nome>`, `kaz mod add <nome> <caminho>`, `kaz mod list` e `kaz mod verify`. Nomes de módulo aceitam apenas `[A-Za-z0-9_-]+`, e qualquer tentativa de path-traversal (`..`, `\`, `/` inicial) é rejeitada.

---

# Capítulo 8: Referência da Biblioteca Padrão (Stdlib)

Todas as funções listadas nas Seções 8.1–8.9 estão **implementadas e ativas hoje** no `kaz 1.8.0-stable` + `libkazrt_core.a` (e módulo opcional `libkazrt_db.a` para `db.*`). Os itens da Seção 8.10 fazem parte do **Roadmap Fase 7**.

## 8.1 Console, CLI, Ambiente e Processos

- `runoff(a, b, ...)`, `println(...)`, `print(...)` — saída tipada em stdout (`string`, `int`, `float`, `decimal`, `bool`, `char`).
- `read_line(): string` — lê uma linha de stdin (string gerenciada por ARC), além das primitivas binárias `stdin_read_line()`, `stdin_read_exact(int n)` e `stdout_write(string s)`.
- `assert(cond, msg)` — lança exceção capturável dentro de `try`, ou encerra com código `1` e mensagem em stderr.
- `args_len(): int`, `argv(i): string`, `env_get(nome): string` — argumentos de linha de comando e variáveis de ambiente.
- `sys_exec(array[string] argv): int` e `proc_run(array[string] argv, string stdin): map[string, any]` — execução segura de processos com pipes (`fork` + `execvp` no Linux / `CreateProcessA` no Win64, sem injeção de shell), retornando código de saída ou `{"rc", "stdout", "stderr"}`.
- `sys_exit(code)`, `sys_getcwd(): string`, `sys_chdir(path): int`.

## 8.2 Conversões de Tipo e Casts em Nível de Bits

- `to_string(val): string`, `to_int(str): int`, `to_float(val): float`
- `to_char(code): char` / `chr(code)`, `to_char_code(c): int` / `ord(c)`
- `f32_to_bits(float): int`, `f32_from_bits(int): float`, `f64_to_bits(float): int`, `f64_from_bits(int): float`

## 8.3 Matemática (`math.*` e Builtins)

- Hardware SSE2 / `libm`: `math.sqrt`, `math.pow`, `math.floor`, `math.ceil`, `math.round`, `math.sin`, `math.cos`, `math.tan`, `math.exp`, `math.log`
- Polimórficos `int`/`float`: `abs(x)` / `math.abs(x)`, `min(a, b)` / `math.min(a, b)`, `max(a, b)` / `math.max(a, b)`, `clamp(x, lo, hi)` / `math.clamp(...)`, `lerp(a, b, t)` / `math.lerp(...)`

## 8.4 Strings e `StringBuilder`

- Comprimento em bytes UTF-8 `O(1)`: `s.len` / `str_len(s)`; iteração por codepoint UTF-8 (1–4 bytes): `str_chars(s)`, `str_split(s, "")` e `for (ch in s)`; interpolação de strings: `"v=${expr}"` (use `\${` para `${` literal)
- Métodos e funções: `.substring(a, b)`, `.index_of(sub)`, `.contains(sub)`, `.starts_with(pfx)`, `.ends_with(sfx)`, `.trim()`, `.upper()` / `.lower()`, `.replace(old, new)`, `.split(sep)`, `str_byte_at(s, idx)`, `str_from_char(code)`
- `StringBuilder` mutável `O(N)`: `sb_new()`, `sb_append(sb, str)`, `sb_append_byte(sb, b)`, `sb_append_int(sb, n)`, `sb_finish(sb): string`

```kaz
function main() {
    int sb = sb_new();
    sb_append(sb, "Kaz-");
    sb_append_int(sb, 2);
    string texto = sb_finish(sb);
    assert(texto == "Kaz-2" && texto.starts_with("Kaz"), "StringBuilder");
    runoff("sb:", texto.upper());
}
```

## 8.5 Sistema de Arquivos (`fs.*` / `file_*`)

- `fs.read(path)` / `file_read(path): string`, `fs.read_bytes(path): array[u8]`
- `fs.write(path, conteudo)` / `file_write(path, conteudo): int`
- `fs.write_bytes(path, array[int] bytes)` / `file_write_bytes(...)`, `fs.append(path, conteudo)`
- `fs.exists(path)` / `file_exists(path): bool`, `fs.remove(path)` / `file_delete(path): int`
- `fs.mkdir(path)`, `fs.rmdir(path)`, `fs.read_dir(path): array[string]`, `fs.copy(src, dst)`, `fs.rename(src, dst)`, `fs.is_dir(path)`, `fs.size(path)`, `fs.stat_size(path)`
- Handles de streaming e storage atômico: `file_open(path, mode)`, `file_read_chunk(h, n)`, `file_write_chunk(h, s)`, `file_pread(h, buf, off, len)`, `file_pwrite(h, buf, off, len)`, `file_sync(h)`, `file_truncate(h, size)`, `file_lock(h, excl)`, `file_unlock(h)`, `file_close(h)`

## 8.6 Criptografia e Segurança (`crypto.*` / `crypto_*`)

- `crypto_sha256(str): string`, `crypto_md5(str): string`, `crypto_hmac_sha256(key, msg): string`
- `crypto_base64_encode(str): string`, `crypto_base64_decode(str): string`
- `crypto_random_bytes(n): array[u8]` — CSPRNG do sistema operacional (`getrandom` Linux / `BCryptGenRandom` Win64)
- `crypto_const_time_equal(a, b): bool` — comparação em tempo constante contra *timing attacks*

```kaz
function main() {
    string h = crypto_sha256("kaz");
    array[u8] rnd = crypto_random_bytes(16);
    bool eq = crypto_const_time_equal("segredo", "segredo");
    assert(h.len == 64 && rnd.len == 16 && eq, "builtins crypto");
    runoff("sha256:", h);
}
```

## 8.7 Tempo de Alta Resolução (`time_*`)

- `time_now_us(): int`, `time_now_ms(): int`, `time_now_secs(): int`, `sleep_ms(ms)`
- `time_format_iso8601(ms): string`, `time_parse_iso8601(iso): int`

## 8.8 Buffers Brutos Verificados (`buf_*`) e Arenas Explícitas (`arena_*`)

Buffers brutos alocam memória protegida por cabeçalho mágico `'KAZB'` e checagem de limites em bytes em toda leitura/escrita; `buf_free` invalida o magic para detectar *use-after-free* imediatamente:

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
    assert(v1 == 123456 && math.abs(v2 - 3.25) < 0.000001, "buffer bruto");
    runoff("buf ok:", v1, v2);
}
```

## 8.9 JSON, Regex, Conjuntos, Rede/TLS, SQLite Embutido & Concorrência *(Ativos na v1.8.0-stable)*

- **`json.*`:** `json_parse(raw): any`, `json_stringify(val): string` (com serialização de metadados em structs).
- **`regex.*`:** `regex_match(pat, text)`, `regex_find(pat, text)`, `regex_replace(pat, text, repl)` (`<regex.h>` POSIX no Linux, Thompson NFA no Win64).
- **Conjuntos e Helpers de Array:** `Set[T]` (`set_new`, `set_add`, `set_has`, `set_remove`, `set_len`, `set_values`), `arr_sort`, `arr_reverse`, `arr_slice`, `arr_join`, `str_chars`, `str_format`, `math.random()`.
- **`net.*`:** `net_http_get`, `net_http_post` (com guarda CRLF + HTTPS TLS 1.2/1.3 nativo do SO verificado via `dlopen("libssl.so.*")` no Linux e `winhttp.dll` no Windows), `net_tcp_{listen,port,accept,connect,read,write,close}`.
- **`db.*` (`libkazrt_db.a`):** `db_open(path)`, `db_exec(h, sql)`, `db_query(h, sql)`, `db_close(h)`.
- **Concorrência:** `thread_spawn(fn, arg?)`, `thread_join(h)`, `mutex_{new,lock,unlock,free}`, `chan_{new,send,recv,close,free}`.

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

## 8.10 Roadmap Fase 7 *(Trabalho Futuro)*

- Criptografia assimétrica: assinaturas Ed25519 / X25519 e listeners TLS server-side
- Runtime `async`/`await` estruturado sobre event loop não-bloqueante
- Expansão do ecossistema de IA (`lora-merge`, Multi-LoRA, `moe-prune`, `pretrain` nativo, encoders visuais multimodais)

---

# Capítulo 9: Ferramentas CLI e Testes Unitários Nativos

## 9.1 Comandos CLI Ativos (`kaz` & `kaz-lsp`)

| Comando | Ação |
| :--- | :--- |
| `kaz build [--target linux\|win64] [--release] [--debug\|-g] [arq\|kaz.json] [-o out]` | Compila para ELF64 Linux ou PE32+ Win64 (`--strip-all` ou DWARF `.debug_*`) |
| `kaz run [arq\|kaz.json] [-- args...]` | Compila em `/tmp`, executa nativamente repassando args e remove temporário |
| `kaz check [arq\|kaz.json]` | Executa apenas Loader + Parser + Sema (resolve `kaz.json` se omitido) |
| `kaz test [dir\|arq.kaz]` (ou `kaz --test`) | Descobre `test_*.kaz` / `*_test.kaz` (ou arquivo único) e executa nativamente |
| `kaz new <nome>` | Cria `<nome>/kaz.json`, `src/main.kaz` e `tests/test_main.kaz` |
| `kaz fmt [--check] <arq.kaz\|dir>` | Formata código Kaz (4 espaços, preserva comentários, idempotente) |
| `kaz <arq.kaz> <saida.asm>` | Emite assembly NASM x86-64 otimizado diretamente |
| `kaz-lsp [--version\|--help]` | Language Server JSON-RPC 2.0 self-hosted (`stdin`/`stdout`) |
| `kaz --version` / `kaz --help` | Exibe versão do compilador (`kaz 1.8.0-stable`) e instruções de uso |

Pânicos em runtime (`assert`, OOB, divisão por zero e estouro de pilha) reportam automaticamente `arquivo:linha` no `stderr` quando não capturados por `try/catch`.

## 9.2 Testes Unitários Nativos (`test "..." { ... }`)

Testes são declarações de primeira classe na linguagem, compilados nativamente via `kaz test <arquivo.kaz>`:

```kaz
test "aritmetica e precisao decimal" {
    assert(2 + 2 == 4, "soma basica");
    assert(0.10m + 0.20m == 0.30m, "decimal exato");
}

test "operacoes de array e map" {
    array[int] xs = [1, 2, 3];
    xs.push(4);
    assert(xs.len == 4 && xs[3] == 4, "array push");

    map[string, int] m = { "a": 10 };
    m["b"] = 20;
    assert(m["a"] + m["b"] == 30, "soma map");
}
```

---

# Capítulo 10: Compilador AOT Self-Hosted e Soberania de Bootstrap

## 10.1 O Pipeline Self-Hosted da Fase 5

O compilador de produção vive integralmente em `compiler/`:

- `token.kaz`, `lexer.kaz` — varredor zero-copy por byte com montagem de strings via `StringBuilder`
- `ast.kaz`, `parser.kaz` — AST alocada em arena com contagem *fail-fast* de erros
- `loader.kaz` — resolvedor em grafo de módulos com detecção de ciclos DFS, `kaz.json` e busca global em `stdlib/`
- `sema.kaz` — verificador de tipos estático, checagem de limites de literais, exaustividade de `match` e visibilidade `pub`
- `ir.kaz` — lowering para IR tipado em *Three-Address Code* (TAC) + *Control-Flow Graph* (CFG)
- `opt.kaz` — 5 passes de otimização:
  1. Dobramento de constantes e branches constantes (`opt_const_fold`)
  2. Propagação de cópias e coalescing de temporários (`opt_copy_prop`)
  3. Simplificação de saltos encadeados e Dead Code Elimination (`opt_dce_and_jumps`)
  4. Eliminação segura de *bounds checks* em loops (`opt_elim_bounds_checks`)
  5. *Inlining* de funções folha pequenas (`opt_inline_into_func`)
- `regalloc.kaz` — alocador linear-scan sobre 12 GPRs (`rcx, rdx, rsi, rdi, r8..r10` caller-saved; `rbx, r12..r15` callee-saved) e 14 XMMs (`xmm2..xmm15`), reservando `rax, r11, rsp, rbp, xmm0, xmm1` como scratch e forçando spill em frames com `try`/`catch`
- `aot_x64.kaz` — emissor NASM System V AMD64 com alinhamento nativo de 16 bytes (sem hacks de `-mstackrealign`), fusão `Cmp + BrIf`, singletons `.rodata` para enums e comparações tipadas inline

## 10.2 Linkagem Modular e Tamanho de Binário

O runtime C portável é dividido em três bibliotecas estáticas compiladas com `-ffunction-sections -fdata-sections` e `KAZ_ABI`:
- `libkazrt_core.a`: OS/processos (`kazrt_os_*`), memória slab ARC, strings com header de tamanho, maps, sets, `try`/`defer`, matemática, CSPRNG/criptografia, regex, JSON, HTTP/TCP e threads.
- `libkazrt_ai.a`: carregador KZM, kernels CPU AVX2/F16C, motor GPU Vulkan 1.1 + shaders SPIR-V embutidos, tokenizer, LoRA e servidor HTTP.
- `libkazrt_db.a`: bridge modular SQLite3 (linkada automaticamente somente quando chamadas `db_*` estão presentes).

A linkagem com `ld --gc-sections` descarta todos os símbolos não referenciados: um executável Kaz padrão no Linux tem **< 40 KB** e carrega **zero** símbolos de Vulkan/IA/SQLite (`vk_syms = 0`, `sqlite_deps = 0`).

## 10.3 Bootstrap Transacional LKG com Prova Fixed-Point

O `./bootstrap_sovereign.sh` impõe um gate transacional rigoroso:
1. Compila `libkazrt_core.a`, `libkazrt_ai.a` e `libkazrt_db.a` em área isolada `/tmp`.
2. Constrói o `Stage 1` usando o binário LKG verificado (`bootstrap/lkg/kaz_soberano.lkg`, validado por `sha256sum -c bootstrap/lkg/SHA256SUMS`).
3. Constrói o `Stage 2` usando o `Stage 1` e exige **assembly idêntico byte-a-byte** (`cmp -s stage1.asm stage2.asm`, ou `stage2.asm == stage3.asm` com `--allow-upgrade`).
4. Executa toda a suíte soberana de 109 testes (`scripts/test_sovereign.sh`, incluindo `lsp:e2e`, `net:tls-https-e2e` e auditoria PIE+Full RELRO) e compila `tools/kaz_ai` e `tools/kaz-lsp`.
5. Somente se todas as etapas retornarem `0`, promove atomicamente os novos binários.

**Desempenho Empírico (Verificado na v1.8.0-stable):**
- Autocompilação completa (`./kaz_soberano compiler/main.kaz /tmp/out.asm`): **~1,39 s** (com zero instruções `syscall` diretas).
- `fib(40)`: **~813 ms** (**5,77×** mais rápido que o AOT de pilha da Fase 4).
- `benches/suite_kaz.kaz` (`fib(26)` + loop 50k floats + 10k structs): **~2,2 ms no total**.

> **Nota de Roadmap (Fase 7):** A emissão binária direta ELF64/PE64 sem NASM/LD externo é uma otimização futura da Fase 7+ acoplada ao `aot_x64.kaz`. A compilação cruzada para Windows x64 (`--target win64` via `scripts/build_win64.sh`) está ativa na v1.8.0-stable.

---

# Capítulo 11: Memória Slab ARC Determinística e Garantias de Segurança

## 11.1 Alocador Slab de 64 KiB e Layout de Objetos

Todo objeto gerenciado no heap (`string`, `array`, `struct`, `enum` com payload, `map`) em `runtime/kazrt_mem.c` possui um prefixo de 32 bytes imediatamente antes do ponteiro de payload `p`:

```text
[p - 32]  u64 alloc_size     (contabilizado em s_heap_used para heap_set_limit)
[p - 24]  u32 refcount       (ARC determinístico thread-safe; 0xFFFFFFFF = .rodata estático)
[p - 20]  u16 tag            (1=STR, 2=ARR, 3=STRUCT, 4=ENUM, 5=MAP)
[p - 18]  u16 flags          (bit 0: estático, bit 1: slab, bit 2: managed_elems)
[p - 16]  u64 len            (comprimento O(1) de string / tamanho de map)
[p -  8]  u64 cap            (capacidade / auxiliar)
[p +  0]  payload ...        (UTF-8 terminado em '\0' para strings -> zero-copy FFI C)
```

- **Objetos Pequenos (`<= 256 B`):** Atendidos em `O(1)` por **páginas slab de 64 KiB** particionadas em classes de tamanho (`64 B`, `128 B`, `192 B`, `256 B`) com bitmap `live_bits` — eliminando pressão sobre `malloc`/`free` em loops intensos de structs/strings.
- **Objetos Grandes (`> 256 B`):** Gerenciados por `calloc`/`realloc`/`free` com tabela hash de ponteiros (`KazPtrSet`, load factor `<= 50%`) para validar ponteiros com segurança durante o unwind de frames.
- **Constantes sem Alocação:** Literais de string e enums sem payload residem em `.rodata` com `refcount = 0xFFFFFFFF`, ignorados por `retain`/`release` em uma única checagem de intervalo.

## 11.2 Liberação Determinística e Garantia de Vazamento Zero

O compilador emite transferências exatas de posse ARC (`ir_take_owned_for_transfer`, `IrRelease` em temporários de sentença e `kazrt_release_frame` no retorno e no unwind de `throw`), garantindo delta **`0` bytes** em `heap_used()` ao longo de loops com `map[k] = v`, `array[Struct]`, `try`/`catch` e `defer`:

```kaz
struct Item {
    int id;
    string nome;
}

function passo_trabalho(int n): int {
    array[Item] itens = [];
    for (int i = 0; i < 50; i = i + 1) {
        itens.push(Item { id: n + i, nome: "item_" + to_string(i) });
    }
    return itens.len;
}

function main() {
    int aquec = passo_trabalho(0);
    int h0 = heap_used();
    int total = 0;
    for (int r = 1; r <= 20; r = r + 1) {
        total += passo_trabalho(r);
    }
    int h1 = heap_used();
    assert(aquec == 50 && total == 1000 && h1 == h0, "slab ARC zero vazamento");
    runoff("ARC delta:", h1 - h0);
}
```

## 11.3 Segurança e Blindagem de Recursos

- **Teto Ativo de Heap (`heap_set_limit`):** Limita o total de bytes gerenciados no heap para impedir ataques de OOM/DoS em serviços contínuos; ultrapassar o teto dispara aborto limpo.
- **Guarda de Stack Overflow (`kaz_stack_limit`):** Todo prólogo de função compara `rsp` contra o limite de 7 MB inicializado em `_start`.
- **Limites em Arrays e Buffers:** Acessos fora dos limites em arrays e buffers `'KAZB'` disparam trap determinístico (capturável via `try`/`catch`).
- **Execução Segura de Processos:** `sys_exec(array[string])` chama `execvp` diretamente, eliminando interpolação via `/bin/sh`.

---

# Capítulo 12: Motor Soberano de IA (`kaz_ai`, `.kzm` e Vulkan Multi-GPU)

## 12.1 Arquitetura Real de Produção (Zero `llama.cpp`, Zero CUDA, Zero ROCm, Zero Python)

A stack universal de IA em produção do Kaz é compilada a partir de `tools/kaz_ai.kaz` linkado com `runtime/libkazrt_ai.a` em um único executável nativo de **~718 KB** (Linux) / **~819 KB** (Win64) (`kaz_ai`):

- **Backend CPU (`kazrt_cpu_engine.c`, `kazrt_cpu_kernels.c`):** Thread pool baseado em `futex` (< 0,5% de CPU ociosa) com kernels GEMV vetorizados em AVX2, FMA e F16C (tiling de 4 linhas), KV-cache com crescimento in-place e buffers scratch persistentes.
- **Backend GPU Vulkan 1.1 Multi-Fabricante (`kazrt_vk_core.c`, `kazrt_vk_engine.c`, `runtime/shaders/*.comp`):**
  - **30 shaders SPIR-V embutidos alinhados a 64 bytes** com grafo **1-submit por token** e **offload híbrido VRAM + CPU/RAM** automático (`KAZ_GPU_LAYERS`, `KAZ_VRAM_MB`).
  - Atenção GQA com *online softmax*, Sliding Window + Dual RoPE, RoPE scaling Llama 3 / YaRN / LongRoPE e **DeepSeek-V2/V3 MLA** (sem teto fixo de 2048 tokens).
  - Shaders agnósticos de subgroup usando `gl_SubgroupSize` / `gl_SubgroupID` / `gl_SubgroupInvocationID` (com `VK_EXT_subgroup_size_control` quando disponível), validados matematicamente entre **Wave32 (NVIDIA)** e **Wave8/16/64 (Intel/AMD/llvmpipe)** com `|ΔNLL| = 0.000000` e **0 hazards no Khronos SyncVal**.
- **Arquiteturas Universais, GGUF v2/v3, FP8/MXFP4 e LoRA:** **Importador nativo GGUF v2/v3 em C puro** (`kazrt_gguf.c`, 11 tipos GGML), ingestão SafeTensors `BF16`/`F16`/`F32`/`FP8`/`MXFP4`, Gemma 1/2/3 (RMSNorm +1, Quad-Norm, GeGLU, softcaps), GPT-NeoX/Pythia/StarCoder2/Falcon, Sparse MoE (até 256 experts, roteamento softmax e sigmoid), tokenizer Unigram/ByteFallback, 7 templates de chat, inferência LoRA dinâmica (`lora_load`, `lora_clear`) e treino nativo QLoRA/LoRA (`kaz_ai lora-train` com `--save-every` / `--resume`).

> **Roadmap Fase 7:** O protótipo histórico de 7 fases em `compiler/ai/` está arquivado em `archive/experimental/`. `lora-merge`, Multi-LoRA, `moe-prune`, `pretrain` nativo e encoders visuais multimodais fazem parte da **Fase 7**.

## 12.2 O Formato Binário `.kzm` (`"KAZM"`)

Modelos são armazenados em contêineres `.kzm` mapeados com `mmap` zero-copy (`runtime/kazrt_model.c`):

- **Cabeçalho de 64 Bytes:**
  - `0x00`: magic de 4 bytes `"KAZM"`
  - `0x04`: `u32 version`, `0x08`: `u32 arch`, `0x0C`: `u32 layers`, `0x10`: `u32 hidden_dim`, `0x14`: `u32 heads`, `0x18`: `u32 vocab`
  - `0x20`: `u32 tensor_count`
  - `0x28`: `u64 tensor_dir_offset` (vetor de descritores de 128 bytes por tensor, indexado na carga em tabela hash FNV-1a `O(1)`)
  - `0x38`: `u64 data_offset` (payloads de tensores alinhados a 64 bytes)

## 12.3 Formatos de Quantização Alinhados a Hardware (KZQ)

Cada bloco quantizado codifica **32 pesos** com uma **escala BF16 de 2 bytes**:

| `qtype` | Formato | Tamanho do Bloco (32 pesos) | Bits/Peso | Observações |
| :---: | :--- | :---: | :---: | :--- |
| `0` | `F32` | 128 B | 32,0 | Precisão completa |
| `1` | `BF16` / `F16` | 64 B | 16,0 | Empacotamento lossless direto de `.safetensors` |
| `2` | `KZQ8` | 34 B (2B BF16 + 32B int8) | 8,50 | 8 bits quase sem perda (`mode=8`, CPU AVX2 + GPU Vulkan) |
| `8` | `KZQ6` | 26 B (2B FP16 + 24B 6-bit) | 6,50 | 6 bits de alta precisão (`mode=6`, CPU AVX2 + GPU Vulkan) |
| `7` | `KZQ4A` | 20 B (2B FP16 scale + 2B FP16 min + 16B u4) | 5,00 | 4 bits assimétrico FP16 (`mode=4a`, ideal com `--imatrix`) |
| `3` | `KZQ4` (`KZQ-4B`) | 18 B (2B BF16 + 16B 4-bit) | 4,50 | 4 bits padrão (CPU AVX2 + GPU Vulkan) |
| `4` | `KZQ4S` | 14 B (2B BF16 + 12B 3-bit) | 3,50 | Alta compressão 3,5 bits (CPU AVX2 + GPU Vulkan) |
| `3+4` | `KZQ-37` | Híbrido 18B / 14B | ~3,7–4,0 | Quantização mista guiada por MSE por tensor |
| `5` | `KZQ-2X` | 12 B | 3,00 | Ultra-compacto experimental (fallback CPU) |

## 12.4 Referência CLI `kaz_ai` e Benchmarks Verificados

```bash
# Importar GGUF v2/v3 direto para KZQ4A .kzm (zero llama.cpp / zero Python)
kaz_ai import-gguf ./modelo-Q4_K_M.gguf modelo-kzq4a.kzm 4a 8

# Ou converter pasta HuggingFace .safetensors (BF16/FP8/MXFP4) com imatrix opcional
kaz_ai convert ./pasta_hf_model modelo-kzq4s.kzm 4s 8

# Inspecionar hardware (GPU Vulkan) ou metadados do modelo em JSON
kaz_ai info --hw
kaz_ai info modelo-kzq4s.kzm

# Inferência por prompt único (KAZ_GPU=0 força CPU AVX2)
kaz_ai chat modelo-kzq4s.kzm tokenizer.json "Explique a ABI System V x86-64" 128 0.7

# Servidor HTTP compatível com OpenAI (/v1/chat/completions, /v1/models, /generate)
kaz_ai serve modelo-kzq4s.kzm tokenizer.json 8080 meu_token_secreto

# Benchmark de throughput em GPU e avaliação de perplexidade
kaz_ai bench-gpu modelo-kzq4s.kzm 16 64
kaz_ai eval-ppl modelo-kzq4s.kzm tokenizer.json perguntas.txt - 0
```

**Resultados Empíricos Verificados (v1.8.0-stable — NVIDIA GTX 1660, Vulkan 1.1):**
- **OLMoE-1B-7B (`KZQ4S`, 64 experts, top-8 ativos):** **208,7 tok/s prefill**, **194,3 tok/s decode**
- **Paridade Matemática Multi-GPU (Wave32 GTX 1660 vs. Wave8 `llvmpipe`):** **`|ΔNLL| = 0.000000`**, **0 erros de validação Vulkan / SyncVal**.

---

*Construído e validado contra `kaz 1.8.0-stable (self-hosted x86-64)`. Todo bloco ` ```kaz ` deste livro é validado diretamente por `scripts/test_doctests.kaz`.*
