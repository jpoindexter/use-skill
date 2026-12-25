---
name: use
description: Use when the user invokes $use or /use followed by a task, asks "which skills apply to this", or hands over any non-trivial task where installed skills might exist but haven't been loaded — especially when about to work from memory in a domain the skill inventory covers.
---

# /use — Skill Sweep Dispatcher

## Overview

**Never work from memory when an installed skill covers the task.** This meta-skill sweeps the *entire* installed-skill inventory, selects every skill relevant to the task, loads them all, and then does the task with their combined guidance.

The failure mode this fixes: an agent receives a task, feels competent, and answers from memory — invoking zero of the 5+ installed skills whose descriptions literally name the task. Partial recall of a skill is not having read it.

## When to use

- The user selected `$use` in Codex or typed `/use <task>` in Claude Code — the text after `/use` is the task.
- The user asks "what skills apply?" / "use whatever skills fit".
- You're starting a task and haven't checked the inventory yet.

Skip the sweep for casual conversation, trivial one-line answers, or requests that explicitly limit work to a named set of skills.

## Procedure

1. **State the task** in one line. If the invocation had no task text, ask for it — nothing else.
2. **Refresh the complete inventory for the task’s working directory.** On Codex, run [the inventory helper](scripts/codex-inventory.py) on every sweep, even when the prompt already contains a skill list. Use the directory containing this `SKILL.md` to resolve the script path. Keep the output in a temporary file and search its names and descriptions with broad queries for the work type, domain, platform, and verification needs. Read result ranges in chunks if tool output truncates.

   ```sh
   inventory_file=$(mktemp)
   python3 "<use skill directory>/scripts/codex-inventory.py" --cwd "$PWD" > "$inventory_file"
   ```

   - The helper reads enabled project, user, system, and plugin skills from Codex’s [workspace skill catalog](https://learn.chatgpt.com/docs/app-server#skills). It refreshes newly installed skills and preserves namespaced plugins and distinct definitions. Include any additional active-host skills from the task context, such as a tool or plugin available only in the current session.
   - If the live query is unavailable, combine the current host’s enabled list with applicable workspace and configured skill roots, including `.agents/skills`, `.claude/skills`, `~/.agents/skills`, `${CODEX_HOME:-$HOME/.codex}/skills` and `~/.claude/skills` as supported by the host. Read frontmatter and verify eligibility before invoking a filesystem candidate. Respect disabled skills, project scope, and host precedence. Count aliases of the same skill once.
   - When changing a skill, resolve the installed copy to its canonical source-controlled repository before editing. Compare bytes, inspect the installer or provenance, and preserve unrelated work. Never edit a plugin cache, generated copy, or vendored snapshot as if it were the source. If ownership is ambiguous, report the ambiguity instead of guessing.
3. **Select every relevant skill.** A skill is relevant if its description's triggers overlap the task's:
   - **work type** (new feature → brainstorming/planning; bug → debugging; review → review skills; estimate → outside-view)
   - **domain/artifact** (UI screen, API, form, doc, deploy, git)
   - **platform/technology** (iOS, React, CSS, SQL)
   - **quality dimensions the task implies** (accessibility, performance, security, testing)
   Cast wide — include process skills, domain skills, AND verification skills. When in doubt about a borderline skill, include it; you can discard after reading.
4. **Dedupe families.** Use a dispatcher for the members it explicitly routes to. Keep directly requested skills and independently relevant skills from other families in the sweep. For product work, check `pm` and the relevant book-specific skills in the live inventory. A task may need skills from multiple collections, such as a discovery interview from `cdh-*`, a release slice from `usm-*`, and a time appetite from `shapeup-*`.
5. **Declare the roster.** Before loading, output one line: `Skills matched (N): a, b, c…`. Then load them ALL — no cap. If N is huge (>12 after family dedupe), that's still the roster; the user asked for all of them.
6. **Load in this order:** process skills (brainstorming, planning, debugging) → domain/implementation skills → verification/review skills. In Claude Code, load via the Skill tool. In other agents, Read each skill's `SKILL.md`.
7. **Do the task** applying the combined guidance. Where two skills conflict, follow the more specific one and say so. Where a loaded skill's process (interactive Q&A gates, mandated report files) conflicts with the user's explicit instructions (e.g. "answer in one message"), the user instruction wins — note the conflict in one line and fold the skill's substance into the deliverable.
8. **Footer:** end with `Skills applied: a, b, c` (only the ones that actually shaped the output).

## Quick reference — task signal → skill families

| Task signal | Look for skills about |
|---|---|
| build / add / create feature | brainstorming, planning, TDD, the domain itself |
| bug / broken / flaky / error | systematic debugging, root-cause, testing |
| New app screen, redesign, visual direction, generic UI, agent workspace or finished visual critique | Select [`design-director`](https://github.com/jpoindexter/design-director) when enabled. Use its three-layout comparison for substantial design work and its matched before/after check for small fixes. Reuse any selection made by `usedesign`. For an audit, preserve the requested read-only scope. |
| screen / UI / component / layout | `usedesign` for routing, `design-guide` for project conventions, `atomic-design-system` for shared components, `type` for typography, `visual-qa` for rendered checks, plus relevant flow, accessibility and platform guidance |
| Build, redesign, polish, or review a marketing site, landing page, or product website, including requests to improve visual taste or fix a generic look | Upstream Taste Skill as `taste-skill:design-taste-frontend` in Codex or `design-taste-frontend` when only the standalone skill is available. Load one copy. On other interfaces, use it when the user explicitly requests Taste Skill or its workflow. Treat `taste-skill` as the legacy name for this route. |
| review / audit / "is this good" | code review, security, a11y audit, heuristics, blind-spot |
| estimate / plan / roadmap | outside-view, premortem, prioritization |
| business / pricing / strategy | business frameworks, negotiation, focus |
| product discovery / strategy / metrics / AI product | `pm` dispatcher |
| Full-product acceptance criteria / end-to-end persona journeys / edge-case coverage / acceptance tracker / release readiness | `product-acceptance` for scoped, observable checks and evidence requirements. Read its routing guide and use relevant companion skills for release slicing, functional acceptance, real-path verification, agent evaluation, user testing, product review and post-release outcomes. |
| BDD in Action / behavior-driven development / Example Mapping / Gherkin / Cucumber / Screenplay / living documentation | Select the relevant `bdd-*` workflow. Use `bdd-example-map` for unanswered rules, `bdd-feature-map` for alternate paths, `bdd-formulate` for executable examples or `bdd-release-evidence` for readiness. |
| Cucumber step finishes too early, rules pending at release, or uncertain automation value | [BDD procedures](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#bdd-focused-procedures) include `bdd-step-completion`, `bdd-readiness-matrix` and `bdd-automation-triage`. |
| Open and closed boundaries, incorrect comparisons, self-loops before exits | Check [model and domain procedures](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#domain-and-model-testing-focused-procedures) including `mst-mixed-corner`, `mst-operator-signature` and `mst-loop-order`. |
| Cohen or weighted kappa, Fleiss, Krippendorff, MRR or NDCG | [Evaluation procedures](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#ai-evaluation-focused-procedures) include `evals-cohen-kappa`, `evals-weighted-kappa`, `evals-fleiss-kappa`, `evals-nominal-alpha`, `evals-mrr` and `evals-ndcg`. Check the scale and missing judgments. |
| Numbered agent pattern, dispatch after a restart, hung tool, early success | Match the [specific pattern](https://github.com/jpoindexter/product-acceptance/blob/main/references/loop-patterns.md) or [focused loop procedure](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#agent-loop-focused-procedures). Separate `loopeng-step-cap`, `loopeng-wall-timeout` and `loopeng-goal-exit`. Use the [local calculators](https://github.com/jpoindexter/product-acceptance/blob/main/references/calculators.md) on recorded fixtures. |
| ISTQB CTFL / requirements traceability / systematic test design / regression / test management | Select the relevant `istqb-*` workflow. Start with `istqb-trace` for missing links, `istqb-boundaries` for limits, `istqb-decision-table` for combinations, `istqb-states` for event sequences or `istqb-regression` after a fix. |
| Modern Software Testing Techniques / Forgács and Kovács / model-based testing / optimized domain testing / combinatorial testing | Match the task to an installed `mst-*` skill in the [full catalog](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#modern-software-testing-techniques). Start with `mst-choose-model` for workflows, `mst-domain-scope` for decision rules, `mst-odt-rules` for interacting policies or `mst-t-wise` for input combinations. |
| Mutation testing / shrinking a failing case / intermittent failures | Use `mst-mutation-audit` to find faults a passing suite misses, `mst-reduce-path` to shorten an action sequence, `mst-delta-debug` to minimize failing input or `mst-flaky-window` to isolate timing. |
| Evals for AI Engineers / Shreya Shankar and Hamel Husain / AI quality / error analysis / LLM-as-judge | Match the measurement question to a live `evals-*` skill in the [Evals catalog](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#evals-for-ai-engineers). Use `evals-open-code` for first failures, `evals-calibrate-judge` for grading errors or `evals-correct-rate` for a biased pass rate. |
| RAG / conversation quality / failed tool calls / production AI drift | Start with `evals-grounding` for unsupported claims, `evals-session-score` for multi-turn outcomes, `evals-transition-heatmap` for recurring failures or `evals-judge-drift` when scores change. |
| The 0→1 Loop Engineering Playbook / Valenx Press / ReAct / agent loop design and acceptance | Match the control to an installed `loopeng-*` skill in the [Loop Engineering catalog](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#loop-engineering-playbook) or [numbered pattern index](https://github.com/jpoindexter/product-acceptance/blob/main/references/loop-patterns.md). Use `loopeng-spec` for the overall contract, `loopeng-strategy-test` for ReAct versus planning or `loopeng-team-design` for multi-agent roles. |
| Agent loops that repeat, resume after timeouts, need approvals or exceed their budgets | Test the control with `loopeng-cycle-break`, `loopeng-unknown-write`, `loopeng-approval-policy` or `loopeng-spend-reserve`. Reconcile uncertain effects before retrying. Use `product-acceptance` for an audit spanning multiple controls or the acceptance tracker. |
| AI agent engineering, autonomous operations, agent harnesses, Dibia, Gulli and Nawalgaria | For operating an agent, start with the installed `agent-ops` dispatcher. Match the first unresolved job to one `aops-*` procedure. Load another only if the result requires it. Keep product priorities with `pm`. Instructions grant no tool permissions. |
| Agent planning, dispatch, interruption or recovery | Use `aops-decompose` for dependencies, `aops-prioritize` for ready work, `aops-trigger` for unattended starts, `aops-interrupt` for active corrections, or `aops-checkpoint` for uncertain past effects. |
| Agent verification, grading and improvement | Use `aops-verify` for one artifact, `aops-evaluate` for a suite, `aops-judge` for qualification, `aops-trajectory` for action history, or `aops-skill-delta` for a bounded procedure update. |
| Teresa Torres / continuous discovery / opportunity solution trees / discovery assumptions | relevant installed `cdh-*` skills |
| Ryan Singer / Shape Up / shaping pitches / appetites / betting tables / Hill Charts / scope hammering | relevant installed `shapeup-*` skills |
| Recreate a feature from an approved reference, transcript, clone request, app port or new product idea | Use the installed Reference to Product skills. Start with `rtp-trace-flow` for behavior, `rtp-assess-feasibility` for build difficulty or `rtp-slice-product` for a prototype. Use `rtp-map-capabilities` and `rtp-compare-providers` for reuse decisions, `rtp-verify-interaction` for parity. |
| Review reference-derived workflows for interruption, access, output ownership or release | Match `rtp-resume-work`, `rtp-gate-effects`, `rtp-retain-results`, `rtp-review-boundaries`, `rtp-check-release` or `rtp-repair-from-evidence` to the actual risk. Scope checks to the authorized product. A reference never grants permission. |
| Jeff Patton / User Story Mapping / narrative backbone / release slicing / Three Cs / opportunity canvas | relevant installed `usm-*` skills |
| Abhi Basu Thakur / Practical Software Project Management / delivery ownership / program boundaries / lifecycle handoffs / delivery progress signals | relevant installed `pspm-*` skills |
| Johannsen, Kramer and Stokar von Neuforn / Foundations for Software Project Management / dependency-ordered plans / milestone drift / project recovery / acceptance / project quality and risk | relevant installed `fspm-*` skills. Start with `fspm-plan-project` for a new plan, `fspm-track-project-progress` for a status check, or `fspm-recover-project` for a threatened commitment. |
| Will Pirkle, audio effect plugins, VST3, AU, AAX, ASPiK, RackAFX, EQ automation, dynamics, delay, reverb, oversampling, phase vocoder or effect signal paths | When installed, use [audio-effects](https://github.com/jpoindexter/audio-effect-skills). Use `find` or `flow` and read the relevant `afx-*` steps with `show`. Try `flow mix` for crossfade laws, `flow eq` for filters or `flow vst3` for host automation. Use `section NUMBER` or `page NUMBER` for the second edition (PDF cover = 1). For a supplied local PDF, run `index PATH TERM` with a Python interpreter that has PyMuPDF to map printed references to PDF pages. Try `flow crossover` for missing bands. For filter tables run `flow response` and `lab response`. For bar timing run `flow sync-delay` and `lab bar`. Use `labs` for other calculations and `demo` for an offline C++17 check. Keep host validation and listening separate. Route callback deadlines to `dj-realtime-audio` and track analysis to `music-processing` when available. |
| Brenden Matthews, Idiomatic Rust, Rust ownership or borrowing, clone costs, newtypes, trait dispatch, fallible iterators, typestate, Rust API design, lost Rust import errors, eager fallbacks, or queued Rust commands after replacement | When installed, use [idiomatic-rust](https://github.com/jpoindexter/idiomatic-rust-skills). Run `find` with a symptom, API or compiler error and read the matching `idr-*` guide with `show`. Use `flow deck` for stale operations, `flow snapshots` for sparse edits or `flow api` for public contracts. Try `flow lookup` for nested options, `lab imports` for invalid rows or `lab tails` for unequal zipped sequences. Use `labs` and `lab NAME` for isolated examples. With a supplied local PDF, `index PATH TERM` checks the matching edition. Route memory ordering to rust-atomics. |
| Rust Atomics and Locks, Rust memory ordering, Send and Sync, Arc lifetime, channels, deadlocks, missed wakeups, contention, Rust audio handoffs, RawMutex, blocked stdout or atomic instruction selection | When installed, use [rust-atomics](https://github.com/jpoindexter/rust-atomics-skills). Find relevant `ral-*` procedures via `find` or `flow`, then read them with `show`. Use `flow publication` for ordering, `flow wake` for waits or `flow audio` for callback ownership. Use `flow logging` for blocked writers, `flow reuse` for worker resets and `flow recovery` for interrupted lock updates. Pass qualified API names such as `AtomicBool::get_mut` to `find`. For a supplied local EPUB, `index PATH TERM` follows its index links to related skills. For atomic instruction comparisons, use `flow codegen` and the optional `codegen` command to inspect compiler output for bundled probes. The Rust labs demonstrate specific schedules. Keep timing evidence with `dj-realtime-audio` when available. |
| Fundamentals of Music Processing, music information retrieval, mixer level loss, MIDI timing, waveform previews, spectrograms, tempo or beat grids, chord or key analysis, track identification, relinking, structure or source separation | When installed, use [music-processing](https://github.com/jpoindexter/music-processing-skills) as the runner. Select only the relevant `fmp-*` procedures via `find` or `flow`, read them with `show` and use applicable offline labs. For a numbered section of Müller’s 2015 edition run `section NUMBER` and distinguish direct citations from related tasks. Use `flow levels` to trace low mixer output, `flow tempo` for unknown BPM and `flow sync` to investigate timing against a reference. For paired DJ output traces, use `dj-beat-alignment` if available. Keep recording, playback and device changes within the user’s request. |
| Baidu Unlimited OCR / labeled page output / local PDF to Markdown with page breaks | `unlimited-ocr` when the task names the runner or requests its workflow |
| ship / deploy / release | verification, preflight, release checklists |

## Common mistakes

- **Working from memory:** "I know React forms" → the inventory has form-flow, a11y, and component-state skills that know more. Sweep first.
- **First-match satisficing:** loading one skill and starting. The instruction is *every* relevant skill, not the best one.
- **Skipping process skills:** jumping to domain skills without brainstorming/debugging discipline when the work type calls for it.
- **Double-loading families:** check which members the dispatcher actually routes to before adding direct matches.
- **Description-recall as reading:** deciding a skill "basically says X" from its description. Load it; skills evolve.
- **Silent roster:** loading skills without declaring the matched list — the user can't correct scope they can't see.
- **Editing the installed copy:** changing `~/.codex/skills`, `~/.claude/skills`, a plugin cache, or a vendor snapshot without locating the canonical Git source. The apparent fix will drift or be overwritten.

## Red flags — stop and re-sweep

- "This doesn't really need a skill" — check the inventory anyway; that instinct is the failure mode.
- "Too many skills matched, I'll trim to the top 2" — the point of /use is all of them.
- "I remember what that one says" — you remember its description. Read the skill.

## Always-on mode (recommended)

Typing `/use` requires knowing this skill exists — the same discovery problem it solves. Fix: make the sweep the default by adding one directive to your agent's **global** instruction file, so `/use` becomes the manual override instead of something to remember.

Drop this block into the file for whichever agents you run. Keep the MUST/imperative wording — smoke-testing showed milder phrasing ("run the sweep before working") gets silently skipped by fast models, while Codex-class models honor it either way:

```markdown
## Skill Sweep — always on (MANDATORY)
BEFORE answering any non-trivial task (build, debug, review, design, plan — anything
beyond a one-line factual answer), you MUST run the `use` skill sweep: enumerate the
installed skill inventory, select every skill relevant to the task, read those skills,
and apply them. Output a "Skills matched (N): ..." line before your answer and end
with "Skills applied: ...". Do NOT skip this because the task seems simple enough to
answer from memory — that instinct is the exact failure this rule exists to prevent.
```

For agents without a native skills folder, replace "run the `use` skill sweep" with: *"read `<repo path>/use-skill/SKILL.md` with your file-read tool and follow its procedure (inventory at `~/.claude/skills/`, one subfolder per skill, description in each `SKILL.md` frontmatter)"*.

| Agent | Global instruction file |
|---|---|
| Claude Code | `~/.claude/CLAUDE.md` |
| Codex CLI | `~/.codex/AGENTS.md` |
| Gemini CLI | `~/.gemini/GEMINI.md` |
| opencode | `~/.config/opencode/AGENTS.md` |
| Cursor / Copilot CLI | `AGENTS.md` in each project (no reliable global file) |

For agents where this skill isn't installed as a native skill, change the directive's second line to: *"follow the procedure in `<repo path>/use-skill/SKILL.md`"*.

## Related

- [Design Director](https://github.com/jpoindexter/design-director) — visual direction, reference-led demos, rendered critique and retesting. [`usedesign`](https://github.com/jpoindexter/usedesign) selects design specialists from the installed inventory.
- `find-skills` — discovers and installs NEW skills from the ecosystem (skills.sh). `/use` routes skills you already have; if the sweep finds a gap, suggest `find-skills`.
- [`product-management-skills`](https://github.com/jpoindexter/product-management-skills) — `/pm` dispatcher for discovery, strategy, positioning, pricing, metrics, experiments, delivery, and AI-product decisions.
- [Product Acceptance](https://github.com/jpoindexter/product-acceptance) — `product-acceptance` routes the [catalog of BDD, ISTQB, Modern Software Testing Techniques, Evals for AI Engineers, Loop Engineering and companion skills](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md). Install the suite with `python3 scripts/install.py` from that checkout.
- [Agent Operations](https://github.com/jpoindexter/agent-operations-skills) — `agent-ops` and `aops-*`.
- [Continuous Discovery Habits skills](https://github.com/jpoindexter/continuous-discovery-habits-skills) — `cdh-*`.
- [Shape Up skills](https://github.com/jpoindexter/shape-up-skills) — `shapeup-*`.
- [Reference to Product skills](https://github.com/jpoindexter/reference-to-product-skills) — `rtp-*`.
- [User Story Mapping skills](https://github.com/jpoindexter/user-story-mapping-skills) — `usm-*`.
- [Practical Software Project Management skills](https://github.com/jpoindexter/practical-software-project-management-skills) — `pspm-*`.
- [Audio Effect Skills](https://github.com/jpoindexter/audio-effect-skills) — `audio-effects` and `afx-*` for plugin engineering and offline DSP checks.
- [Idiomatic Rust Skills](https://github.com/jpoindexter/idiomatic-rust-skills) — `idiomatic-rust` and `idr-*` for Rust design decisions and executable examples.
- [Rust Atomics Skills](https://github.com/jpoindexter/rust-atomics-skills) — `rust-atomics` and `ral-*` for Rust concurrency reviews and experiments.
- [Software Project Management Foundations skills](https://github.com/jpoindexter/software-project-management-foundations-skills) — `fspm-*`.
