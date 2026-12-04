#!/usr/bin/env node
/**
 * 抖音百宝箱 MCP Server (stdio)
 *
 * 把本机的 douyin-open-cli 包成 MCP 工具，供任意支持 MCP 的宿主（千问办公 /
 * Claude / CodeBuddy / DS Bot ...）调用。
 *
 * 设计取舍：不逐个包命令，只给「通用执行器 + 4 个高频封装」。
 * CLI 有 9 个命令组上百个参数，逐条包会把工具表撑爆、且版本一变就过期；
 * 一个 dy_run 走 argv 数组直传，永远跟得上 CLI 自己的 --help。
 *
 * 安全：全程 spawn(execPath, argv)，不经 shell，不做字符串拼接，杜绝注入。
 * 写操作（publish / comment / avatar）默认走 --dry-run，要真发必须显式传
 * allow_write=true —— 这样宿主模型不会「顺手」把内容发出去。
 */

import { spawn } from "node:child_process";
import readline from "node:readline";
import { existsSync } from "node:fs";
import { join } from "node:path";
import { homedir } from "node:os";

/** 依次尝试：环境变量 → 各平台默认安装位置 → 交给 PATH 解析。 */
function resolveCli() {
  if (process.env.DOUYIN_CLI) return process.env.DOUYIN_CLI;
  const exe = process.platform === "win32" ? "douyin-open-cli.exe" : "douyin-open-cli";
  const candidates = [];
  if (process.env.LOCALAPPDATA) {
    candidates.push(join(process.env.LOCALAPPDATA, "douyin-open-cli", "bin", exe));
  }
  candidates.push(join(homedir(), ".douyin-open-cli", "bin", exe));
  candidates.push(join(homedir(), ".local", "bin", exe));
  candidates.push(join("/usr/local/bin", exe));
  candidates.push(join("/opt/homebrew/bin", exe));
  for (const c of candidates) {
    if (existsSync(c)) return c;
  }
  return exe; // 交给 PATH
}

const CLI = resolveCli();
const DEFAULT_TIMEOUT = Number(process.env.DOUYIN_CLI_TIMEOUT_MS || 180_000);
const MAX_OUTPUT = 60_000; // 截断，防止把整页 JSON 塞爆上下文

function log(...a) {
  process.stderr.write(`[douyin-mcp] ${a.join(" ")}\n`);
}

/** 执行 CLI，返回 {code, stdout, stderr}。永不 throw，错误转成结果。 */
function runCli(args, { timeout = DEFAULT_TIMEOUT } = {}) {
  return new Promise((resolve) => {
    if (CLI.includes("/") || CLI.includes("\\")) {
      if (!existsSync(CLI)) {
        resolve({ code: -1, stdout: "", stderr: `CLI 不存在: ${CLI}` });
        return;
      }
    }
    let stdout = "";
    let stderr = "";
    let settled = false;
    const child = spawn(CLI, args, {
      windowsHide: true,
      shell: false,
      env: { ...process.env, NO_COLOR: "1", DOUYIN_OPEN_CLI_NO_UPDATE_CHECK: "1" },
    });
    const timer = setTimeout(() => {
      if (settled) return;
      settled = true;
      try { child.kill(); } catch {}
      resolve({ code: -2, stdout, stderr: stderr + `\n超时 ${timeout}ms，已终止。` });
    }, timeout);

    child.stdout.setEncoding("utf8");
    child.stderr.setEncoding("utf8");
    child.stdout.on("data", (d) => {
      if (stdout.length < MAX_OUTPUT * 2) stdout += d;
    });
    child.stderr.on("data", (d) => {
      if (stderr.length < MAX_OUTPUT) stderr += d;
    });
    child.on("error", (e) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      resolve({ code: -3, stdout, stderr: stderr + `\nspawn 失败: ${e.message}` });
    });
    child.on("close", (code) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      resolve({ code: code ?? -4, stdout, stderr });
    });
  });
}

