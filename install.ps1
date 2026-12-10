<#
.SYNOPSIS
    Installs pstack (poteto mode) into a project so any agent can read it as files.

.DESCRIPTION
    Sparse-clones cursor/plugins into a local cache, copies the Claude Code harness tree to
    <Target>/.claude/pstack, and drops PSTACK.md next to it. Re-run to update; nothing is
    vendored into your own repository.

    Runs on Windows PowerShell 5.1 and on PowerShell 7+ (Windows, macOS, Linux). On macOS and
    Linux the companion install.sh does exactly the same thing with no PowerShell at all.

.PARAMETER Target
    Project root. Default: the current directory.

.PARAMETER Ref
    Upstream git ref: branch, tag or commit. Default: main.

.PARAMETER Cache
    Where the upstream clone lives. Default: %LOCALAPPDATA%\pstack-upstream on Windows,
    ~/.cache/pstack-upstream elsewhere (XDG_CACHE_HOME is not consulted; pass -Cache).

.PARAMETER Force
    Overwrite an existing .claude/pstack.

.PARAMETER WithPointer
    Append a poteto-mode pointer to <Target>/.claude/CLAUDE.md, skipped when already present.

.PARAMETER DryRun
    Print the plan and change nothing.

.EXAMPLE
    .\install.ps1 -Target . -WithPointer

.EXAMPLE
    .\install.ps1 -Target . -Ref 0.15.51 -Force
#>
# Keep this file ASCII-only with CRLF line endings. Windows PowerShell 5.1 mis-parses a UTF-8
# no-BOM em dash, and an LF-only here-string, as an unterminated string. .gitattributes pins
# *.ps1 to eol=crlf so a clone on any platform checks this out with CRLF.
[CmdletBinding()]
param(
    [string]$Target = ".",
    [string]$Ref = "main",
    [string]$Cache,
    [switch]$Force,
    [switch]$WithPointer,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

$Upstream   = "https://github.com/cursor/plugins.git"
$SparsePath = "harness/pstack/claude-code"
$OnWindows  = ($env:OS -eq "Windows_NT")

function Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Info($m) { Write-Host "    $m" }
function Fail($m) { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }

if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Fail "git is not on PATH." }

if (-not $Cache) {
    if ($OnWindows -and $env:LOCALAPPDATA) {
        $Cache = Join-Path $env:LOCALAPPDATA "pstack-upstream"
    }
    else {
        $Cache = Join-Path $HOME ".cache/pstack-upstream"
    }
}

if (-not (Test-Path -LiteralPath $Target -PathType Container)) { Fail "Target is not a directory: $Target" }
$root = (Resolve-Path -LiteralPath $Target).Path

$claudeDir = Join-Path $root ".claude"
$dest      = Join-Path $claudeDir "pstack"
$router    = Join-Path $claudeDir "PSTACK.md"
$routerSrc = Join-Path $PSScriptRoot "PSTACK.md"

Info "target   $root"
Info "upstream $Upstream @ $Ref"
Info "cache    $Cache"
Info "dest     $dest"

$exists = Test-Path -LiteralPath $dest
if ($DryRun) {
    if ($exists -and -not $Force) { Info "dry run: $dest exists and -Force is not set, so a real run would refuse" }
    Step "dry run: stopping before any write"
    exit 0
}

if ($exists -and -not $Force) {
    Fail "$dest already exists. Re-run with -Force to overwrite."
}

# 1. cache clone or update
if (-not (Test-Path -LiteralPath (Join-Path $Cache ".git"))) {
    Step "cloning upstream into the cache"
    $parent = Split-Path -Parent $Cache
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    git clone --depth 1 --filter=blob:none --sparse $Upstream $Cache
    if ($LASTEXITCODE -ne 0) { Fail "git clone failed." }
}
else {
    Step "updating the cache"
    git -C $Cache fetch --depth 1 origin $Ref
    if ($LASTEXITCODE -ne 0) { Fail "git fetch failed for ref '$Ref'." }
    git -C $Cache -c advice.detachedHead=false checkout --force FETCH_HEAD
    if ($LASTEXITCODE -ne 0) { Fail "git checkout failed." }
}

# 2. materialise only the harness tree
Step "checking out $SparsePath"
git -C $Cache sparse-checkout set $SparsePath
if ($LASTEXITCODE -ne 0) { Fail "git sparse-checkout failed." }

$src = $Cache
foreach ($part in ($SparsePath -split "/")) { $src = Join-Path $src $part }
if (-not (Test-Path -LiteralPath (Join-Path $src "plugin.json"))) { Fail "harness tree not found at $src" }

# 3. copy the tree. Get-ChildItem -Force is required: the tree contains .claude-plugin, and a
#    "*" wildcard would silently skip it.
Step "copying the harness tree"
if (-not (Test-Path -LiteralPath $claudeDir)) { New-Item -ItemType Directory -Path $claudeDir -Force | Out-Null }
if (-not (Test-Path -LiteralPath $dest)) { New-Item -ItemType Directory -Path $dest -Force | Out-Null }
Get-ChildItem -LiteralPath $src -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $dest -Recurse -Force
}

# 4. the router
Step "writing the router"
if (-not (Test-Path -LiteralPath $routerSrc)) { Fail "PSTACK.md is missing next to this script." }
Copy-Item -LiteralPath $routerSrc -Destination $router -Force

# 5. optional pointer in CLAUDE.md
if ($WithPointer) {
    $claudeMd = Join-Path $claudeDir "CLAUDE.md"
    $marker   = "PSTACK.md"
    $block = @'

## Poteto mode

When I say poteto, poteto-mode or /poteto, or ask for rigorous agent-led work, read `.claude/PSTACK.md`
in full first and follow it. The playbooks and principles it routes to live in `.claude/pstack/`.
'@
    # End on a newline, matching install.sh: a file that does not is a POSIX wart.
    $block = $block + [Environment]::NewLine
    $hasMarker = (Test-Path -LiteralPath $claudeMd) -and (Select-String -LiteralPath $claudeMd -SimpleMatch $marker -Quiet)
    if ($hasMarker) {
        Info "pointer already present in .claude/CLAUDE.md, left alone"
    }
    else {
        # AppendAllText with UTF8Encoding($false), not Add-Content -Encoding UTF8: PowerShell 5.1
        # writes a BOM with that switch, which install.sh never does and some tools choke on.
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::AppendAllText($claudeMd, $block, $utf8NoBom)
        Info "pointer appended to .claude/CLAUDE.md"
    }
}

# 6. report
$ver   = (Get-Content -Raw -LiteralPath (Join-Path $dest "plugin.json") | ConvertFrom-Json).version
$files = Get-ChildItem -LiteralPath $dest -Recurse -File -Force
$mb    = [math]::Round((($files | Measure-Object Length -Sum).Sum / 1MB), 1)

Step "done - pstack $ver"
Info "$($files.Count) files, $mb MB in $dest"
Info "router at $router"
Info "tell the agent: read .claude/PSTACK.md, then work in poteto mode on <task>"
