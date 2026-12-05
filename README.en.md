# douyin-workbench · Douyin AI Toolbox

> An Agent Skill that wraps the Douyin (TikTok China) open-platform CLI, `douyin-open-cli`.
> Tested on three hosts: **DS Bot**, **Qwen Work (千问办公)**, and **WorkBuddy**. One skill, three ways to wire it up.

Once installed you can ask in plain language what you published, what you saved, and what the caption of a given video is.

This is not another "AI writes your captions" shell. It owns **where the numbers come from**: every count and title is read out of the CLI's return value, never estimated by the model. If the API does not return it, the answer says so.

> 中文版：[README.md](README.md)

## Windows one-click installer (for machines without Node or Python)

**No Node, no Python, no command-line experience needed.** The zip carries its own CLI and MCP server; one double-click does the install.

| Step | What to do |
|---|---|
| 1 | Download [抖音AI工具箱-安装包.zip](https://github.com/1396748809/douyin-workbench/raw/main/%E6%8A%96%E9%9F%B3AI%E5%B7%A5%E5%85%B7%E7%AE%B1-%E5%AE%89%E8%A3%85%E5%8C%85.zip) (~10 MB) and unzip it anywhere |
| 2 | Double-click `一键安装.bat` and wait a dozen seconds for "装完了" |
| 3 | Fully quit Qwen Work (from the tray) and reopen it |
| 4 | Say "请调用 dy_auth，action 填 begin" and scan the QR code it returns |

It installs to `%LOCALAPPDATA%\douyin-ai-toolbox` (program) and `%LOCALAPPDATA%\douyin-open-cli` (CLI). Delete those two folders to uninstall.

Inside the zip: `install.ps1` (installer — merges `mcp.json`, backs up a broken config, self-checks afterwards), `一键安装.bat` (the double-click entry), `cli\douyin-open-cli.exe`, `mcp\server.ps1` (the MCP server, written in PowerShell, 7 tools), and `使用说明.txt`.

## Three ways to get it

① the **one-click zip** in this repo (above, for Windows beginners);
② search GitHub for `抖音AI工具箱` or `douyin-workbench` — the repo is <https://github.com/1396748809/douyin-workbench>;
③ the same package on Quark Drive: <https://pan.quark.cn/s/77e135376cf2> (inside the "千问办公资料包" folder).

All three are the same package. If `douyin-open-cli` is missing, it asks once whether to install it instead of failing outright.

## What it can do (per the real CLI 1.0.12 command tree)

The CLI has exactly four command groups: `auth`, `video`, `user`, `self`. Stick to this table:

| Task | Works? | Command |
|---|---|---|
| List **your own** published videos | ✅ | `video list --count 20` |
| List **your own** saved/favourited videos | ✅ | `user favorites --count 20` |
| Get the caption of **your own** video by id | ✅ | `video text --video-id <id>` |
| QR login / check login state / log out | ✅ | `auth login` / `auth status` / `auth logout` |
| Check version / check for update | ✅ | `--version` / `self update --check` |
| Read comments on any video | ❌ | this version has **no `comment` command** |
| Search videos / accounts / topics | ❌ | this version has **no `search` command** |
| Publish a post or video | ❌ | this version has **no `publish` command**, and this skill never posts |
| Profile stats / AI persona / watch history | ❌ | no such commands |
| Download the original video | ❌ | metadata and captions only, no media stream |
| Delete a video | ❌ | no |

Earlier versions of this README advertised "read comments on any video", "search topics" and "publish posts". Those were assumed to exist and turned out not to. All of it was removed in 2.0.0. Use the `douyin-download` skill if you want to save a video.

One more thing people always ask: **stats on your own videos are usually unavailable** — `video list` returns `ItemIds: []`, `AwemeList: []` with `FilterReason: block_douyin_connector_privacy_video` on many accounts. That is server-side privacy filtering; a new token or a fresh QR scan does not change it. The favourites list usually returns real data.

## Three hosts, one skill

The only differences are **which directory the skill goes in** and **how the CLI is invoked**.

| Host | Skill directory | How it calls the CLI | Verified |
|---|---|---|---|
| **DS Bot** | `<workspace>/skills/douyin-workbench/` | local shell runs `douyin-open-cli` directly | ✅ |
| **Qwen Work (千问办公)** | `%USERPROFILE%\.qwenworkcn\v2\1\identities\<identity-id>\skills\douyin-workbench\` | MCP stdio connector (server name must not contain a dot) | ✅ installer writes the config |
| **WorkBuddy** | `%USERPROFILE%\.codebuddy\skills\douyin-workbench\` | ships its own shell, runs the CLI directly | ✅ tested 2026-12-04 |

Two SKILL.md files:

- [`SKILL.md`](SKILL.md) — **MCP version**, uses the 7 `dy_*` tools, for hosts that connect through a connector (Qwen Work and friends).
- [`workbuddy/SKILL.md`](workbuddy/SKILL.md) — **shell version**, calls the CLI on the command line, for hosts with their own terminal/shell.

The failure modes are distinctive. Put the MCP version on a host with no connector and it will keep saying "that tool does not exist". Put the shell version on a host with no terminal and it will ask you to "run this in a terminal yourself".

## The 7 MCP tools

Connector name `douyin`; `mcp/server.ps1` exposes 7 tools (PowerShell 5.1, shipped with Win10/11, no Node needed):

| Tool | What it does | Backing command |
|---|---|---|
| `dy_help` | show the command tree, or the real parameters of one subcommand | `help ...` |
| `dy_run` | escape hatch — argv is passed to the CLI verbatim | anything |
| `dy_auth` | `status` / `begin` / `complete` / `logout` | `auth ...` |
| `dy_works` | list your own published videos | `video list` |
| `dy_text` | get the caption of one video by video_id | `video text` / `video parse` |
| `dy_favorites` | list your own saved videos | `user favorites` |
| `dy_self` | current version / is there a newer one (check only, never installs) | `--version` / `self update --check` |

`mcp/server.mjs` is the old Node version (5 tools, including two that were assumed to exist: `dy_search` and `dy_publish`). **It is deprecated** and kept only for old configs; every new install uses `server.ps1`.

## The moment the QR scan succeeds: six options

Once authorised it does not just ask "what next" — it offers a menu:

| | Option | Tools behind it |
|---|---|---|
| **A** | Your recent videos | `dy_works` |
| **B** | What you saved | `dy_favorites` |
| **C** | The caption of one video | `dy_text` |
| **D** | A recent report | `dy_works` + `dy_favorites`, 6 layouts to pick from |
| **E** | Version / is there a newer one | `dy_self` |
| **F** | Log out or switch account | `dy_auth logout` |

Shown once; you pick one and it does that one. Pick C without an id and it replies "send me the video_id (digits only — pick A first if you need the list)".

For D it fetches the real numbers first, then pours the same numbers into 6 layouts (big-type poster / three-column cards / dark data wall / timeline / minimal white / anime). **The Chinese text and numbers are written into HTML by the program and then rasterised, never handed to a text-to-image model** — image models misspell Chinese and invent numbers. Hosts with a local shell (DS Bot / WorkBuddy) get 6 PNGs; Qwen Work has no terminal, so it gets 6 HTML files.

## Four traps specific to Qwen Work

1. **No connector in the UI ≠ wrong config.** The config is read once at client start, with no hot reload. Restart after editing.
2. **The server name must not contain a dot.** Use `douyin`, never `douyin.cli` — a dot is treated as a path separator and rejected outright.
3. **The agent runs in a VM, MCP runs on the host.** They talk over a vsock relay, so "config is right but calls fail" and "config is wrong" look identical: both time out.
4. **There is no terminal in that environment.** Never tell the user to "just run `douyin-open-cli ...`" — there is no shell inside the client. Either call the tool yourself or ask them to open PowerShell on the host.

## Three hard rules

1. **Numbers come only from tool return values.** If it was not returned, say "not retrieved" — no inference, no "about".
2. **Empty is empty.** Empty lists, filtered results, missing fields are reported as they are; no "probably" or "should be" padding.
3. **Never promise capabilities that do not exist.** Search, comments, publishing, downloads, profile stats — say no, and say why (this CLI version has no such command).

## WorkBuddy field notes (2026-12-04)

Host: WorkBuddy 5.12.3 (Electron 37.10.3 / node 22.21.1). Internally it runs `codebuddy-lite-wb.mjs`, the same engine as the global `codebuddy` v2.184.0.

After dropping the skill into `~/.codebuddy/skills/douyin-workbench` it was discovered automatically. Command and return:

```powershell
douyin-open-cli.exe user favorites --count 5
```

Real favourite data came back (`ItemIds` populated, with titles and authors). In the same session `video list --count 5` returned `ItemIds: []`, `FilterReason: block_douyin_connector_privacy_video` — same machine, same token, one endpoint works and one is filtered. That is per-account/per-endpoint filtering on the server, not a configuration problem.

**Three traps, learned the hard way:**

1. **The app can have zero windows.** All processes are running (main + gpu + network + renderer + crashpad + a `--stdio` daemon) but `MainWindowHandle=0` — no top-level window at all. The GUI is unusable then; go through the CLI.
2. **The app's login state is not shared with its bundled CLI.** Running its own `cli\bin\codebuddy` fails with `Error: Cannot find module '../dist/codebuddy'`; the sibling `dist\codebuddy-lite-wb.mjs` starts but reports `Authentication required`, and setting `WORKBUDDY_CONFIG_DIR` / `CODEBUDDY_CONFIG_DIR` does not help.
3. **The right entry point is the global `codebuddy`.** An already-authenticated global CLI works headless:

```powershell
codebuddy -p "只回四个字：通道正常" --output-format text
# → 通道正常   exit=0
```

## Relationship to [huashu-douyin-kit](https://github.com/alchaincyf/huashu-douyin-kit)

Same CLI, different host environments. That one runs in Claude Code / Codex / Kimi Code with no connector in between; this one additionally verifies Qwen Work (an extra MCP connector plus a VM vsock relay) and WorkBuddy (its own shell).

Coverage differs too: that kit is eight small plays (mirror-check, today's Douyin, etc.); this one is "your own account data plus a channel a beginner can install by double-clicking" — with the emphasis on **machines that have no Node or Python**.

## Install in three steps

### 1. Install the CLI

- **Windows beginner**: use the one-click zip above and double-click it.
- **Already have a command line**: put `cli/douyin-open-cli.exe` into `%LOCALAPPDATA%\douyin-open-cli\bin\` and add that directory to PATH.

Then verify:

```powershell
douyin-open-cli --version    # expect 1.0.12 or newer
douyin-open-cli auth status  # expect logged_in: true
```

### 2. Wire it to your host

**Hosts with their own shell (DS Bot / WorkBuddy)**: nothing extra to configure — drop the shell `SKILL.md` into the skill directory.

**Qwen Work**: the installer writes `%USERPROFILE%\.qwenworkcn\mcp.json` for you. By hand it looks like this (note `server.ps1`, not `server.mjs`):

```json
{
  "mcpServers": {
    "douyin": {
      "command": "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
      "args": ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
               "-File", "C:\\Users\\<you>\\AppData\\Local\\douyin-ai-toolbox\\mcp\\server.ps1"]
    }
  }
}
```

Two hard constraints:

- **The server name must not contain a dot** — use `douyin`, not `douyin.cli`.
- **The config is read once at client start** — restart Qwen Work after editing.

### 3. Drop the skill in

Put the matching `SKILL.md` into the directory from the table above. Refreshing the skill page in Qwen Work picks it up (installed count +1). The "+ 添加 → 上传技能" route in the UI works too.

For a nicer card in every language, also drop a `.skill-metadata.yaml` next to it — display names, descriptions and example prompts in six languages (zh / en / zh-TW / zh-HK / ja / pt-BR). Structure and generation are documented in [qwen/README.md](qwen/README.md).

## Layout

```
SKILL.md                    # MCP version (hosts that go through a connector, e.g. Qwen Work)
workbuddy/SKILL.md          # shell version (DS Bot / WorkBuddy, hosts with their own shell)
mcp/server.ps1              # PowerShell MCP server (7 tools, current)
mcp/server.mjs              # Node MCP server (5 tools, deprecated, old configs only)
mcp/README.md               # how to mount the server and self-test it
qwen/README.md              # Qwen Work six-language display config (optional)
references/install.md       # full three-step install + troubleshooting order
抖音AI工具箱-安装包.zip       # Windows one-click installer (CLI + server.ps1 + installer)
LICENSE                     # MIT
```

## License

MIT. Fork it, sell it, redistribute it.