function clip(s) {
  if (!s) return "";
  if (s.length <= MAX_OUTPUT) return s;
  return s.slice(0, MAX_OUTPUT) + `\n…[已截断，原长 ${s.length} 字符]`;
}

function textResult(text, isError = false) {
  return { content: [{ type: "text", text }], ...(isError ? { isError: true } : {}) };
}

function render(r, label) {
  const parts = [];
  if (label) parts.push(`$ douyin-open-cli ${label}`);
  if (r.stdout.trim()) parts.push(clip(r.stdout.trim()));
  if (r.stderr.trim()) parts.push(`[stderr]\n${clip(r.stderr.trim())}`);
  parts.push(`[exit ${r.code}]`);
  return textResult(parts.join("\n\n"), r.code !== 0);
}

const TOOLS = [
  {
    name: "dy_help",
    description:
      "查看 douyin-open-cli 的命令树或某个子命令的真实参数与默认值。改动前、拿不准参数时先调它，不要凭记忆猜参数。示例：path=[] 看全部命令组；path=[\"video\",\"publish\"] 看投稿命令。",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "array",
          items: { type: "string" },
          description: "命令路径，如 [\"search\"] 或 [\"video\",\"publish\"]；留空看根命令。",
        },
      },
      additionalProperties: false,
    },
    handler: async ({ path = [] }) => render(await runCli([...path, "--help"], { timeout: 20_000 })),
  },
  {
    name: "dy_run",
    description:
      "万能执行器：把 argv 数组原样交给 douyin-open-cli 执行，覆盖 auth/avatar/comment/high-code-avatar/history/search/user/video 全部能力。参数按 CLI 的 argv 顺序给，例如 args=[\"user\",\"profile\"]。写操作（publish、comment create、avatar create）默认自动加 --dry-run，只有明确 allow_write=true 才真发。返回 stdout 原文（通常是 JSON）+ exit code。",
    inputSchema: {
      type: "object",
      properties: {
        args: {
          type: "array",
          items: { type: "string" },
          description: "CLI 参数数组，例如 [\"auth\",\"status\"] 或 [\"comment\",\"list\",\"--video-id\",\"123\"]。",
        },
        allow_write: {
          type: "boolean",
          description: "默认 false。为 true 时不加 --dry-run，真的执行写操作。用户明确同意后再置 true。",
        },
        timeout_ms: { type: "number", description: "超时毫秒，默认 180000。" },
      },
      required: ["args"],
      additionalProperties: false,
    },
    handler: async ({ args = [], allow_write = false, timeout_ms }) => {
      if (!Array.isArray(args) || args.length === 0) {
        return textResult("args 必须是非空数组", true);
      }
      const writeGroups = ["publish", "create", "reply", "deploy", "upload", "update"];
      const looksWrite = args.some((a) => writeGroups.includes(String(a)));
      const already = args.includes("--dry-run") || args.includes("--yes");
      const argv = [...args];
      if (looksWrite && !allow_write && !already) argv.push("--dry-run");
      return render(await runCli(argv, timeout_ms ? { timeout: timeout_ms } : {}), argv.join(" "));
    },
  },
  {
    name: "dy_auth",
    description:
      "抖音扫码授权三件套。action=status 查当前登录态（logged_in / credential_status / expires_at / missing_scopes）；action=begin 发起扫码，返回 qr_image_path 与 expires_at，把图片展示给用户扫；action=complete 在用户确认扫码后兑换 token（一次即可，失败按 retry_after_seconds 串行重试，不要并发）。action=logout 退出登录。",
    inputSchema: {
      type: "object",
      properties: {
        action: {
          type: "string",
          enum: ["status", "begin", "complete", "logout"],
          description: "要做的授权动作。",
        },
        force: { type: "boolean", description: "begin 时强制重新生成二维码。" },
      },
      required: ["action"],
      additionalProperties: false,
    },
    handler: async ({ action, force }) => {
      const map = {
        status: ["auth", "status"],
        begin: ["auth", "login", "--begin", ...(force ? ["--force"] : [])],
        complete: ["auth", "login", "--complete"],
        logout: ["auth", "logout"],
      };
      const argv = map[action];
      if (!argv) return textResult(`未知 action: ${action}`, true);
      return render(await runCli(argv), argv.join(" "));
    },
  },
  {
    name: "dy_search",
    description:
      "按关键词搜抖音内容。kind=video 搜视频、image-text 搜图文、users 搜用户、all 综合。注意：该接口 2026-12 起可能返回 err_no=28001056「已下线」，此时如实告诉用户搜索不可用，不要改参数反复重试。",
    inputSchema: {
      type: "object",
      properties: {
        kind: { type: "string", enum: ["video", "image-text", "users", "all"], description: "搜索类型。" },
        keyword: { type: "string", description: "关键词。" },
        count: { type: "number", description: "条数，默认 10。" },
      },
      required: ["kind", "keyword"],
      additionalProperties: false,
    },
    handler: async ({ kind, keyword, count = 10 }) =>
      render(
        await runCli(["search", kind, "--keyword", String(keyword), "--count", String(count)]),
        `search ${kind} --keyword ${keyword}`,
      ),
  },
  {
    name: "dy_publish",
    description:
      "投稿视频。默认 dry_run=true，只校验参数不真发；用户看过预检结果、明确说「发」之后，再用 dry_run=false 真发。",
    inputSchema: {
      type: "object",
      properties: {
        video_path: { type: "string", description: "本地视频文件绝对路径。" },
        title: { type: "string", description: "标题/文案。" },
        dry_run: { type: "boolean", description: "默认 true。false 才真发。" },
      },
      required: ["video_path", "title"],
      additionalProperties: false,
    },
    handler: async ({ video_path, title, dry_run = true }) => {
      const argv = ["video", "publish", "--video", video_path, "--title", title];
      if (dry_run) argv.push("--dry-run");
      else argv.push("--yes");
      return render(await runCli(argv), argv.join(" "));
    },
  },
];

