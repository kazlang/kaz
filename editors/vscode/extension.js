"use strict";

const vscode = require("vscode");
const cp = require("child_process");
const fs = require("fs");
const path = require("path");
const os = require("os");

let lspProc = null;
let lspReady = false;
let nextReqId = 1;
let rxBuffer = Buffer.alloc(0);
let pendingRequests = new Map();
let diagnosticCollection = null;
let outputChannel = null;

function resolveLspExecutable() {
    const cfg = vscode.workspace.getConfiguration("kaz");
    const customPath = (cfg.get("lsp.path") || "").trim();
    if (customPath && fs.existsSync(customPath)) {
        return customPath;
    }

    const isWin = process.platform === "win32";
    const binName = isWin ? "kaz-lsp.exe" : "kaz-lsp";
    const candidates = [];

    if (isWin) {
        if (process.env.LOCALAPPDATA) {
            candidates.push(path.join(process.env.LOCALAPPDATA, "Kaz", "bin", binName));
        }
        if (process.env.USERPROFILE) {
            candidates.push(path.join(process.env.USERPROFILE, ".kaz", "bin", binName));
        }
    } else {
        candidates.push(path.join(os.homedir(), ".kaz", "bin", binName));
        candidates.push(path.join("/usr/local/bin", binName));
        candidates.push(path.join("/usr/bin", binName));
    }

    for (const c of candidates) {
        try {
            if (fs.existsSync(c)) {
                return c;
            }
        } catch (_) {
            // ignore
        }
    }

    const pathEnv = process.env.PATH || "";
    const sep = isWin ? ";" : ":";
    for (const dir of pathEnv.split(sep)) {
        if (!dir) continue;
        const p = path.join(dir, binName);
        try {
            if (fs.existsSync(p)) {
                return p;
            }
        } catch (_) {
            // ignore
        }
    }

    return null;
}

function sendJsonRpc(payload) {
    if (!lspProc || !lspProc.stdin || lspProc.killed) {
        return false;
    }
    const body = Buffer.from(JSON.stringify(payload), "utf8");
    const header = Buffer.from("Content-Length: " + body.length + "\r\n\r\n", "ascii");
    try {
        lspProc.stdin.write(Buffer.concat([header, body]));
        return true;
    } catch (err) {
        if (outputChannel) {
            outputChannel.appendLine("Erro ao enviar mensagem LSP: " + err.message);
        }
        return false;
    }
}

function sendRequest(method, params) {
    return new Promise((resolve) => {
        const id = nextReqId++;
        const timer = setTimeout(() => {
            if (pendingRequests.has(id)) {
                pendingRequests.delete(id);
                resolve(null);
            }
        }, 5000);

        pendingRequests.set(id, (result) => {
            clearTimeout(timer);
            resolve(result);
        });

        const ok = sendJsonRpc({
            jsonrpc: "2.0",
            id: id,
            method: method,
            params: params
        });
        if (!ok) {
            clearTimeout(timer);
            pendingRequests.delete(id);
            resolve(null);
        }
    });
}

function sendNotification(method, params) {
    sendJsonRpc({
        jsonrpc: "2.0",
        method: method,
        params: params
    });
}

function toVscodeRange(r) {
    if (!r || !r.start || !r.end) {
        return new vscode.Range(0, 0, 0, 1);
    }
    return new vscode.Range(
        Math.max(0, r.start.line || 0),
        Math.max(0, r.start.character || 0),
        Math.max(0, r.end.line || 0),
        Math.max(0, r.end.character || 0)
    );
}

function handleMessage(msg) {
    if (!msg) return;

    if (Object.prototype.hasOwnProperty.call(msg, "id")) {
        const cb = pendingRequests.get(msg.id);
        if (cb) {
            pendingRequests.delete(msg.id);
            cb(Object.prototype.hasOwnProperty.call(msg, "result") ? msg.result : null);
        }
        return;
    }

    if (msg.method === "textDocument/publishDiagnostics" && msg.params && diagnosticCollection) {
        const uriStr = msg.params.uri;
        if (!uriStr) return;
        const uri = vscode.Uri.parse(uriStr);
        const list = Array.isArray(msg.params.diagnostics) ? msg.params.diagnostics : [];
        const diags = list.map((d) => {
            const sev = d.severity === 2
                ? vscode.DiagnosticSeverity.Warning
                : vscode.DiagnosticSeverity.Error;
            const diag = new vscode.Diagnostic(toVscodeRange(d.range), d.message || "Erro", sev);
            diag.source = d.source || "kaz-lsp";
            return diag;
        });
        diagnosticCollection.set(uri, diags);
    }
}

function onStdoutData(chunk) {
    rxBuffer = Buffer.concat([rxBuffer, chunk]);
    while (true) {
        const hdrEnd = rxBuffer.indexOf("\r\n\r\n");
        if (hdrEnd === -1) break;

        const hdrText = rxBuffer.slice(0, hdrEnd).toString("ascii");
        const m = hdrText.match(/Content-Length:\s*(\d+)/i);
        if (!m) {
            rxBuffer = rxBuffer.slice(hdrEnd + 4);
            continue;
        }
        const len = parseInt(m[1], 10);
        const total = hdrEnd + 4 + len;
        if (rxBuffer.length < total) break;

        const bodyText = rxBuffer.slice(hdrEnd + 4, total).toString("utf8");
        rxBuffer = rxBuffer.slice(total);

        try {
            const parsed = JSON.parse(bodyText);
            handleMessage(parsed);
        } catch (err) {
            if (outputChannel) {
                outputChannel.appendLine("JSON invalido de kaz-lsp: " + err.message);
            }
        }
    }
}

