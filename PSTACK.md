# PSTACK — poteto mode for agents without a skill loader

Read this file in full when the user says **poteto**, **poteto-mode**, `/poteto`, or asks for
rigorous agent-led work on a feature, bug, refactor, investigation, prototype or plan.

This file is the router. The library is next to it in `.claude/pstack/` — the upstream pstack
Claude Code tree, unmodified. This file exists because some agent runtimes have no local skill
loader; the library exists so nothing here has to be paraphrased from memory.

Derived from [pstack](https://github.com/cursor/plugins/tree/main/pstack) 0.15.51 by Lauren Tan, MIT.
This wrapper is MIT too. See `LICENSE`.

## Why a file and not a skill

Claude Code's own pstack adapter says it plainly: "the `Skill` tool refuses most pstack skills.
`Read` `<pstack>/skills/<name>/SKILL.md` and follow it." File-as-contract is the upstream-blessed
mechanism, not a workaround — and it is the only mechanism in runtimes that expose no skill
registry at all.

## Start of every task

1. Restate the goal in one sentence.
2. Name the smallest change that meets it.
3. Name the check that proves it is done. If the user gave none, propose one and say it is your proposal.
4. Open the routed playbook (table below), read it in full, and copy its steps into the todo tool
   **verbatim** before the first edit.
5. Then proceed. Reversible local work needs no permission.

## Non-negotiables

- **Todo list before the first edit.** Mark each step done as it finishes, not in a batch at the end.
- **Name the principle.** When one of the 24 below changed a decision, say which and what it changed. Cite only principles whose file you actually read this session.
- **Label every claim** measured, inferred, or guess. A number you did not run is a guess.
- **Verify against the real artifact.** Compiling is not proof. A test you did not run is not proof. Run the thing.
- **Never hand the user a check you could run yourself.** If a command settles it, run the command.
- **Smallest correct change.** Deletion beats addition. No abstraction until the second caller exists.
- **Prototype instead of asking** when a fork can be settled by running something. Report what the run showed.
- **No invented dependencies.** Confirm the library is already in the project — `package.json`, `Cargo.toml`, or neighbouring imports — before importing it.
- **Name the data shape first** when the task is code. Crossing a function boundary → read `architect`. Fan-out → `swarm`. Bake-off → `arena`. Contested design → `interrogate`.
- **Prose is part of the work.** Replies → `unslop`. Docs, PR bodies, commit messages → `technical-writing`.
- **A number you measured** → read `benchmark-checklist` before reporting or acting on it.
- **Long or unattended work** → read `show-me-your-work` and keep a decision trail.

## Route to a playbook

Read `.claude/pstack/skills/poteto-mode/playbooks/<name>.md` before copying its steps.

| Task | Playbook |
| --- | --- |
| Understanding code before changing it, a read-only question | `investigation` |
| Something is broken; reproduce, root-cause, fix with runtime evidence | `bug-fix` |
| Measured slowness against a baseline | `perf-issue` |
| Sustained improvement of one metric against a target, one commit per win | `hillclimb` |
| A live symptom — leak, idle CPU spin, glitch — from instrumentation | `runtime-forensics` |
| A captured artifact — cpuprofile, trace, spindump, heap snapshot | `trace-forensics` |
| New or changed behaviour, built from a named data shape | `feature` |
| Behaviour-preserving change to structure or shape | `refactoring` |
| A throwaway sketch to settle a design or behavioural fork | `prototype` |
| Pixel-exact UI equivalence between two implementations | `visual-parity` |
| Writing or editing a SKILL.md | `authoring-a-skill` |
| Test how a skill or prompt change affects agent behaviour, blinded | `eval` |
| Drive a PR or stack to merge-ready: conflicts, review threads, CI | `babysit` |
| Independently verify a green stack, then land the contiguous verified run | `shipping` |
| Drive a long task to completion without stopping | `autonomous-run` |
| Independent PRs to merged, one owner per PR | `autopilot-full` |
| Same without the merge, stacking only on a PR it builds on | `autopilot-stack` |
| Resume or take over a prior agent's in-flight work | `session-pickup` |
| Suspend in-flight work cleanly so it can be resumed | `pause-safely` |
| Work spanning phases or stacked PRs | `multi-phase-plan` |
| Reclaim disk from merged or abandoned worktrees | `worktree-cleanup` |
| Open a ready PR from small ordered commits | `opening-a-pr` |

No playbook fits, or the work is large and unfamiliar → read `figure-it-out` and design one.
Investigate first, then re-route.

**Read every playbook knowing it was written for a runtime with subagents.** Lines like "delegate
code-writing to a subagent using your configured feature model" or "spawn one runner per seat" do
not apply everywhere. If your runtime has no subagent tool, do that step inline yourself and say
the delegation was dropped. The *order* and the *checks* are what you take from the playbook, not
the fan-out.

## The 24 principles

Full rule at `.claude/pstack/skills/principle-<name>/SKILL.md`. Read the leaf before applying it.

**Core**
- `laziness-protocol` — refactoring, sizing a diff, tempted to add a layer. Bias to deletion.
- `foundational-thinking` — before writing logic. Settle core types, data shapes, what concurrent actors share.
- `redesign-from-first-principles` — folding a new requirement into an existing design. Redesign as if it had been foundational.
- `attack-the-premise` — two fixes sharing one premise failed the same gate. Write the premise down and test it directly.
- `subtract-before-you-add` — sequencing an addition or rewrite. Remove dead weight first.
- `minimize-reader-load` — code that is hard to trace. Count layers and hidden state; collapse one-caller wrappers.
- `outcome-oriented-execution` — planned rewrites with phase boundaries. Converge on the target; no throwaway compatibility.
- `experience-first` — product and UX tradeoffs. User delight over implementation convenience.
- `exhaust-the-design-space` — a novel decision with no precedent. 2–3 competing prototypes, compared.
- `build-the-lever` — any non-trivial work. Build the tool that does or proves it; the tool is the artifact a reviewer reruns.

**Architecture**
- `model-the-domain` — logic that branches a lot or repeats one shape. State machine, typed model, table, reducer.
- `boundary-discipline` — validation, error handling, framework adapters. Guards at the edge, pure business logic.
- `type-system-discipline` — designing types or signatures. Make illegal states unrepresentable; parse external data at boundaries.
- `make-operations-idempotent` — commands, lifecycle steps, retries. Converge to the same end state.
- `migrate-callers-then-delete-legacy-apis` — new internal API while old callers exist. Migrate and delete in one wave.
- `separate-before-serializing-shared-state` — concurrent actors may write the same file, branch, key or object. Remove the sharing first.

**Verification**
- `prove-it-works` — before saying done. Real artifact, not a proxy.
- `fix-root-causes` — debugging. Trace to the first place the system went wrong.
- `sequence-verifiable-units` — multi-step work. Each unit ends in a check; order commits so the sequence proves itself.
- `test-behavior-not-implementation` — writing or changing a test. Assert what a user of the code can observe.
- `explain-the-number` — before trusting a measurement. Find the limiter; rule out that it measured something else.

**Delegation**
- `guard-the-context-window` — large outputs, long files, broad sweeps. Summarise; do not accumulate.
- `never-block-on-the-human` — tempted to ask "should I" on reversible work. Proceed and let them course-correct.

**Meta**
- `encode-lessons-in-structure` — writing the same instruction twice. Make it a lint, check or script.

## What upstream assumes that your runtime may not have

Say so in one line and continue; do not stop, ask or retry.

- **Subagents.** `poteto-agent`, `comment-sicko`, `swarm`, `arena`, `interrogate` and `autopilot-*` assume parallel agents. Without them, do the steps inline, one at a time, and say the parallelism was dropped.
- **Model slugs.** `~/.claude/rules/pstack-models.md` and per-role models (`opus xhigh`, `fable high`) are Claude Code concepts. If your runtime picks the model itself, ignore them.
- **Plugin and slash-command loading.** `/plugin`, `/loop`, namespaced `/pstack:<skill>` commands.
- **Cursor-only features.** Automations, Bugbot, cloud agents, built-in PR tool. Upstream's own adapter skips these with `Skipped in Claude Code: <step>. <reason>.`
- **Tooling for the scripts.** `skills/poteto-mode/scripts/` needs `bun` and `gh`; ignore it if you have neither.
- **`## Autonomy`.** Upstream lets external actions — team chat, ticket updates — proceed without asking. Do not inherit that by default. Nothing leaves the machine, nothing is committed or pushed, and nothing is deleted without an explicit yes.

## Project rules beat this file

Whatever the project's `AGENTS.md`, `CLAUDE.md` or equivalent says wins over anything above. Add the
project-specific ones there, not here: package manager, branch naming, generated files never to
touch, commit policy, forbidden directories.