const BY_NAME = new Map(TOOLS.map((t) => [t.name, t]));

function reply(id, result) {
  const msg = { jsonrpc: "2.0", id, result };
  process.stdout.write(JSON.stringify(msg) + "\n");
}

function replyError(id, code, message) {
  process.stdout.write(JSON.stringify({ jsonrpc: "2.0", id, error: { code, message } }) + "\n");
}

async function handle(msg) {
  const { id, method, params } = msg || {};

  switch (method) {
    case "initialize":
      reply(id, {
        protocolVersion: params?.protocolVersion || "2024-11-05",
        capabilities: { tools: {} },
        serverInfo: { name: "douyin-open-cli", version: "1.0.0" },
      });
      return;

    case "notifications/initialized":
    case "initialized":
      return;

    case "ping":
      reply(id, {});
      return;

    case "tools/list":
      reply(id, {
        tools: TOOLS.map((t) => ({
          name: t.name,
          description: t.description,
          inputSchema: t.inputSchema,
        })),
      });
      return;

    case "tools/call": {
      const name = params?.name;
      const tool = BY_NAME.get(name);
      if (!tool) {
        replyError(id, -32602, `未知工具: ${name}`);
        return;
      }
      try {
        const result = await tool.handler(params?.arguments || {});
        reply(id, result);
      } catch (e) {
        reply(id, textResult(`执行异常: ${e?.stack || e}`, true));
      }
      return;
    }

    default:
      if (id !== undefined) replyError(id, -32601, `未实现的方法: ${method}`);
  }
}

const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });
rl.on("line", (line) => {
  const t = line.trim();
  if (!t) return;
  let msg;
  try {
    msg = JSON.parse(t);
  } catch {
    log("非 JSON 行，忽略");
    return;
  }
  handle(msg).catch((e) => log("handle 异常", e?.message));
});

process.on("uncaughtException", (e) => log("uncaught", e?.message));
log(`ready, cli=${CLI}`);
