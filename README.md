# pstack-for-self-hosted

[pstack](https://github.com/cursor/plugins/tree/main/pstack) is Lauren Tan's set of rigorous agent
workflows — a router (`poteto-mode`) that turns a goal into a todo list from one of 22 playbooks,
24 named principles, and 35 situational skills.

It ships as a Cursor plugin and a Claude Code plugin. This repository makes it usable by **agent
runtimes that have no plugin or skill loader at all** — a self-hosted model in an IDE extension, a
CLI agent, a home-grown harness — where a file the agent is told to read is the only mechanism that
works.

It does not vendor pstack. It pulls the upstream Claude Code tree on install and drops a one-page
router next to it.

## Install

Two scripts, same options, same result — pick the one your shell has.

| Platform | Script | Needs |
| --- | --- | --- |
| Windows | `install.ps1` | Windows PowerShell 5.1 (built in) or PowerShell 7+ |
| macOS, Linux | `install.sh` | bash 3.2+ (the macOS default) |

Windows, from a project root:

```powershell
git clone https://github.com/KrisGosp/pstack-for-self-hosted.git $env:TEMP\pstack-for-self-hosted
& "$env:TEMP\pstack-for-self-hosted\install.ps1" -Target . -WithPointer
```

macOS or Linux, from a project root:

```bash
git clone https://github.com/KrisGosp/pstack-for-self-hosted.git /tmp/pstack-for-self-hosted
/tmp/pstack-for-self-hosted/install.sh --target . --with-pointer
```

PowerShell 7 runs on all three platforms, so `install.ps1` also works on macOS and Linux if you prefer
it. Neither script needs anything beyond `git` and the shell it ships with — no `rsync`, no `jq`, no
`pwsh`. Both were measured on 2026-12-10 to install the same 629 files, byte for byte.

| Option | `install.ps1` | `install.sh` | Meaning |
| --- | --- | --- | --- |
| target | `-Target DIR` | `-t, --target DIR` | project root, default `.` |
| ref | `-Ref REF` | `-r, --ref REF` | upstream branch, tag or commit, default `main` |
| cache | `-Cache DIR` | `-c, --cache DIR` | where the upstream clone lives |
| force | `-Force` | `-f, --force` | overwrite an existing `.claude/pstack` |
| pointer | `-WithPointer` | `-p, --with-pointer` | append the pointer to `.claude/CLAUDE.md` |
| dry run | `-DryRun` | `-n, --dry-run` | print the plan, write nothing |

The scripts do three things you can do by hand:

```bash
git clone --depth 1 --filter=blob:none --sparse https://github.com/cursor/plugins.git ~/.pstack-upstream
git -C ~/.pstack-upstream sparse-checkout set harness/pstack/claude-code
mkdir -p .claude && cp -r ~/.pstack-upstream/harness/pstack/claude-code .claude/pstack
cp PSTACK.md .claude/PSTACK.md
```

## What lands

| Path | What |
| --- | --- |
| `.claude/pstack/` | Upstream `harness/pstack/claude-code`, unmodified: 60 skills, 2 agents, 12 doc pages, `README.md`, `plugin.json`. 629 files, ~6 MB |
| `.claude/PSTACK.md` | The router for runtimes without a skill loader: invocation contract, 22-playbook table, 24 principles, what upstream assumes you have, project-rule precedence |

The tree layout is preserved on purpose — the skills use relative links (`../../docs/harness/claude-code.md`,
`playbooks/<name>.md`). Flattening it breaks them.

Both paths are inside `.claude/`, which most repositories already gitignore. Check before you commit.

## Using it

Say **poteto**, **poteto-mode**, `/poteto`, or "do this rigorously", and point the agent at the file
once per session:

```
read .claude/PSTACK.md in full, then work in poteto mode on <task>. <how I'll know it's done>
```

With `-WithPointer` the script appends that instruction to `.claude/CLAUDE.md`, so agents that load
that file find it without being told.

A good task sentence carries the goal and the check. That is all the routing signal the router needs:

```
poteto: the export writes duplicate rows when a retry lands mid-run. repro first, then fix and verify.
```

## Updating

Re-run the installer. It fetches upstream, re-materialises the sparse path and copies again.

```powershell
.\install.ps1 -Target . -Force
```

```bash
./install.sh --target . --force
```

Pin a version when you want reproducibility — the plugin version lives in
`.claude/pstack/plugin.json`:

```powershell
.\install.ps1 -Target . -Force -Ref 0.15.51
```

```bash
./install.sh --target . --force --ref 0.15.51
```

The installer keeps one clone and reuses it, so repeat installs are a fetch, not a clone: at
`%LOCALAPPDATA%\pstack-upstream` on Windows, `~/.cache/pstack-upstream` elsewhere (`XDG_CACHE_HOME` is
honoured; `-Cache` / `--cache` overrides both). `-DryRun` / `--dry-run` prints the plan and writes
nothing, and says so when an existing `.claude/pstack` would make a real run refuse.

## Uninstall

```powershell
Remove-Item -Recurse -Force .claude\pstack, .claude\PSTACK.md
```

```bash
rm -rf .claude/pstack .claude/PSTACK.md
```

## What it does not do

pstack assumes a runtime with subagents and per-role models. Where yours has none, the router says
so and tells the agent to do those steps inline. Concretely:

- no `poteto-agent` / `comment-sicko` spawning, so `swarm`, `arena`, `interrogate` and `autopilot-*` degrade to sequential work;
- no `~/.claude/rules/pstack-models.md`, no `opus xhigh` slugs;
- no `/plugin`, `/loop`, Cursor automations, Bugbot or cloud agents;
- `skills/poteto-mode/scripts/` needs `bun` and `gh`; it is copied but inert without them;
- upstream's `## Autonomy` lets external actions proceed without asking — the router deliberately drops that.

If you do run Claude Code, skip this repository and install the plugin:
`/plugin marketplace add cursor/plugins` then `/plugin install pstack@cursor-plugins`.

## Licence

MIT. pstack is © 2026 Lauren Tan. `PSTACK.md` and `install.ps1` are © 2026 Kris Gospodinov. See
`LICENSE`.
