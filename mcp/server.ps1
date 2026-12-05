# =============================================================================
#  抖音AI工具箱 · MCP Server (stdio) —— 零依赖 PowerShell 版
#
#  为什么是 PowerShell：目标机器上只有「千问办公」，没有 node、没有 python。
#  Windows 10/11 自带 Windows PowerShell 5.1，用它实现 JSON-RPC over stdio，
#  用户就不用为跑一个 MCP 额外装运行时。
#
#  能力口径（实测 douyin-open-cli 1.0.12，不是文档里那些）：
#    有的：auth login/status/logout、video list、video text、video parse、
#          user favorites、self update、help
#    没有：comment / search / publish / avatar / history —— 二进制里不存在，
#          调了只会返回 unknown command。所以本服务器不提供这些工具。
#
#  设计取舍：不逐条包命令，只给「通用执行器 + 高频封装」。
#  安全：全程 & $exe @argv 直接传数组，不拼字符串、不过 cmd，杜绝注入。
# =============================================================================

$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------- CLI 定位
function Resolve-DouyinCli {
    if ($env:DOUYIN_CLI) { return $env:DOUYIN_CLI }
    $exe = 'douyin-open-cli.exe'
    $cands = @()
    if ($env:LOCALAPPDATA) { $cands += (Join-Path $env:LOCALAPPDATA "douyin-open-cli\bin\$exe") }
    if ($env:APPDATA)      { $cands += (Join-Path $env:APPDATA "douyin-open-cli\bin\$exe") }
    if ($env:USERPROFILE)  { $cands += (Join-Path $env:USERPROFILE ".douyin-open-cli\bin\$exe") }
    if ($PSScriptRoot)     { $cands += (Join-Path (Split-Path -Parent $PSScriptRoot) "cli\$exe") }
    foreach ($c in $cands) { if (Test-Path -LiteralPath $c) { return $c } }
    return $exe   # 交给 PATH
}

$script:CLI = Resolve-DouyinCli
$script:MaxOutput = 60000   # 截断，防止把整页 JSON 塞爆模型上下文

# ---------------------------------------------------------------- stdio 封装
$script:InStream  = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), (New-Object System.Text.UTF8Encoding($false)))
$script:OutStream = [Console]::OpenStandardOutput()

function Send-Raw([string]$json) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json + "`n")
    $script:OutStream.Write($bytes, 0, $bytes.Length)
    $script:OutStream.Flush()
}

function Send-Result($id, [string]$resultJson) {
    Send-Raw ('{"jsonrpc":"2.0","id":' + (ConvertTo-Json $id -Compress) + ',"result":' + $resultJson + '}')
}

function Send-Error($id, [int]$code, [string]$message) {
    $m = ConvertTo-Json $message -Compress
    Send-Raw ('{"jsonrpc":"2.0","id":' + (ConvertTo-Json $id -Compress) + ',"error":{"code":' + $code + ',"message":' + $m + '}}')
}

# 把一段文本包成 MCP 的 tool result
function Text-Result([string]$text, [bool]$isError = $false) {
    if ($null -eq $text) { $text = '' }
    if ($text.Length -gt $script:MaxOutput) {
        $text = $text.Substring(0, $script:MaxOutput) + "`n...[已截断，原长 " + $text.Length + " 字符]"
    }
    $t = ConvertTo-Json $text -Compress
    $err = if ($isError) { 'true' } else { 'false' }
    return '{"content":[{"type":"text","text":' + $t + '}],"isError":' + $err + '}'
}

# 文本 + 内联图片（给扫码二维码用：让宿主直接把图显示出来，用户不用去临时目录找文件）
function Image-Text-Result([string]$text, [string]$imgPath) {
    $t = ConvertTo-Json $text -Compress
    $img = ''
    try {
        if ($imgPath -and (Test-Path -LiteralPath $imgPath)) {
            $fi = Get-Item -LiteralPath $imgPath
            if ($fi.Length -gt 0 -and $fi.Length -le 4MB) {
                $b64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($imgPath))
                $img = ',{"type":"image","data":"' + $b64 + '","mimeType":"image/png"}'
            }
        }
    } catch { }
    return '{"content":[{"type":"text","text":' + $t + '}' + $img + '],"isError":false}'
}

