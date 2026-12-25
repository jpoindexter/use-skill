# use-skill — `/use` Skill Sweep Dispatcher

A meta-skill for AI coding agents (Claude Code, Codex, Gemini CLI, opencode, Cursor). Select `$use` in the Codex skill picker or type `/use <task>` in Claude Code. The agent sweeps its **entire installed-skill inventory**, selects **every** relevant skill — process, domain, and verification — loads them all, and does the task with their combined guidance.

## The problem it fixes

Agents with big skill libraries still work from memory. Given a task, they either invoke zero skills ("I know this domain") or grab the first plausible match and start. The rest of the inventory — the accessibility skill, the state-machine skill, the premortem skill whose descriptions literally name the task — never loads.

## Measured effect

Built test-first (RED → GREEN, per TDD-for-documentation):

| | Skills invoked | Behavior |
|---|---:|---|
| **Baseline** (same task, no meta-skill) | 2 | First-match satisficing: two flow skills, everything else from memory. No roster, no process skills, no verification pass. |
| **With `/use`** (same task) | 24 matched | Full sweep with declared roster, family dispatchers deduped, process → domain → verify load order, premortem included, footer separating load-bearing skills from loaded-but-unused. |

Test task: "plan a settings screen for a React app" against an inventory of ~150 skills.

## Audio effects and plugin hosts

