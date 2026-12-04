# douyin-workbench

> An Agent Skill that wraps the Douyin (TikTok China) open-platform CLI, `douyin-open-cli`.
> Verified on three hosts: **DS Bot**, **Qwen Office (千问办公)**, and **WorkBuddy**. One skill, three wiring styles.

Once installed, you can ask for things in plain language: search topics, review your own posts, prepare an image post, look up your own comment history.

This is not another "AI writes your copy" wrapper. What it actually governs is **where the numbers come from**: every count, like, and view figure is taken from the CLI's return value, never estimated by the model; publishing never happens until you have seen a preview and confirmed it yourself.

> 中文: [README.md](README.md)

## What it does

| Job | You say | It does |
|---|---|---|
| Find topics | "Search AI-office topics, 20 items" | Runs `search all`, reports the real count and titles first, then picks 3 worth following |
| Review your posts | "How are my recent posts doing?" | Runs `video list`; writes stats where they exist, says "not returned by the API" where they don't |
| Prepare a post | "Get this image post ready, don't publish yet" | Returns a preview only, fields verbatim, waits for your "confirm" |
| Comment history | "Who have I commented on lately?" | `history comment` for `aweme_id`, then `video get` to resolve the author |
| Auth | "Authorize Douyin" | Returns a QR link; you scan it, the token stays on your machine |

## Three hosts, one skill

Only two things differ: **which directory the skill goes in**, and **how the CLI is invoked**.