# ---------------------------------------------------------------- 执行 CLI
function Invoke-Cli([string[]]$argv, [int]$timeoutMs = 180000) {
    if ($script:CLI -match '[\\/]') {
        if (-not (Test-Path -LiteralPath $script:CLI)) {
            return @{ code = -1; text = "找不到 douyin-open-cli：$($script:CLI)`n请重新运行「一键安装.bat」，或用环境变量 DOUYIN_CLI 指定路径。" }
        }
    }
    $prevNoColor = $env:NO_COLOR
    $prevNoUpd   = $env:DOUYIN_OPEN_CLI_NO_UPDATE_CHECK
    $env:NO_COLOR = '1'
    $env:DOUYIN_OPEN_CLI_NO_UPDATE_CHECK = '1'
    try {
        $raw = & $script:CLI @argv 2>&1 | Out-String
        $code = $LASTEXITCODE
        if ($null -eq $code) { $code = 0 }
        # PowerShell 会把 stderr 行渲染成 "程序名 : 正文"，去掉这个前缀
        $text = [regex]::Replace($raw, '(?m)^[^\r\n]*?douyin-open-cli(\.exe)?\s*:\s*', '')
        $text = $text.TrimEnd()
        return @{ code = [int]$code; text = $text }
    } catch {
        return @{ code = -3; text = "执行 CLI 失败：" + $_.Exception.Message }
    } finally {
        $env:NO_COLOR = $prevNoColor
        $env:DOUYIN_OPEN_CLI_NO_UPDATE_CHECK = $prevNoUpd
    }
}

function Render($r, [string]$label) {
    $parts = @()
    if ($label) { $parts += ('$ douyin-open-cli ' + $label) }
    if ($r.text) { $parts += $r.text }
    $parts += ('[exit ' + $r.code + ']')
    return Text-Result (($parts -join "`n`n")) ($r.code -ne 0)
}

# 从 CLI 输出里挑出最后一段 JSON（CLI 会在 JSON 前面打 ASCII 二维码之类的东西）
function Get-LastJson([string]$text) {
    if (-not $text) { return $null }
    $lines = $text -split "`r?`n"
    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
        $l = $lines[$i].Trim()
        if ($l.StartsWith('{') -and $l.EndsWith('}')) {
            try { return (ConvertFrom-Json $l) } catch { }
        }
    }
    return $null
}

