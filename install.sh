#!/usr/bin/env bash
# ==============================================================================
#   Kaz Programming Language v1.7.3-stable — Official Linux x86_64 Installer
#   Copyright (c) 2026 Armando Soares. All rights reserved.
# ==============================================================================
set -euo pipefail

KAZ_VERSION="1.7.3-stable"
TARBALL_NAME="kaz-1.7.3-stable-linux-x86_64.tar.gz"
INSTALL_ROOT="${HOME}/.kaz"
BIN_DIR="${INSTALL_ROOT}/bin"
LIB_DIR="${INSTALL_ROOT}/lib"
STDLIB_DIR="${INSTALL_ROOT}/stdlib"

echo "========================================================"
echo "     Kaz Programming Language — Official Installer      "
echo "                 Version ${KAZ_VERSION}                 "
echo "========================================================"
echo ""

ARCH="$(uname -m)"
if [ "$ARCH" != "x86_64" ] && [ "$ARCH" != "amd64" ]; then
    echo "ERROR: Unsupported architecture '${ARCH}'. Linux x86_64 is required." >&2
    exit 1
fi

SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

TMP_DIR=""
cleanup() {
    if [ -n "${TMP_DIR}" ] && [ -d "${TMP_DIR}" ]; then
        rm -rf "${TMP_DIR}"
    fi
}
trap cleanup EXIT

PKG_ROOT=""
if [ -n "${SCRIPT_DIR}" ] && [ -f "${SCRIPT_DIR}/bin/kaz" ]; then
    PKG_ROOT="${SCRIPT_DIR}"
    echo "Local release archive detected: ${PKG_ROOT}"
else
    TMP_DIR="$(mktemp -d /tmp/kaz_install.XXXXXX)"
    ARCHIVE="${TMP_DIR}/${TARBALL_NAME}"
    URLS=(
        "https://github.com/kazlang/kaz/releases/download/v${KAZ_VERSION}/${TARBALL_NAME}"
        "https://github.com/kazlang/kaz/releases/latest/download/${TARBALL_NAME}"
        "https://kazlang.xyz/downloads/${TARBALL_NAME}"
    )

    DOWNLOADED=0
    for url in "${URLS[@]}"; do
        echo "Downloading ${TARBALL_NAME} from ${url}..."
        if command -v curl >/dev/null 2>&1; then
            if curl -fL --progress-bar "$url" -o "$ARCHIVE"; then
                DOWNLOADED=1
                break
            fi
        elif command -v wget >/dev/null 2>&1; then
            if wget -q --show-progress "$url" -O "$ARCHIVE"; then
                DOWNLOADED=1
                break
            fi
        else
            echo "ERROR: Neither 'curl' nor 'wget' was found. Please install one and retry." >&2
            exit 1
        fi
    done

    if [ "${DOWNLOADED}" -ne 1 ]; then
        echo "ERROR: Could not download ${TARBALL_NAME}." >&2
        echo "Download manually at: https://github.com/kazlang/kaz/releases" >&2
        exit 1
    fi

    tar -xzf "$ARCHIVE" -C "$TMP_DIR"
    PKG_ROOT="$(find "$TMP_DIR" -maxdepth 2 -type f -path '*/bin/kaz' -exec dirname {} \; | head -n 1 | xargs -r dirname)"
    if [ -z "${PKG_ROOT}" ] || [ ! -f "${PKG_ROOT}/bin/kaz" ]; then
        echo "ERROR: Extracted archive does not contain bin/kaz." >&2
        exit 1
    fi
fi

# 1. Install binaries, runtime libraries, and stdlib
mkdir -p "${BIN_DIR}" "${LIB_DIR}" "${STDLIB_DIR}"

cp -f "${PKG_ROOT}/bin/kaz" "${BIN_DIR}/kaz"
chmod +x "${BIN_DIR}/kaz"
echo "OK: Installed ${BIN_DIR}/kaz"