| Host | Skill directory | How it calls the CLI | Status |
|---|---|---|---|
| **DS Bot** | `<workspace>/skills/douyin-workbench/` | Local shell, runs `douyin-open-cli` directly | ✅ |
| **Qwen Office** | `%USERPROFILE%\.qwenworkcn\v2\1\identities\<identity-id>\skills\douyin-workbench\` | MCP stdio connector (server name must not contain a dot) | ✅ |
| **WorkBuddy** | `%USERPROFILE%\.codebuddy\skills\douyin-workbench\` | Its own local shell, runs the CLI directly | ✅ verified 2026-12-04 |

Two SKILL.md variants ship here:

- [`SKILL.md`](SKILL.md) at the root — the **MCP variant**, calling `dy_*` tools. For hosts that reach the CLI through a connector, such as Qwen Office.
- [`workbuddy/SKILL.md`](workbuddy/SKILL.md) — the **shell variant**, invoking the CLI on the command line. For hosts with a shell, such as WorkBuddy and DS Bot.

The logic is identical; only the "how to invoke" section differs. Picking the wrong variant produces a distinctive symptom: the MCP variant in a host without a connector keeps saying "that tool does not exist"; the shell variant in a host without a terminal tells you to "open a terminal and run it yourself".

## WorkBuddy verification (2026-12-04)

Host: WorkBuddy 5.12.3 (Electron 37.10.3 / node 22.21.1). Internally it runs `codebuddy-lite-wb.mjs`, the same engine as the global `codebuddy` v2.184.0.

With the skill in `~/.codebuddy/skills/douyin-workbench`, it was discovered automatically and ran:

```powershell
douyin-open-cli.exe search all --keyword "AI编程" --publish-time 7 --sort-type 1 --count 5
```

`ok:true`, 5 items sorted by likes descending: **1122 / 756 / 553 / 235 / 147**. The first four matched, item for item, a run of the same command done independently on the same machine; the fifth read 123 in one run and 147 in the other (live data moving, not fabrication).

**Three traps that only show up when you try:**

1. **The app may have zero windows.** All processes are alive (main, gpu, network utility, renderer, crashpad, plus a `--stdio` daemon), yet `MainWindowHandle=0` and there is no top-level window at all. The GUI is unusable at that point; the CLI is the shorter path.
2. **The app's login is not shared with its bundled CLI.** Running WorkBuddy's own `cli\bin\codebuddy` gives `Error: Cannot find module '../dist/codebuddy'`. Switching to `dist\codebuddy-lite-wb.mjs` in the same directory starts, but then reports `Authentication required. Please use /login command to sign in to your account` — and pointing `WORKBUDDY_CONFIG_DIR` / `CODEBUDDY_CONFIG_DIR` at the app's data directory does not help.
3. **The working entry point is the global `codebuddy`.** A previously logged-in global CLI works headless:

```powershell
codebuddy -p "reply with exactly: ok" --output-format text
# → ok   exit=0
```

## Relation to huashu-douyin-kit

Same CLI, different hosts. [huashu-douyin-kit](https://github.com/alchaincyf/huashu-douyin-kit) runs on Claude Code / Codex / Kimi Code with no connector in between; this repo additionally covers Qwen Office (an extra MCP connector layer plus vsock forwarding from a VM) and WorkBuddy (own shell).

Scope differs too: that one is a set of eight small utilities; this one is a workbench — search, review, prepare, comment lookup — the actions someone publishing content needs every day.

## Install in three steps

### 1. Install the CLI

`douyin-open-cli` is a ~20 MB local binary. Verify it first:

```powershell
douyin-open-cli --version    # expect 1.0.4 or newer
douyin-open-cli auth status  # expect logged_in: true
```

### 2. Wire up your host

**Hosts with a shell (DS Bot / WorkBuddy)**: nothing extra. Drop the shell variant of `SKILL.md` into the skill directory.

**Qwen Office**: add a stdio server to `%USERPROFILE%\.qwenworkcn\mcp.json` pointing at `server.mjs`:

```json
{
  "mcpServers": {
    "douyin": {
      "command": "node",
      "args": ["C:\\path\\to\\douyin-mcp\\server.mjs"]
    }
  }
}
```

Two hard constraints:

- **No dots in the server name.** Use `douyin`, not `douyin.cli` — a dot is a path separator in this product and the entry is rejected outright.
- **Config is read once, at client start.** Restart Qwen Office after editing; seeing the old state before a restart is expected.

### 3. Drop in the skill

Put the matching `SKILL.md` into the directory from the table above. Qwen Office picks it up when you refresh the skills page (installed count +1). The UI's "+ Add → Upload skill" path does the same thing.

For a polished display name and description in both Chinese and English interfaces, also place a `.skill-metadata.yaml` in the same directory — six locales (zh-CN, zh-TW, en, ja, pt, and a HK variant) of display name, description, and example prompts. Structure and generation method: [qwen/README.md](qwen/README.md).

## What it cannot do

| You might expect | Reality |
|---|---|
| View stats for your own posts | Not available. All 20 items from `video list` are filtered by `block_douyin_connector_privacy_video`, leaving `ItemIds: []` and `AwemeList: []` |
| Publish short video | Not supported. Text and image posts only (`video publish text` / `upload-image`); video must be posted from the Douyin app |
| Delete a post | Not supported; no such command exists |
| Comment interaction | Requires the matching authorization scope; without it, the skill says "re-authorization needed" rather than pretending |

## Four Qwen Office specific traps

1. **No connector in the UI does not mean misconfigured.** Config loads only at startup; there is no hot reload.
2. **No dots in the server name.** See above.
3. **The agent runs in a VM; the MCP server runs on the host.** Traffic crosses via vsock. So "correct config but no response" and "wrong config" look identical — both time out. When unsure, call the lightest tool once to probe.
4. **There is no terminal in that environment.** Never tell the user to "run `douyin-open-cli search xxx`" — they have no shell inside the client. Either call a tool yourself, or tell them to open PowerShell on the host.

## Three hard rules

1. **Numbers only from tool return values.** What was not returned is written as "not available" — never inferred, never "approximately".
2. **Publishing is irreversible.** Always preview first. If the user says "just publish it, don't ask" — that means don't ask twice, not don't show them.
3. **Search results are a sample.** Any count must carry its basis: "this search returned N items; that is a search-result sample, not the whole platform".

## Layout

```
SKILL.md                    # MCP variant (hosts that reach the CLI through a connector)
workbuddy/SKILL.md          # shell variant (hosts with a local shell)
qwen/README.md              # Qwen Office six-locale display config (optional)
references/install.md       # full three-step install + troubleshooting order
LICENSE                     # MIT
```

## License

MIT. Use it, modify it, sell it, redistribute it.
