#!/usr/bin/env bash
# Installs pstack (poteto mode) into a project so any agent can read it as files.
#
# Sparse-clones cursor/plugins into a local cache, copies the Claude Code harness tree to
# <target>/.claude/pstack, and drops PSTACK.md next to it. Re-run to update; nothing is
# vendored into your own repository.
#
# The Windows equivalent is install.ps1, with the same options. Keep this file LF-only:
# .gitattributes pins *.sh to eol=lf, because a CRLF shebang fails with "bad interpreter".
#
# Written for bash 3.2 (the macOS default), so no arrays-of-arrays, no ${x,,}, no mapfile.

set -eu

UPSTREAM="https://github.com/cursor/plugins.git"
SPARSE_PATH="harness/pstack/claude-code"

TARGET="."
REF="main"
CACHE=""
FORCE=0
WITH_POINTER=0
DRY_RUN=0

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

  -t, --target DIR    Project root. Default: the current directory.
  -r, --ref REF       Upstream git ref: branch, tag or commit. Default: main.
  -c, --cache DIR     Where the upstream clone lives.
                      Default: $XDG_CACHE_HOME/pstack-upstream, else ~/.cache/pstack-upstream
  -f, --force         Overwrite an existing .claude/pstack.
  -p, --with-pointer  Append a poteto-mode pointer to <target>/.claude/CLAUDE.md,
                      skipped when already present.
  -n, --dry-run       Print the plan and change nothing.
  -h, --help          This text.

Re-run to update. Pin a version with --ref 0.15.51.
EOF
}

step() { printf '==> %s\n' "$1"; }
info() { printf '    %s\n' "$1"; }
die()  { printf 'ERROR: %s\n' "$1" >&2; exit 1; }

need_value() {
    [ "$2" -ge 2 ] || die "$1 needs a value"
}

while [ $# -gt 0 ]; do
    case "$1" in
        -t|--target)        need_value "$1" $#; TARGET=$2; shift 2 ;;
        -r|--ref)           need_value "$1" $#; REF=$2; shift 2 ;;
        -c|--cache)         need_value "$1" $#; CACHE=$2; shift 2 ;;
        -f|--force)         FORCE=1; shift ;;
        -p|--with-pointer)  WITH_POINTER=1; shift ;;
        -n|--dry-run)       DRY_RUN=1; shift ;;
        -h|--help)          usage; exit 0 ;;
        *)                  usage >&2; die "unknown argument: $1" ;;
    esac
done

command -v git >/dev/null 2>&1 || die "git is not on PATH."

if [ -z "$CACHE" ]; then
    CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/pstack-upstream"
fi

[ -d "$TARGET" ] || die "Target is not a directory: $TARGET"
root=$(CDPATH= cd -- "$TARGET" && pwd)

claude_dir="$root/.claude"
dest="$claude_dir/pstack"
router="$claude_dir/PSTACK.md"
router_src="$script_dir/PSTACK.md"

info "target   $root"
info "upstream $UPSTREAM @ $REF"
info "cache    $CACHE"
info "dest     $dest"

if [ "$DRY_RUN" -eq 1 ]; then
    if [ -e "$dest" ] && [ "$FORCE" -eq 0 ]; then
        info "dry run: $dest exists and --force is not set, so a real run would refuse"
    fi
    step "dry run: stopping before any write"
    exit 0
fi

if [ -e "$dest" ] && [ "$FORCE" -eq 0 ]; then
    die "$dest already exists. Re-run with --force to overwrite."
fi

# 1. cache clone or update
if [ ! -d "$CACHE/.git" ]; then
    step "cloning upstream into the cache"
    mkdir -p "$(dirname -- "$CACHE")"
    git clone --depth 1 --filter=blob:none --sparse "$UPSTREAM" "$CACHE"
else
    step "updating the cache"
    git -C "$CACHE" fetch --depth 1 origin "$REF" || die "git fetch failed for ref '$REF'."
    git -C "$CACHE" -c advice.detachedHead=false checkout --force FETCH_HEAD || die "git checkout failed."
fi

# 2. materialise only the harness tree
step "checking out $SPARSE_PATH"
git -C "$CACHE" sparse-checkout set "$SPARSE_PATH" || die "git sparse-checkout failed."

src="$CACHE/$SPARSE_PATH"
[ -f "$src/plugin.json" ] || die "harness tree not found at $src"

# 3. copy the tree. cp -R "$src/." keeps hidden entries (.claude-plugin) and needs no rsync.
step "copying the harness tree"
mkdir -p "$claude_dir" "$dest"
cp -R "$src/." "$dest/"

# 4. the router
step "writing the router"
[ -f "$router_src" ] || die "PSTACK.md is missing next to this script."
cp "$router_src" "$router"

# 5. optional pointer in CLAUDE.md
if [ "$WITH_POINTER" -eq 1 ]; then
    claude_md="$claude_dir/CLAUDE.md"
    if [ -f "$claude_md" ] && grep -q "PSTACK.md" "$claude_md"; then
        info "pointer already present in .claude/CLAUDE.md, left alone"
    else
        cat >> "$claude_md" <<'EOF'

## Poteto mode

When I say poteto, poteto-mode or /poteto, or ask for rigorous agent-led work, read `.claude/PSTACK.md`
in full first and follow it. The playbooks and principles it routes to live in `.claude/pstack/`.
EOF
        info "pointer appended to .claude/CLAUDE.md"
    fi
fi

# 6. report
ver=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$dest/plugin.json" | head -n 1)
count=$(find "$dest" -type f | wc -l | tr -d ' ')
# Sum of file lengths, not disk usage, so this matches install.ps1's number exactly.
bytes=$(find "$dest" -type f -print0 | xargs -0 -n 1 wc -c 2>/dev/null | awk '{s+=$1} END{print s+0}')
mb=$(awk -v b="$bytes" 'BEGIN { printf "%.1f MB", b / 1048576 }')

step "done - pstack ${ver:-unknown}"
info "$count files, $mb in $dest"
info "router at $router"
info "tell the agent: read .claude/PSTACK.md, then work in poteto mode on <task>"
