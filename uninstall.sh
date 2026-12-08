#!/usr/bin/env bash
# ==============================================================================
#   Kaz Programming Language — Official Linux Uninstaller
#   Copyright (c) 2026 Armando Soares. All rights reserved.
# ==============================================================================
set -euo pipefail

echo "========================================================"
echo "     Kaz Programming Language — Official Uninstaller    "
echo "========================================================"
echo ""

echo "[1/4] Stopping running Kaz processes..."
pkill -x kaz 2>/dev/null || true
pkill -x kaz-lsp 2>/dev/null || true
pkill -x kaz_ai 2>/dev/null || true
echo "  OK: No active Kaz processes."

echo ""
echo "[2/4] Removing ~/.kaz installation directory..."
INSTALL_DIR="${HOME}/.kaz"
if [ -d "${INSTALL_DIR}" ]; then
    rm -rf "${INSTALL_DIR}"
    echo "  OK: Removed ${INSTALL_DIR}"
else
    echo "  OK: ${INSTALL_DIR} not found (already removed)."
fi

echo ""
echo "[3/4] Cleaning PATH and KAZ_HOME from shell profiles..."
SHELL_FILES=("${HOME}/.bashrc" "${HOME}/.zshrc" "${HOME}/.bash_profile" "${HOME}/.profile")
for rc in "${SHELL_FILES[@]}"; do
    if [ -f "${rc}" ] && grep -qE '\.kaz/bin|KAZ_HOME="\$HOME/\.kaz"' "${rc}"; then
        grep -vE '\.kaz/bin|KAZ_HOME="\$HOME/\.kaz"' "${rc}" > "${rc}.kaz_tmp" && mv "${rc}.kaz_tmp" "${rc}"
        echo "  OK: Cleaned ${rc}"
    fi
done

echo ""
echo "[4/4] Removing VS Code / Lumina IDE extensions..."
IDE_DIRS=(
    "${HOME}/.vscode/extensions"
    "${HOME}/.vscode-insiders/extensions"
    "${HOME}/.lumina-editor/extensions"
    "${HOME}/.lumina-editor-dev/extensions"
)
for dir in "${IDE_DIRS[@]}"; do
    if [ -d "${dir}" ]; then
        for match in "${dir}"/*kaz-language*; do
            if [ -d "${match}" ]; then
                rm -rf "${match}"
                echo "  OK: Removed ${match}"
            fi
        done
    fi
done

echo ""
echo "========================================================"
echo "  Kaz has been cleanly uninstalled."
echo "========================================================"
