# Kaz 🦅
### Linguagem de Programação de Sistemas Self-Hosted e Motor Nativo de IA

<p align="center">
    <img src="assets/kaz_logo_branco.png" width="420" alt="Kaz Logo">
</p>

<p align="center">
    <a href="https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable"><img src="https://img.shields.io/badge/versão-1.8.0--stable-purple.svg" alt="Versão"></a>
    <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/changelog-v1.8.0--stable-informational.svg" alt="Changelog"></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/Licença-KSL--1.0%20(Proprietária)-red.svg" alt="Licença: KSL-1.0 (Proprietária)"></a>
    <img src="https://img.shields.io/badge/plataformas-Linux%20x86__64%20%7C%20Windows%20x64-blue.svg" alt="Plataformas">
    <img src="https://img.shields.io/badge/compilador-Self--Hosted%20AOT%20x86--64-brightgreen.svg" alt="Self-Hosted AOT">
</p>

<p align="center">
    <b>🌐 Idioma / Language:</b>
    <a href="README.md"><b>English</b></a> |
    <b>Português (Brasil)</b> |
    <a href="https://kazlang.xyz"><b>Site Oficial (kazlang.xyz)</b></a>
</p>

---

## Sobre a Linguagem Kaz

**Kaz** é uma linguagem de programação compilada, fortemente tipada e independente, construída sobre um **compilador AOT nativo x86-64 100% self-hosted** para **Linux x86-64** e **Windows x64**, com gerenciamento de memória **Slab ARC determinístico sem GC**, biblioteca padrão completa, servidor de linguagem nativo (`kaz-lsp`) e motor compacto de inferência de IA em **CPU AVX2 + GPU Vulkan** (`kaz_ai`, formato `.kzm`) sem CUDA nem Python.

