# douyin-workbench · Douyin AI Toolbox

An Agent Skill for the Douyin open-platform CLI: check authorization, scan a login QR code, query your own published videos or favourites, and request video text. Report only the fields actually returned.

> 中文版：[README.md](README.md)

## Windows beginners: download, install, authorize

Get the package from ① the `抖音AI工具箱-安装包.zip` you received, ② [this GitHub repository](https://github.com/1396748809/douyin-workbench), or ③ [Quark Drive](https://pan.quark.cn/s/77e135376cf2). Drive copies may lag; check the enclosed instructions, currently version 2.1.1. The older `抖音AI工具箱-skill.zip` is a different skill archive, not this installer.

1. [Download the Windows installer zip](https://raw.githubusercontent.com/1396748809/douyin-workbench/main/%E6%8A%96%E9%9F%B3AI%E5%B7%A5%E5%85%B7%E7%AE%B1-%E5%AE%89%E8%A3%85%E5%8C%85.zip) and extract the whole archive.
2. Double-click `一键安装.bat`. Windows 10/11 includes the PowerShell needed by the installer. No administrator account, Node or Python is required.
3. Fully quit Qwen Work from the tray, reopen it and create a new task. Check that `douyin-ai-toolbox` is enabled under expert suites.
4. Paste this complete request into Qwen Work. Approve its operation prompts; scan with the Douyin phone app when needed.

```text
Use douyin-ai-toolbox to check my Douyin authorization and query my latest five videos.
In the built-in Bash tool for this computer, first run this exact full path:
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" auth status --output json
If logged in, query directly. Otherwise run auth login --begin --output json using
that same executable, open the returned qr_image_path PNG for me to scan, wait for
my confirmation, then run auth login --complete --output json and recheck status.
Query with:
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" video list --count 5 --output json
Keep the quotes and $LOCALAPPDATA. Return the exit code and raw output verbatim.
Do not infer that the CLI is uninstalled from command-not-found, which or npm.
If sandbox access is denied, use the host execution confirmation provided by Qwen.
Only request reinstallation after checking that the full-path file is actually missing.
```

An existing valid login needs no new scan. Old tasks may retain an old skill snapshot, so start a new task after an update.

## Fix in 2.1.1: full paths, not PATH assumptions

The installer puts the standalone exe at `%LOCALAPPDATA%\douyin-open-cli\bin\douyin-open-cli.exe`. It does not add it to PATH. A bare `douyin-open-cli` command can therefore exit 127 even when the binary is installed and working. npm is unrelated.

Real Qwen tool records from 2026-12-05 show a bare authorization query failing, then succeeding after Qwen retried the full path. A later bare video query failed again. Invoking the same bundled Bash directly confirmed that full-path version, authorization and video queries exit 0. A subsequent real Qwen task executed the full-path video query in 28 seconds, exited 0 and returned the original JSON. This verifies the Qwen-to-local-CLI-to-Douyin execution route; actual video data retrieval remains a separate check below.

Bash, including Qwen's built-in tool:

```bash
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" -v
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" video list --count 5 --output json
```

Windows PowerShell:

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'CLI_FILE_NOT_FOUND' }
& $exe -v
& $exe auth status --output json
& $exe video list --count 5 --output json
```

`$LOCALAPPDATA` is Bash syntax; `$env:LOCALAPPDATA` is PowerShell syntax; `%LOCALAPPDATA%` is cmd syntax. A new tool call may start a new process, so do not assume a previous call's variables survive. No system PATH change is needed.

## Two separate acceptance checks

**Execution succeeded:** the real executable ran and returned JSON plus an exit code.

**Video data was retrieved:** inspect the actual video list, sometimes nested at `data.data`. Neither exit 0, `ok:true`, nor `err_no:0` proves that a video was returned. `--count 5` is a request limit.

The regression query requested five videos and returned `AwemeList:[]`, `ItemIds:[]`, plus five entries in `FilterReason`, all `block_douyin_connector_privacy_video`. This means five filtering records and zero usable videos, not five video details. Report "not retrieved"; do not invent titles or stats or recommend reinstalling to fix server-side filtering. Preserve an explicitly returned, unfiltered numeric zero as zero.

## Actual command tree (CLI 1.0.12)

Four command groups: `auth`, `user`, `video`, `self`. The following are arguments to the full-path executable above.

| Task | Arguments | Limits |
|---|---|---|
| Authorization status | `auth status --output json` | status does not guarantee business data access |
| QR authorization | `auth login --begin --output json`, then `auth login --complete --output json` | no logout or force unless explicitly requested |
| Your published videos | `video list --count 5 --output json` | count 1–30; privacy filtering may return empty |
| Your favourites | `user favorites --count 5 --output json` | report only actual returned entries |
| Video text | `video text --video-id <id> --output json` | passing an id does not guarantee access |
| Parse video text | `video parse --video-id <id> --output json` | inspect the actual API response |
| Version / update check | `-v` / `self update --check` | the update check rejects `--output` |

There are no commands for search, comments, publishing, profile stats, watch history or original-media downloads in this version. Historical names in other skills or the deprecated Node server are not evidence of a working capability.

## Host installation locations

| Host | Skill location | Execution |
|---|---|---|
| Qwen Work | `%USERPROFILE%\.qwenworkcn\plugins-custom\douyin-ai-toolbox\skills\douyin-ai-toolbox\SKILL.md` | installed as an expert suite; built-in Bash uses the full path |
| DS Bot | the configured Agent skill directory, e.g. `%USERPROFILE%\.agents\skills\douyin-workbench\` | local command tools, with the appropriate Shell syntax |
| WorkBuddy | `%USERPROFILE%\.codebuddy\skills\douyin-workbench\` | local Shell, full-path executable |

[SKILL.md](SKILL.md) contains the route; [qwen/SKILL.md](qwen/SKILL.md) is the installer version; [workbuddy/SKILL.md](workbuddy/SKILL.md) is the Shell version. Repository skills retain bilingual metadata; the Qwen distribution uses only name and description in frontmatter.

## Optional connector

The direct command route needs no connector. For existing installations the installer still merges the `douyin` entry and ships `mcp/server.ps1`. By default it edits only Qwen Work's connector config, not other products.

The PowerShell server implements seven tools: `dy_help`, `dy_run`, `dy_auth`, `dy_works`, `dy_text`, `dy_favorites`, `dy_self`. Call them only if the current session actually exposes them. A successful installer self-check does not prove that Qwen loaded the tools. Use the full-path command route when they are absent.

`mcp/server.mjs` is deprecated and kept for legacy configurations. It contains assumed `dy_search` / `dy_publish` tools; do not use those as feature promises. See [installation and troubleshooting](references/install.md).

## Reports and other skills

After authorization, offer recent videos, a video's text, favourites, authorization status or a report, and wait for a choice. Reports use returned data only; a filtered list cannot produce a report with invented numbers. With usable data, the same figures can be shown in six layouts: big type, three-column cards, dark data wall, timeline, minimal white or anime.

Programs render Chinese text and numbers into HTML or images; text-to-image models must not supply the figures. Video downloads and speech transcription belong to separate skills and their dependencies are not included in this installer.

WorkBuddy's App and bundled CLI do not necessarily share login state. Earlier local verification used an already-authenticated global `codebuddy` v2.184.0. A running process alone does not prove it has a usable GUI window.

## Relation to huashu-douyin-kit

[huashu-douyin-kit](https://github.com/alchaincyf/huashu-douyin-kit) uses the same CLI. This repository focuses on Windows beginner installation, Qwen's command channel, and checking actual returned data. Another repository's command examples do not replace the installed binary's version and help output.

## Privacy and licensing

The CLI communicates with Douyin's official service and manages credentials locally. The installer includes no personal login state. Query output sent through an AI host enters that AI conversation; never read or display credential files, tokens or cookies.

The skills and scripts authored here use the [MIT license](LICENSE). The bundled official Douyin CLI is a third-party binary subject to its own upstream terms; this repository's MIT license does not replace those terms.