# ---------------------------------------------------------------- 工具定义
$script:ToolsJson = @'
[
{
  "name": "dy_help",
  "description": "查看 douyin-open-cli 的命令树，或某个子命令的真实参数与默认值。拿不准参数时先调它，不要凭记忆猜。示例：path=[] 看全部命令组；path=[\"video\",\"list\"] 看作品列表的参数。",
  "inputSchema": {
    "type": "object",
    "properties": {
      "path": {"type":"array","items":{"type":"string"},"description":"命令路径，如 [\"video\",\"list\"]；留空看根命令。"}
    },
    "additionalProperties": false
  }
},
{
  "name": "dy_run",
  "description": "万能执行器：把 argv 数组原样交给 douyin-open-cli，覆盖 auth / video / user / self / help 全部真实命令。参数按 CLI 的 argv 顺序给，例如 args=[\"auth\",\"status\"]。注意：当前版本 CLI 是只读的，没有 comment / search / publish 这些命令，别照旧文档传它们。返回 CLI 原始输出 + exit code。",
  "inputSchema": {
    "type": "object",
    "properties": {
      "args": {"type":"array","items":{"type":"string"},"description":"CLI 参数数组，例如 [\"video\",\"list\",\"--count\",\"10\"]。"},
      "timeout_ms": {"type":"number","description":"超时毫秒，默认 180000。"}
    },
    "required": ["args"],
    "additionalProperties": false
  }
},
{
  "name": "dy_auth",
  "description": "抖音扫码授权。action=status 查登录态（logged_in / credential_status / 过期时间）；action=begin 发起扫码，直接把二维码图片返回并显示给用户，同时给 expires_at（约 15 分钟）和 retry_after_seconds；action=complete 在用户说扫好了之后兑换 token，按 retry_after_seconds 串行重试几次即可，不要并发；action=logout 退出。token 过期后 video/user 命令会报 AUTH_REQUIRED，先 status 查一次再决定要不要重新扫码。",
  "inputSchema": {
    "type": "object",
    "properties": {
      "action": {"type":"string","enum":["status","begin","complete","logout"],"description":"要做的动作。"},
      "force": {"type":"boolean","description":"action=begin 时可选：强制重新授权（用于换号或 scope 变了）。"}
    },
    "required": ["action"],
    "additionalProperties": false
  }
},
{
  "name": "dy_works",
  "description": "列出你自己抖音账号已发布的作品（标题、发布时间、点赞/评论/播放等数据、video_id），数据全部来自抖音开放接口。参数：count 1-30 默认 20；min_time/max_time 是毫秒时间戳（min 含、max 不含，max 默认现在）；type 可选媒体类型过滤。这是「复盘我最近发的作品」的入口。",
  "inputSchema": {
    "type": "object",
    "properties": {
      "count": {"type":"number","description":"返回条数 1-30，默认 20。"},
      "min_time": {"type":"number","description":"起始时间戳，毫秒，含。"},
      "max_time": {"type":"number","description":"截止时间戳，毫秒，不含，默认现在。"},
      "type": {"type":"string","description":"媒体类型过滤（不填则不过滤）。"}
    },
    "additionalProperties": false
  }
},
{
  "name": "dy_text",
  "description": "按 video_id 取一条作品的文本内容（文案/口播文本）。video_id 必须是自己账号可见的作品的纯数字 id，通常先用 dy_works 拿到。mode=text 默认；mode=parse 走同一接口的 parse 版本。",
  "inputSchema": {
    "type": "object",
    "properties": {
      "video_id": {"type":"number","description":"作品 id，纯数字。"},
      "mode": {"type":"string","enum":["text","parse"],"description":"默认 text。"}
    },
    "required": ["video_id"],
    "additionalProperties": false
  }
},
{
  "name": "dy_favorites",
  "description": "列出你自己账号里收藏的作品。参数：count 默认 20；min_time/max_time 毫秒时间戳。用于「我收藏了哪些、按收藏时间倒序看最近存了什么」。",
  "inputSchema": {
    "type": "object",
    "properties": {
      "count": {"type":"number","description":"返回条数，默认 20。"},
      "min_time": {"type":"number","description":"起始时间戳，毫秒。"},
      "max_time": {"type":"number","description":"截止时间戳，毫秒，默认现在。"}
    },
    "additionalProperties": false
  }
},
{
  "name": "dy_self",
  "description": "CLI 自身的版本信息与升级检查。action=version 看当前版本；action=check 查有没有新版（只查不装，避免在用户机器上自动拉取）。",
  "inputSchema": {
    "type": "object",
    "properties": {
      "action": {"type":"string","enum":["version","check"],"description":"默认 check。"}
    },
    "additionalProperties": false
  }
}
]
'@