> 🔒 **Licença de Software Kaz 1.0 (`KSL-1.0`):** Software proprietário de código fechado, gratuito para baixar e desenvolver aplicações pessoais ou comerciais (você é 100% dono dos executáveis que compila). Redistribuição, modificação ou engenharia reversa da toolchain Kaz são proibidas sem autorização escrita. Consulte [LICENSE](LICENSE) para os termos completos. Os pacotes binários ficam em [GitHub Releases](https://github.com/kazlang/kaz/releases).

---

## Principais Recursos (`v1.8.0-stable`)

- **Compilador AOT x86-64 Self-Hosted (`kaz`):** Verificação estática de tipos com diagnósticos `arquivo:linha:coluna`, otimizador IR TAC/CFG, alocação linear-scan de registradores e compilação nativa para **Linux ELF64 (PIE + Full RELRO)** e **Windows PE32+ (`--target win64`)** gerando binários **< 40 KB** (stripped) com linkagem modular.
- **Memória Determinística sem GC:** ARC determinístico thread-safe sobre alocador Slab de 64 KiB, `defer` LIFO, `try`/`catch`/`throw` estruturado e teto ativo de heap (`heap_set_limit`).
- **Sistema de Tipos, Genéricos & Closures:** Inteiros de largura fixa (`i8`..`u64`), `f32`/`float`, **`decimal` exato de 64 bits** (escala 10⁴, sufixo `m`), `string` UTF-8 com interpolação `"v=${expr}"`, **slices** nativos (`a[start:end]`, `buf_slice`), **genéricos** compile-time (`struct`/`enum`/`function`/`impl`), **`Option[T]`/`Result[T, E]` + `?`**, **closures** com ARC (`fn(T): U`), `array[T]`, `map[K, V]`, `Set[T]` e encapsulamento `pub`.
- **Biblioteca Padrão Modular Completa:** Arquivos, streaming e storage atômico (`fs.*`/`file_pread`/`file_pwrite`/`file_sync`/`file_lock`/`fs_rename`), `proc_run` com pipes (zero shell), strings UTF-8 por codepoint, coleções, JSON (`json.*`), Regex (`regex.*`), TCP e HTTP/HTTPS com TLS 1.2/1.3 nativo do SO (`net.*`), SQLite embutido (`db.*`), `time.*` ISO-8601, CSPRNG + SHA-256 + HMAC-SHA256 (`crypto.*`) e concorrência nativa (`thread_spawn`, `Mutex`, `Channel`).
- **Toolchain Unificada & `kmod`:** `kaz new` (`kaz.json`), `kaz check`, `kaz run`, `kaz build [--target linux|win64] [--release] [-g]`, `kaz fmt [--check]`, `kaz test [dir|arq]` e módulos locais verificados por SHA-256 (`kaz mod init|add|list|verify`, `import "kmod:..."`).
- **Language Server Nativo (`kaz-lsp`) & Extensão IDE:** Diagnósticos em tempo real (incluindo avisos de shadowing), hover, go-to-definition cross-file/`kmod` e formatação para **VS Code** e **Lumina IDE** ([editors/vscode/](editors/vscode/)).
- **Motor Nativo de IA (`kaz_ai`):** Binário autônomo com backend CPU AVX2/FMA + GPU Vulkan 1.1 Wave-agnóstico (**54 shaders SPIR-V**, Batched Tiled GEMM Prefill, GPU Top-K Sampling e **offload híbrido VRAM + CPU/RAM**), **importador nativo GGUF v2/v3 em C puro**, `FP8`/`MXFP4`, **Quantização v2 (`imatrix`, `KZQ4A`, `KZQ6`, `KZQ8`)**, **treinamento LoRA/QLoRA nativo zero-Python (`kaz_ai lora-train`)**, Gemma 2/3, DeepSeek-V3 MLA e servidor HTTP compatível com OpenAI (`/v1/chat/completions`, `/v1/models`).

---

## Instalação (`v1.8.0-stable`)

### Linux (`x86_64`)

**Opção 1 — Instalador direto em 1 linha (instala em `~/.kaz/`):**
```bash
curl -fsSL https://raw.githubusercontent.com/kazlang/kaz/main/install.sh | bash
```

**Opção 2 — Pacote Debian / Ubuntu (`.deb`):**
Baixe `kaz_1.8.0-stable_amd64.deb` em [Releases](https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable) ou [kazlang.xyz](https://kazlang.xyz) e execute:
```bash
sudo dpkg -i kaz_1.8.0-stable_amd64.deb
```

**Opção 3 — Pacote Arch Linux (`.pkg.tar.zst`):**
```bash
sudo pacman -U kaz-1.8.0-stable-x86_64.pkg.tar.zst
```

**Opção 4 — Pacote Fedora / RHEL / openSUSE (`.rpm`):**
```bash
sudo rpm -Uvh kaz-1.8.0-stable.x86_64.rpm
```

**Opção 5 — Pacote Portátil (`.tar.gz`):**
```bash
tar -xzf kaz-1.8.0-stable-linux-x86_64.tar.gz
cd kaz-1.8.0-stable-linux-x86_64 && ./install.sh
```

> **Pré-requisitos no Linux para compilar programas `.kaz`:** `nasm`, `binutils` (`ld`) e `libsqlite3-dev` (somente se usar `db.*`).

### Windows (`x64`)

**Opção 1 — Instalador Gráfico Setup (Recomendado):**
Baixe e execute `kaz-v1.8.0-stable-windows-x64-setup.exe` em [Releases](https://github.com/kazlang/kaz/releases/tag/v1.8.0-stable) ou [kazlang.xyz](https://kazlang.xyz).

**Opção 2 — Instalador PowerShell em 1 linha (instala em `%USERPROFILE%\.kaz\`):**
```powershell
irm https://raw.githubusercontent.com/kazlang/kaz/main/install.ps1 | iex
```

**Opção 3 — Pacote Portátil (`.zip`):**
Extraia `kaz-1.8.0-stable-windows-x86_64.zip` e execute `install.bat` ou `.\install.ps1`.

### Desinstalação

- **Linux:** `./uninstall.sh` (ou `sudo dpkg -r kaz`, `sudo pacman -R kaz`, `sudo rpm -e kaz`)
- **Windows:** Execute `Uninstall.exe` pelo Menu Iniciar, ou `.\uninstall.ps1`

---

## Início Rápido

Crie e execute um novo projeto:
```bash
kaz new meu_app
cd meu_app
kaz check
kaz test
kaz run
kaz build --release -o meu_app
```

Ou compile um arquivo `.kaz` avulso:
```kaz
enum Status {
    Ok(decimal),
    Err(string)
}

function main() {
    decimal preco = 19.95m;
    decimal total = preco * 3m;
    Status st = Status::Ok(total);

    match (st) {
        Status::Ok(valor) => {
            println("Kaz v1.8.0-stable | Total: ${valor}");
        }
        Status::Err(msg) => {
            println("Erro: ${msg}");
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

## Documentação Oficial

Toda a documentação oficial está sincronizada em **Português (Brasil)** e **Inglês**:

| Recurso | Português (Brasil) | English |
| :--- | :--- | :--- |
| **O Livro Oficial do Kaz (Markdown)** | [docs/O_LIVRO_KAZ.pt-BR.md](docs/O_LIVRO_KAZ.pt-BR.md) | [docs/THE_KAZ_BOOK.md](docs/THE_KAZ_BOOK.md) |
| **O Livro Oficial do Kaz (PDF v1.8.0-stable)** | [O_Livro_da_Linguagem_Kaz_v1.8.0-stable.pdf](docs/O_Livro_da_Linguagem_Kaz_v1.8.0-stable.pdf) | [The_Kaz_Programming_Language_Book_v1.8.0-stable.pdf](docs/The_Kaz_Programming_Language_Book_v1.8.0-stable.pdf) |
| **Guia da Linguagem** | [docs/LANGUAGE_GUIDE.pt-BR.md](docs/LANGUAGE_GUIDE.pt-BR.md) | [docs/LANGUAGE_GUIDE.md](docs/LANGUAGE_GUIDE.md) |
| **Referência da Biblioteca Padrão** | [docs/STDLIB.pt-BR.md](docs/STDLIB.pt-BR.md) | [docs/STDLIB.md](docs/STDLIB.md) |
| **Extensão VS Code / Lumina IDE** | [editors/vscode/README.md](editors/vscode/README.md) | [editors/vscode/CHANGELOG.md](editors/vscode/CHANGELOG.md) |
| **Histórico de Versões** | [CHANGELOG.md](CHANGELOG.md) | [CHANGELOG.md](CHANGELOG.md) |

---

## Links e Ecossistema

- **Site Oficial & Sandbox no Navegador:** [https://kazlang.xyz](https://kazlang.xyz)
- **Releases & Checksums SHA-256:** [https://github.com/kazlang/kaz/releases](https://github.com/kazlang/kaz/releases)
- **Reportar Problemas:** [https://github.com/kazlang/kaz/issues](https://github.com/kazlang/kaz/issues)

---

© 2026 Armando Soares. Todos os direitos reservados.