Install [Audio Effect Skills](https://github.com/jpoindexter/audio-effect-skills) with `python3 scripts/install.py` from its checkout. Try `$use Diagnose a click when turning the EQ knob` or `$use Trace VST3 automation that arrives one block late`. The `audio-effects` runner selects focused `afx-*` procedures. Try `$use Find the procedures for Pirkle PDF page 459` to locate delay timing, or `$use Compare my filter gain and phase table` for the response calculator. With the second-edition PDF supplied locally, try `$use Find zipper noise in the Pirkle index and show the related skill`. Only the optional index reader needs PyMuPDF. The examples run offline without playing audio.

## Idiomatic Rust

Install [Idiomatic Rust Skills](https://github.com/jpoindexter/idiomatic-rust-skills) from its checkout with `python3 scripts/install.py`. Try `$use Avoid copying unedited playlist names in Rust` or `$use Review a queued Rust Play command after track replacement`. For import failures try `$use Trace errors dropped by flat_map in Rust`. The `idiomatic-rust` runner can select an `idr-*` procedure, walk through related decisions and run a bundled Rust example locally.

## Rust concurrency

Install [Rust Atomics Skills](https://github.com/jpoindexter/rust-atomics-skills) from its checkout with `python3 scripts/install.py`. Try `$use Review the release/acquire handoff in this Rust buffer` or `$use Diagnose a missed Condvar wakeup`. The `rust-atomics` runner selects focused `ral-*` procedures. Try `$use Compare Rust atomic instructions on this machine` for the local compiler probes. For worker state reuse, try `$use Review AtomicBool::get_mut between batches`. The optional Rust experiments run locally and do not play audio.

## Music processing

For beat timing, waveform previews, song identification and other music analysis jobs, install [Music Processing Skills](https://github.com/jpoindexter/music-processing-skills) with `python3 scripts/install.py` from its checkout. The `music-processing` runner selects focused `fmp-*` procedures. For example, try `$use Check if a moved song still fits my saved cues`, `$use Estimate BPM from onset strengths` or `$use Diagnose beat drift from paired timestamps`. For a quiet mixer, try `$use Trace the level drop from these dBFS readings`. For a passage in Müller’s 2015 book, try `$use Find the skills for Fundamentals of Music Processing section 2.1.1`. The [section map](https://github.com/jpoindexter/music-processing-skills/blob/main/SECTIONS.md) and numerical examples work offline after installation.

## Product acceptance and agent loops

With [Product Acceptance](https://github.com/jpoindexter/product-acceptance) installed, `$use` can select from 112 [BDD workflows](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#bdd-focused-procedures), 94 [Modern Software Testing workflows](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#modern-software-testing-techniques), 129 [Evals workflows](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#evals-for-ai-engineers), and 178 [Loop Engineering workflows](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md#loop-engineering-playbook). The [focused routes](https://github.com/jpoindexter/product-acceptance/blob/main/references/routing.md#focused-procedures) cover 145 additional commands and the [offline calculators](https://github.com/jpoindexter/product-acceptance/blob/main/references/calculators.md) support all four families. Rerun `python3 scripts/install.py` from that checkout after updating it.

```text
$use Which features have examples but still lack release evidence?
$use Test two self-loops before each exit in our order model.
$use Compute agreement with missing ratings and check the exclusions.
$use Check whether a restart reset the agent step cap.
$use Check whether our AI grader misses errors compared with human labels.
$use Test how our agent resumes after a timed-out write without duplicating it.
```

## How it works

1. State the task in one line.
2. Refresh the **full** inventory for the current workspace. On Codex, the bundled inventory helper reads the live [skill catalog](https://learn.chatgpt.com/docs/app-server#skills), including enabled plugins and newly installed skills. On other hosts, combine the host list with the relevant skill directories. For skill edits, resolve installed copies to their canonical Git source.
3. Select every skill whose triggers overlap the task's work type, domain, platform, or implied quality dimensions. Borderline → include.
4. Use a family dispatcher for the skills it routes to and retain relevant skills outside its routing scope.
5. Declare the roster: `Skills matched (N): …` — then load **all** of them, no cap.
6. Load order: process skills → domain skills → verification skills.
7. Do the task; conflicts resolve toward the more specific skill, and user instructions always beat a loaded skill's process demands.
8. Footer: `Skills applied: …`

Full procedure, quick-reference table, common mistakes, and red-flags list in [`SKILL.md`](SKILL.md).

To inspect the current Codex inventory directly, run this from the checkout with Python 3 and Codex on PATH. The output is one JSON record per enabled skill, including its description, path, and scope.

```bash
python3 scripts/codex-inventory.py --cwd /path/to/workspace
```

## Install

```bash
git clone https://github.com/jpoindexter/use-skill.git
cd use-skill
./install.sh
```

The installer honors `CODEX_HOME` for Codex and `USE_SKILL_CODEX_ROOT` for an explicit skill directory. Run `bash tests/install.sh` for an isolated install check.

The installer creates non-destructive links for Claude Code, Codex, and the shared
agent skill root. It refuses to overwrite an existing file or a link to a different
checkout. Run `./install.sh --check` to verify all three links. Start a new task after
installation so the host rebuilds its skill inventory; an already-running task may
continue to report the skill as unavailable because its inventory snapshot is stale.

In Codex, type `$use` to explicitly select the installed skill, even if `/use` returns no command. A separate prompt file is unnecessary.

For **Gemini CLI** (`~/.gemini/commands/use.toml`), **opencode** (`~/.config/opencode/command/use.md`), and **Cursor** (`~/.cursor/commands/use.md`): create a command file whose prompt says — *"Read `<repo path>/SKILL.md` and follow its procedure exactly for: `$ARGUMENTS`"* (Gemini uses `{{args}}`).

### Always-on (recommended)

Typing `/use` requires knowing this skill exists — the same discovery problem it solves. Make the sweep the default instead: add the one-paragraph directive from [`SKILL.md` → "Always-on mode"](SKILL.md#always-on-mode-recommended) to your agent's global instruction file (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`, `~/.config/opencode/AGENTS.md`). Then every non-trivial task gets the sweep automatically, and `/use` is just the manual override.

## Related

- [`find-skills`](https://skills.sh/) — discovers and installs *new* skills from the ecosystem. `/use` routes skills you already have; when the sweep finds a gap, `find-skills` fills it.
- [`biz-skills`](https://github.com/jpoindexter/biz-skills) — 264 business frameworks as a `/biz` dispatcher, same routing philosophy scoped to one library.
- [`product-management-skills`](https://github.com/jpoindexter/product-management-skills) — `/pm` dispatcher for evidence-based product discovery, strategy, metrics, delivery, and AI-product decisions.
- [Product Acceptance](https://github.com/jpoindexter/product-acceptance) — `product-acceptance` routes the [catalog of BDD, ISTQB, Modern Software Testing Techniques, Evals for AI Engineers, Loop Engineering and companion skills](https://github.com/jpoindexter/product-acceptance/blob/main/references/catalog.md). Install the suite with `python3 scripts/install.py` from that checkout.

## License

MIT

## Routing design tasks

For a new screen, a substantial redesign or a visual critique, the sweep can select [Design Director](https://github.com/jpoindexter/design-director). Install it separately to use its [illustrated examples](https://github.com/jpoindexter/design-director#try-the-demos). If `$usedesign` has already selected it, the sweep reuses that selection.

```text
$use Redesign the catalogue review screen. Compare three layouts with the same
incorrect price, then show how the chosen layout prevents a mistaken save.
```

Try `$use Audit our settings form for component drift, unreadable text and missing interaction states.`

The sweep checks the active host for [usedesign](https://github.com/jpoindexter/usedesign), `design-guide`, `atomic-design-system`, `type` and `visual-qa`. These are optional companions. Resolve each through the enabled inventory, including namespaced plugin commands. Use the current project’s interface and documented checks as the reference.