for extra_bin in kaz_ai kaz-lsp; do
    if [ -f "${PKG_ROOT}/bin/${extra_bin}" ]; then
        cp -f "${PKG_ROOT}/bin/${extra_bin}" "${BIN_DIR}/${extra_bin}"
        chmod +x "${BIN_DIR}/${extra_bin}"
        echo "OK: Installed ${BIN_DIR}/${extra_bin}"
    fi
done

for lib in libkazrt_core.a libkazrt_ai.a libkazrt_db.a; do
    if [ -f "${PKG_ROOT}/lib/${lib}" ]; then
        cp -f "${PKG_ROOT}/lib/${lib}" "${LIB_DIR}/${lib}"
        echo "OK: Installed ${LIB_DIR}/${lib}"
    fi
done

if [ -d "${PKG_ROOT}/stdlib" ]; then
    rm -rf "${STDLIB_DIR}"
    mkdir -p "${STDLIB_DIR}"
    cp -r "${PKG_ROOT}/stdlib/." "${STDLIB_DIR}/"
    echo "OK: Installed stdlib in ${STDLIB_DIR}"
fi

# 2. Configure PATH and KAZ_HOME in shell profiles
PATH_LINE='export PATH="$HOME/.kaz/bin:$PATH"'
HOME_LINE='export KAZ_HOME="$HOME/.kaz"'
SHELL_FILES=("${HOME}/.bashrc" "${HOME}/.zshrc" "${HOME}/.bash_profile" "${HOME}/.profile")
UPDATED=0

for rc in "${SHELL_FILES[@]}"; do
    if [ -f "${rc}" ]; then
        if ! grep -q '\.kaz/bin' "${rc}"; then
            printf '\n%s\n%s\n' "${HOME_LINE}" "${PATH_LINE}" >> "${rc}"
            echo "OK: Added Kaz to PATH in ${rc}"
            UPDATED=$((UPDATED + 1))
        fi
    fi
done

if [ "${UPDATED}" -eq 0 ] && [ ! -f "${HOME}/.profile" ]; then
    printf '%s\n%s\n' "${HOME_LINE}" "${PATH_LINE}" > "${HOME}/.profile"
    echo "OK: Created ${HOME}/.profile with Kaz PATH"
fi

# 3. Install VS Code / Lumina IDE extension if present
EXT_SRC=""
if [ -d "${PKG_ROOT}/editors/vscode" ]; then
    EXT_SRC="${PKG_ROOT}/editors/vscode"
elif [ -n "${SCRIPT_DIR}" ] && [ -d "${SCRIPT_DIR}/editors/vscode" ]; then
    EXT_SRC="${SCRIPT_DIR}/editors/vscode"
fi

if [ -n "${EXT_SRC}" ]; then
    IDE_TARGETS=(
        "${HOME}/.vscode/extensions/kaz-language"
        "${HOME}/.vscode-insiders/extensions/kaz-language"
        "${HOME}/.lumina-editor/extensions/kaz-language"
        "${HOME}/.lumina-editor-dev/extensions/kaz-language"
    )
    for ide in "${IDE_TARGETS[@]}"; do
        root_editor="$(dirname "$(dirname "${ide}")")"
        if [ -d "${root_editor}" ]; then
            rm -rf "${ide}"
            mkdir -p "${ide}"
            cp -r "${EXT_SRC}/." "${ide}/"
            echo "OK: IDE extension installed in ${ide}"
        fi
    done
fi

# 4. Verify installation
echo ""
echo "Verifying installation..."
if "${BIN_DIR}/kaz" --version >/dev/null 2>&1; then
    echo "OK: $("${BIN_DIR}/kaz" --version)"
fi
if [ -x "${BIN_DIR}/kaz-lsp" ]; then
    echo "OK: $("${BIN_DIR}/kaz-lsp" --version)"
fi

echo ""
echo "========================================================"
echo "  Kaz ${KAZ_VERSION} installed successfully!"
echo "  Restart your shell or run:"
echo "    export KAZ_HOME=\"\$HOME/.kaz\""
echo "    export PATH=\"\$HOME/.kaz/bin:\$PATH\""
echo "  Commands: kaz --help | kaz new app | kaz run | kaz build"
echo "========================================================"
