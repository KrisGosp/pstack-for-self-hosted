<#
.SYNOPSIS
    Installs pstack (poteto mode) into a project so any agent can read it as files.

.DESCRIPTION
    Sparse-clones cursor/plugins into a local cache, copies the Claude Code harness tree to
    <Target>\.claude\pstack, and drops PSTACK.md next to it. Re-run to update; nothing is
    vendored into your own repository.

.PARAMETER Target
    Project root. Default: the current directory.

.PARAMETER Ref
    Upstream git ref: branch, tag or commit. Default: main.

.PARAMETER Cache
    Where the upstream clone lives. Default: %LOCALAPPDATA%\pstack-upstream

.PARAMETER Force
    Overwrite an existing .claude\pstack.

.PARAMETER WithPointer
    Append a poteto-mode pointer to <Target>\.claude\CLAUDE.md, skipped when already present.

.PARAMETER DryRun
    Print the plan and change nothing.

.EXAMPLE
    .\install.ps1 -Target . -WithPointer

.EXAMPLE
    .\install.ps1 -Target . -Ref 0.15.51 -Force
#>
# Keep this file ASCII-only with CRLF line endings. PowerShell 5.1 mis-parses a UTF-8
# no-BOM em dash, and an LF-only here-string, as an unterminated string.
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

function Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Info($m) { Write-Host "    $m" }
function Fail($m) { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }

if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Fail "git is not on PATH." }
if (-not (Get-Command robocopy -ErrorAction SilentlyContinue)) { Fail "robocopy is not available (Windows only)." }

if (-not $Cache) {
    $base = $env:LOCALAPPDATA
    if (-not $base) { $base = [System.IO.Path]::GetTempPath() }
    $Cache = Join-Path $base "pstack-upstream"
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

if ((Test-Path -LiteralPath $dest) -and -not $Force) {
    Fail "$dest already exists. Re-run with -Force to overwrite."
}

if ($DryRun) { Step "dry run: stopping before any write"; exit 0 }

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

$src = Join-Path $Cache ($SparsePath -replace "/", "\")
if (-not (Test-Path -LiteralPath (Join-Path $src "plugin.json"))) { Fail "harness tree not found at $src" }

# 3. copy the tree
Step "copying the harness tree"
if (-not (Test-Path -LiteralPath $claudeDir)) { New-Item -ItemType Directory -Path $claudeDir -Force | Out-Null }
robocopy $src $dest /E /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { Fail "robocopy failed with exit code $LASTEXITCODE." }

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
    $hasMarker = (Test-Path -LiteralPath $claudeMd) -and (Select-String -LiteralPath $claudeMd -SimpleMatch $marker -Quiet)
    if ($hasMarker) {
        Info "pointer already present in .claude\CLAUDE.md, left alone"
    }
    else {
        Add-Content -LiteralPath $claudeMd -Value $block -Encoding UTF8
        Info "pointer appended to .claude\CLAUDE.md"
    }
}

# 6. report
$ver   = (Get-Content -Raw -LiteralPath (Join-Path $dest "plugin.json") | ConvertFrom-Json).version
$files = Get-ChildItem -LiteralPath $dest -Recurse -File
$mb    = [math]::Round((($files | Measure-Object Length -Sum).Sum / 1MB), 1)

Step "done - pstack $ver"
Info "$($files.Count) files, $mb MB in $dest"
Info "router at $router"
Info "tell the agent: read .claude/PSTACK.md, then work in poteto mode on <task>"