# ---------------------------------------------------------------- 工具实现
function Invoke-Tool([string]$name, $a) {
    switch ($name) {
        'dy_help' {
            $path = @()
            if ($a.path) { foreach ($p in $a.path) { $path += [string]$p } }
            $argv = @('help')
            $argv += $path
            return Render (Invoke-Cli $argv 20000) (($argv) -join ' ')
        }
        'dy_run' {
            $argv = @()
            if ($a.args) { foreach ($x in $a.args) { $argv += [string]$x } }
            if ($argv.Count -eq 0) { return Text-Result 'args 必须是非空数组' $true }
            $to = 180000
            if ($a.timeout_ms) { $to = [int]$a.timeout_ms }
            return Render (Invoke-Cli $argv $to) ($argv -join ' ')
        }
        'dy_auth' {
            $act = [string]$a.action
            switch ($act) {
                'status'   {
                    return Render (Invoke-Cli @('auth','status')) 'auth status'
                }
                'logout'   {
                    return Render (Invoke-Cli @('auth','logout')) 'auth logout'
                }
                'begin'    {
                    $argv = @('auth','login','--begin')
                    if ($a.force) { $argv += '--force' }
                    $r = Invoke-Cli $argv 60000
                    $j = Get-LastJson $r.text
                    if ($j -and $j.ok -and $j.data -and $j.data.qr_image_path) {
                        $msg = @()
                        $msg += '扫码授权已发起，二维码见下图。'
                        $msg += ('status: ' + $j.data.status + '　过期时间: ' + $j.data.expires_at)
                        $msg += ('手机打不开就复制这个链接在抖音里打开：' + $j.data.verification_url)
                        $msg += '用户扫完并确认后，调 dy_auth action=complete 兑换。'
                        return Image-Text-Result ($msg -join "`n") ([string]$j.data.qr_image_path)
                    }
                    return Render $r 'auth login --begin'
                }
                'complete' {
                    # 兑换是一次性的：pending 时 CLI 返回 retry_after_seconds，串行重试即可
                    $last = $null
                    for ($i = 0; $i -lt 6; $i++) {
                        $r = Invoke-Cli @('auth','login','--complete') 60000
                        $last = $r
                        $j = Get-LastJson $r.text
                        if ($j -and $j.ok) {
                            $st = ''
                            if ($j.data -and $j.data.status) { $st = [string]$j.data.status }
                            if ($st -eq 'pending' -or $st -eq '') {
                                $wait = 2
                                if ($j.data -and $j.data.retry_after_seconds) { $wait = [int]$j.data.retry_after_seconds }
                                if ($wait -lt 1) { $wait = 1 }
                                if ($wait -gt 10) { $wait = 10 }
                                Start-Sleep -Seconds $wait
                                continue
                            }
                            return Render $r 'auth login --complete'
                        }
                        if ($j) { return Render $r 'auth login --complete' }
                        break
                    }
                    return Render $last 'auth login --complete'
                }
                default    { return Text-Result ("未知 action: " + $act) $true }
            }
        }
        'dy_works' {
            $argv = @('video','list')
            if ($a.count)    { $argv += @('--count', [string][int]$a.count) }
            if ($a.min_time) { $argv += @('--min-time', [string][long]$a.min_time) }
            if ($a.max_time) { $argv += @('--max-time', [string][long]$a.max_time) }
            if ($a.type)     { $argv += @('--type', [string]$a.type) }
            return Render (Invoke-Cli $argv) ($argv -join ' ')
        }
        'dy_text' {
            if (-not $a.video_id) { return Text-Result 'video_id 必填（纯数字）' $true }
            $mode = 'text'
            if ($a.mode) { $mode = [string]$a.mode }
            if ($mode -ne 'parse') { $mode = 'text' }
            $argv = @('video', $mode, '--video-id', [string][long]$a.video_id)
            return Render (Invoke-Cli $argv) ($argv -join ' ')
        }
        'dy_favorites' {
            $argv = @('user','favorites')
            if ($a.count)    { $argv += @('--count', [string][int]$a.count) }
            if ($a.min_time) { $argv += @('--min-time', [string][long]$a.min_time) }
            if ($a.max_time) { $argv += @('--max-time', [string][long]$a.max_time) }
            return Render (Invoke-Cli $argv) ($argv -join ' ')
        }
        'dy_self' {
            $act = 'check'
            if ($a.action) { $act = [string]$a.action }
            if ($act -eq 'version') {
                return Render (Invoke-Cli @('--version') 30000) '--version'
            }
            return Render (Invoke-Cli @('self','update','--check') 60000) 'self update --check'
        }
        default { return Text-Result ("未知工具: " + $name) $true }
    }
}

# ---------------------------------------------------------------- 主循环
while ($true) {
    $line = $null
    try { $line = $script:InStream.ReadLine() } catch { break }
    if ($null -eq $line) { break }
    $line = $line.Trim()
    if (-not $line) { continue }

    $msg = $null
    try { $msg = ConvertFrom-Json $line } catch { continue }
    if (-not $msg) { continue }

    $id = $msg.id
    $hasId = ($null -ne $id) -and ($msg.PSObject.Properties.Name -contains 'id')
    $method = [string]$msg.method

    switch ($method) {
        'initialize' {
            $pv = '2024-11-05'
            if ($msg.params -and $msg.params.protocolVersion) { $pv = [string]$msg.params.protocolVersion }
            $pvJson = ConvertTo-Json $pv -Compress
            Send-Result $id ('{"protocolVersion":' + $pvJson + ',"capabilities":{"tools":{}},"serverInfo":{"name":"douyin-ai-toolbox","version":"1.1.0"}}')
        }
        'notifications/initialized' { }
        'initialized' { }
        'ping' { if ($hasId) { Send-Result $id '{}' } }
        'tools/list' { if ($hasId) { Send-Result $id ('{"tools":' + $script:ToolsJson.Trim() + '}') } }
        'tools/call' {
            $tname = [string]$msg.params.name
            $targs = $msg.params.arguments
            if ($null -eq $targs) { $targs = [pscustomobject]@{} }
            try {
                $res = Invoke-Tool $tname $targs
                if ($hasId) { Send-Result $id $res }
            } catch {
                $et = Text-Result ('执行异常：' + $_.Exception.Message) $true
                if ($hasId) { Send-Result $id $et }
            }
        }
        default {
            if ($hasId) { Send-Error $id -32601 ('未实现的方法: ' + $method) }
        }
    }
}