async function startLsp() {
    const cfg = vscode.workspace.getConfiguration("kaz");
    if (cfg.get("lsp.enabled") === false) {
        return;
    }

    const exe = resolveLspExecutable();
    if (!exe) {
        if (outputChannel) {
            outputChannel.appendLine("kaz-lsp nao encontrado no PATH ou ~/.kaz/bin; recursos LSP desabilitados.");
        }
        return;
    }

    try {
        lspProc = cp.spawn(exe, [], { stdio: ["pipe", "pipe", "pipe"] });
    } catch (err) {
        if (outputChannel) {
            outputChannel.appendLine("Falha ao iniciar kaz-lsp: " + err.message);
        }
        lspProc = null;
        return;
    }

    lspProc.stdout.on("data", onStdoutData);
    lspProc.stderr.on("data", (d) => {
        if (outputChannel) outputChannel.append(d.toString("utf8"));
    });
    lspProc.on("exit", () => {
        lspReady = false;
        lspProc = null;
        for (const cb of pendingRequests.values()) {
            cb(null);
        }
        pendingRequests.clear();
    });

    const folders = vscode.workspace.workspaceFolders;
    const rootUri = folders && folders.length > 0 ? folders[0].uri.toString() : null;
    const initRes = await sendRequest("initialize", {
        processId: process.pid,
        rootUri: rootUri,
        capabilities: {}
    });

    if (initRes) {
        lspReady = true;
        sendNotification("initialized", {});
        for (const doc of vscode.workspace.textDocuments) {
            if (doc.languageId === "kaz") {
                sendNotification("textDocument/didOpen", {
                    textDocument: {
                        uri: doc.uri.toString(),
                        languageId: "kaz",
                        version: doc.version,
                        text: doc.getText()
                    }
                });
            }
        }
    }
}

function activate(context) {
    outputChannel = vscode.window.createOutputChannel("Kaz Language Server");
    diagnosticCollection = vscode.languages.createDiagnosticCollection("kaz");
    context.subscriptions.push(outputChannel, diagnosticCollection);

    context.subscriptions.push(
        vscode.workspace.onDidOpenTextDocument((doc) => {
            if (lspReady && doc.languageId === "kaz") {
                sendNotification("textDocument/didOpen", {
                    textDocument: {
                        uri: doc.uri.toString(),
                        languageId: "kaz",
                        version: doc.version,
                        text: doc.getText()
                    }
                });
            }
        }),
        vscode.workspace.onDidChangeTextDocument((ev) => {
            if (lspReady && ev.document.languageId === "kaz") {
                sendNotification("textDocument/didChange", {
                    textDocument: {
                        uri: ev.document.uri.toString(),
                        version: ev.document.version
                    },
                    contentChanges: [{ text: ev.document.getText() }]
                });
            }
        }),
        vscode.workspace.onDidSaveTextDocument((doc) => {
            if (lspReady && doc.languageId === "kaz") {
                sendNotification("textDocument/didSave", {
                    textDocument: { uri: doc.uri.toString() },
                    text: doc.getText()
                });
            }
        }),
        vscode.workspace.onDidCloseTextDocument((doc) => {
            if (doc.languageId === "kaz") {
                diagnosticCollection.delete(doc.uri);
                if (lspReady) {
                    sendNotification("textDocument/didClose", {
                        textDocument: { uri: doc.uri.toString() }
                    });
                }
            }
        })
    );

    context.subscriptions.push(
        vscode.languages.registerHoverProvider("kaz", {
            async provideHover(doc, pos) {
                if (!lspReady) return null;
                const res = await sendRequest("textDocument/hover", {
                    textDocument: { uri: doc.uri.toString() },
                    position: { line: pos.line, character: pos.character }
                });
                if (!res || !res.contents) return null;
                const val = typeof res.contents === "string"
                    ? res.contents
                    : (res.contents.value || "");
                if (!val) return null;
                return new vscode.Hover(new vscode.MarkdownString(val));
            }
        }),
        vscode.languages.registerDefinitionProvider("kaz", {
            async provideDefinition(doc, pos) {
                if (!lspReady) return null;
                const res = await sendRequest("textDocument/definition", {
                    textDocument: { uri: doc.uri.toString() },
                    position: { line: pos.line, character: pos.character }
                });
                if (!res || !res.uri) return null;
                return new vscode.Location(vscode.Uri.parse(res.uri), toVscodeRange(res.range));
            }
        }),
        vscode.languages.registerDocumentFormattingEditProvider("kaz", {
            async provideDocumentFormattingEdits(doc) {
                if (!lspReady) return [];
                const res = await sendRequest("textDocument/formatting", {
                    textDocument: { uri: doc.uri.toString() },
                    options: { tabSize: 4, insertSpaces: true }
                });
                if (!Array.isArray(res)) return [];
                return res.map((ed) => new vscode.TextEdit(toVscodeRange(ed.range), ed.newText || ""));
            }
        })
    );

    startLsp();
}

async function deactivate() {
    if (lspProc && !lspProc.killed) {
        if (lspReady) {
            await sendRequest("shutdown", {});
            sendNotification("exit", {});
        }
        try {
            lspProc.kill();
        } catch (_) {
            // ignore
        }
    }
    lspProc = null;
    lspReady = false;
}

module.exports = {
    activate,
    deactivate
};
