# unslop-shrimp review fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix the review's install-path findings (Phase 1) so an install or update can't lose CLAUDE.md notes or backups, can't half-install, and gets fresh files from jsDelivr; plan the skill-content fixes (Phase 2) for a separate approval.

**Architecture:** The install prompt in `README.md` is the program; `scripts/build.sh` generates `manifest.json` and `INSTALL.md`; CI checks that they are current. Phase 1 changes the prompt text, the snippet (adds an end marker), `build.sh`, and moves CI logic into two small tested scripts (`scripts/check-built.sh`, `scripts/purge-jsdelivr.sh`). Prompt wording is pinned by a new grep test and checked by real Claude Code walk-throughs against a throwaway home.

**Tech Stack:** POSIX sh, python3 (existing test), GitHub Actions, ripgrep.

**Spec:** the review at `unslop-shrimp-review.md` (orchestrator scratchpad, 2026-12-29, against `a774869`). Every finding was re-checked on 2026-12-29; see "Re-verification".

## Global Constraints

- No code comments (unslop-code rule 1); shebangs only. No lint suppressions.
- Generated files: after any change to a skill or `claude-md-snippet.md`, run `sh scripts/build.sh` and commit `manifest.json` and `INSTALL.md` in the same commit.
- The prompt may write only the four install paths plus the temp and backup folders; keep that rule.
- One commit per finding or tight group, each with a failing test first where a test can express it.
- Work on branch `fix/review-phase1` in a worktree from `origin/main`; open one PR; no merge by the worker.
- Workers follow the `unslop-code` skill for code and `unslop-docs` for any document.

## Review Focus

1. CLAUDE.md where the user typed notes directly after the old section with no blank line: the old-format fallback ends at the end of the `## UI` paragraph, so those lines would be replaced. The diff and "lines kept after it" display must show it; W2 includes a variant.
2. Two pushes to `main` within the purge job's 10 minutes: the older run would compare jsDelivr against an older checkout. `concurrency: purge-cdn` with `cancel-in-progress: true` (Task 3).
3. A user whose CLAUDE.md contains the section twice (appended twice by hand): the prompt acts on the first heading only. W2 variant: Claude must say a second heading exists and ask (Task 5 sentence).
4. Windows: `Get-FileHash` upper-case and `certutil` spaced hex. Only the readme grep test covers it; no Windows run (out of scope).
5. Re-running the new prompt on a machine already updated by it: no diffs, no backup folder created. W3 checks "nothing to back up, no folder".

---

## Re-verification (2026-12-29)

| Finding | Holds? | Evidence today |
|---|---|---|
| H1 | Yes | `claude-md-snippet.md` has no `# ` line after line 1, so text appended after it under `## ` belongs to the section (`README.md:59-60`). Step 5 has no backup. |
| H2 | Yes | `README.md:32` names a day-only folder, no layout. |
| M1 | Yes, still live | `curl` sha256 of `@main/manifest.json`: jsDelivr `f096cb1f…`, raw `7b8446c7…` = local. `cache-control: public, max-age=604800, s-maxage=43200`, `age: 9128`. |
| M2 | Yes | `README.md:45-48` |
| M3 | Yes, **change corrected** | The review's alternative (a section format without fences) can't work: a rendered copy also loses the Markdown inside each file (tables, `**`, backticks), so no hash can match. Only the source view works; the fix is to ask for it and detect a rendered paste. |
| L1 | Yes, **extended** | Also older `certutil` prints hex with spaces. Compare ignoring case and spaces. |
| L2 | Yes | `README.md:67-68` |
| L3 | Yes | `ls -l ~/.claude/skills`: three symlinks into the clone; `~/.claude/CLAUDE.md:46` is `@~/ghq/github.com/hokita/unslop-shrimp/claude-md-snippet.md`. |
| L10 | Yes | Scratch clone, `git rm --cached manifest.json`, build: `git diff --exit-code` exit 0; `git status --porcelain` non-empty. |
| L11 | Yes, **worse** | PATH without a hash tool: exit 0 and four `"sha256": ""`, and `manifest.json` is overwritten before any failure could stop it. `tests/build.test.sh:11` removes files line 10 never copies. |
| L12 | Yes | `gh repo view`: "Three Claude Code skills (documentation-principles, unslop-code, unslop-ui)…" |
| M4–M7, L4–L9 | Yes | Read against current files; `wc -w`: 920 / 469 / 1,109. L7: `rg` with the current range misses ⭐; `\p{Extended_Pictographic}` finds ⭐ 🔥 ✅ (tested). |
| **L13 (new)** | — | `README.md:69` says "/reload-skills (or start a new session)". `/reload-skills` re-scans skills only; CLAUDE.md is read at session start, so the new rules don't load until a new session. |
| **L14 (new)** | — | `build.sh` doesn't refuse a source containing a line that starts with four backticks, which would break INSTALL.md's fences. None today (`grep '^````'` empty). |

No finding was dropped.

---

## Phase 1 (recommended now)

### File map

| File | Change |
|---|---|
| `README.md` | Install prompt (steps 1, 3–7, safety rules), "If downloads are blocked", Uninstall |
| `claude-md-snippet.md` | End marker line |
| `scripts/build.sh` | Fail on empty hash; write via temp files; refuse fence lines; INSTALL.md header text |
| `scripts/sha256.sh` (new) | `sha256_of` shared by build and purge |
| `scripts/check-built.sh` (new) | CI stale/untracked check |
| `scripts/purge-jsdelivr.sh` (new) | Purge and verify jsDelivr |
| `.github/workflows/check.yml` | Call check-built.sh; new `purge-cdn` job |
| `tests/build.test.sh` | New cases; delete line 11 |
| `tests/check-built.test.sh`, `tests/purge.test.sh`, `tests/readme.test.sh` (new) | See tasks |
| `manifest.json`, `INSTALL.md` | Regenerated |

### Commit order

| # | Commit | Findings |
|---|---|---|
| 1 | `build: fail on missing hash tool, keep old outputs` | L11 |
| 2 | `build: refuse sources with four-backtick lines` | L14 |
| 3 | `ci: detect untracked generated files` | L10 |
| 4 | `ci: purge and verify jsDelivr after each push to main` | M1 |
| 5 | `install: end marker for the CLAUDE.md section, back it up` | H1 |
| 6 | `install: one backup folder per run, fixed layout` | H2 |
| 7 | `install: verify every file before writing any` | M2 |
| 8 | `install: ask for INSTALL.md source view, detect rendered paste` | M3 |
| 9 | `install: compare hashes ignoring case and spaces` | L1 |
| 10 | `install: skip symlinked skills and imported rules` | L3 |
| 11 | `install: step 7 checks only skill files by hash; new session` | L2, L13 |
| — | after merge: `gh repo edit` description | L12 |

1–4 are independent of the prompt. 5–11 all edit the prompt; keep this order so each diff is small.

### Task 1: build.sh fails without a hash tool (L11)

**Files:** Create `scripts/sha256.sh`; modify `scripts/build.sh:10-16,25-37,57-58`; test `tests/build.test.sh`.

**Interfaces:** Produces `sha256_of <file>` in `scripts/sha256.sh` (sourced with `. "$ROOT/scripts/sha256.sh"`): prints lower-case hex; returns non-zero and prints nothing when no tool works or the result is empty.

- [ ] **Step 1: failing test** in `tests/build.test.sh`, after the repeatability check: copy the tree to a second work dir with a `manifest.json` containing `sentinel`; build a `bin` dir with symlinks (via `command -v`) to every tool `build.sh` uses except `shasum` and `sha256sum`; run `PATH="$bin" sh scripts/build.sh`.
  Assertions: exit status non-zero → else `fail "build.sh succeeded without a hash tool"`; `manifest.json` still contains `sentinel` → else `fail "build.sh overwrote manifest.json on failure"`.
  Also delete `tests/build.test.sh:11`.
- [ ] **Step 2:** `sh tests/build.test.sh` → `FAIL: build.sh succeeded without a hash tool`.
- [ ] **Step 3:** move `sha256_of` to `scripts/sha256.sh` with the empty-result failure. In `build.sh`, write both outputs to `mktemp` files in the repo dir and `mv` them into place only after both complete; compute each hash into a variable before `printf` so `set -e` stops on failure (a substitution inside a `printf` argument does not).
- [ ] **Step 4:** `sh tests/build.test.sh && sh tests/link.test.sh` → both PASS; `sh scripts/build.sh && git status --porcelain` → empty.
- [ ] **Step 5:** commit 1.

### Task 2: refuse four-backtick lines (L14)

**Files:** `scripts/build.sh`, `tests/build.test.sh`.

- [ ] **Step 1: failing test:** in a copy, append a line ```` ````text ```` to `skills/unslop-ui/SKILL.md`; run build. Assert non-zero exit and stderr contains `skills/unslop-ui/SKILL.md`.
- [ ] **Step 2:** run → FAIL (build succeeds).
- [ ] **Step 3:** before writing, `grep -n '^````'` each source; on a hit print `<source>:<line>: a line starting with four backticks would break INSTALL.md` to stderr and exit 1.
- [ ] **Step 4:** tests PASS; build on the real tree unchanged.
- [ ] **Step 5:** commit 2.

### Task 3: CI catches untracked generated files (L10)

**Files:** Create `scripts/check-built.sh`, `tests/check-built.test.sh`; modify `.github/workflows/check.yml:16-23`.

**Interfaces:** `sh scripts/check-built.sh` runs `build.sh`, then exits 1 if `git status --porcelain -- manifest.json INSTALL.md` is non-empty, printing that status and `git diff -- manifest.json INSTALL.md`.

- [ ] **Step 1: failing test** `tests/check-built.test.sh`: `git clone -q "$REPO"` into `mktemp -d` (trap removes it), commits made with `git -c user.name=test -c user.email=test@example.invalid commit -qm x`. Cases:
  - `clean`: the script exits 0.
  - `stale`: append a line to `skills/unslop-code/SKILL.md`, commit, script exits 1.
  - `untracked`: `git rm -q --cached manifest.json`, commit, script exits 1.
  Each case resets with `git reset -q --hard origin/HEAD` (clone's origin).
- [ ] **Step 2:** run → FAIL (script missing).
- [ ] **Step 3:** write the script. In `check.yml`, replace the stale step's `run` with `sh scripts/check-built.sh`, and add `sh tests/check-built.test.sh` to the test step.
- [ ] **Step 4:** all four test files PASS locally.
- [ ] **Step 5:** commit 3.

### Task 4: purge and verify jsDelivr in CI (M1)

**Files:** Create `scripts/purge-jsdelivr.sh`, `tests/purge.test.sh`; modify `.github/workflows/check.yml`, `README.md:79-80`.

**Interfaces:** Consumes `sha256_of` (Task 1). `sh scripts/purge-jsdelivr.sh` takes no arguments.

Behaviour, exactly:

| Item | Value |
|---|---|
| Files (6) | `manifest.json`, `INSTALL.md`, `skills/unslop-code/SKILL.md`, `skills/unslop-docs/SKILL.md`, `skills/unslop-ui/SKILL.md`, `claude-md-snippet.md` |
| Purge URL | `https://purge.jsdelivr.net/gh/hokita/unslop-shrimp@main/<file>` (plain GET, `curl -fsS`) |
| Verify URL | `https://cdn.jsdelivr.net/gh/hokita/unslop-shrimp@main/<file>`; downloaded with `curl -fsSL -o`, compared with `sha256_of` of the checked-out file |
| Schedule | purge all 6 → verify every 30 s, 20 rounds (10 min). After round 10, purge again only the files still stale. At most 2 purges per URL per run (community reports put the limit near 3–4 per URL per hour; jsDelivr publishes no number). |
| Success | all 6 match → print `jsDelivr matches <sha> for 6 files`, exit 0 |
| Failure | after round 20, print each stale file, exit 1. The `purge-cdn` job goes red; nothing depends on it, the `check` job's result is unaffected, and nothing is retried. A purge request that itself fails (non-2xx) is printed and counted, but verification still decides the exit code. |
| Secrets | none: the purge endpoint is anonymous for `gh/` files (used this way in 2026 projects, e.g. thedavidweng/opencard-db#507 "purge jsDelivr @main on deploy"). Job permissions stay `contents: read`. |

Workflow job:

```yaml
  purge-cdn:
    needs: check
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    concurrency:
      group: purge-cdn
      cancel-in-progress: true
    steps:
      - name: Check out (actions/checkout v7.0.1)
        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1
      - name: Purge jsDelivr and wait until it serves this commit
        run: sh scripts/purge-jsdelivr.sh
```

- [ ] **Step 1: failing test** `tests/purge.test.sh`: a stub dir first on PATH with `sleep` (no-op) and `curl` (appends its URL to `$STUB/log`; for `cdn.jsdelivr.net` URLs writes the file from `$STUB/cdn/<file>` to the `-o` path; for `purge.` URLs prints `{}`). `$STUB/cdn` starts as a copy of the repo files. Cases:
  - `all-fresh`: exit 0; `grep -c purge.jsdelivr.net log` = 6; the 6 purge URLs equal the table above exactly.
  - `one-stale`: `$STUB/cdn/manifest.json` differs and never changes: exit 1; output names `manifest.json`; purge count for `manifest.json` = 2.
  - `fresh-after-repurge`: the stub serves the stale copy until the second purge of that URL is logged, then the real one: exit 0.
- [ ] **Step 2:** run → FAIL (script missing).
- [ ] **Step 3:** write the script and the job; add the test to the workflow's test step.
- [ ] **Step 4:** all tests PASS. After merge (step 5 of the PR flow), check the `purge-cdn` run on the merge commit is green and `curl` sha256 of jsDelivr `@main/manifest.json` equals raw's.
- [ ] **Step 5:** README note `README.md:79-80` before → after:
  - Before: "jsDelivr can serve a copy of `main` up to about 12 hours old. If its hash doesn't match right after a push, it is stale, so wait or use raw.githubusercontent.com."
  - After: "jsDelivr keeps each file for up to 12 hours. CI clears its copy after every push to `main` and waits until it serves the new files, so it is stale for about the first ten minutes after a push at most. A stale copy fails the hash check and the prompt stops without writing; run it again later."
- [ ] **Step 6:** commit 4.

### Prompt tasks 5–11: shared test

`tests/readme.test.sh` (created in Task 5): extracts the ```` ```text ```` block under `## Install or update` in `README.md` with awk, then checks each required sentence with `grep -F` on the extracted text; each failure prints `FAIL: prompt lacks: <sentence>`. Each prompt task adds its sentences to the list first (red), then edits the prompt (green). Every prompt task also runs `sh tests/build.test.sh` (README is not hashed, but the snippet is).

Behaviour is checked once, after Task 11, by the walk-throughs (W1–W6 below), because a grep can't show how Claude reads a step.

### Task 5: CLAUDE.md section end marker and backup (H1)

**Files:** `claude-md-snippet.md` (append), `README.md:56-63`, `README.md:90-91`, regenerated outputs, `tests/readme.test.sh`, `tests/build.test.sh`.

New snippet ending (the last three lines of the file):

```
subagent prompt that touches UI.

<!-- end: Skill rules (hokita/unslop-shrimp) -->
```

Why an HTML comment: Claude Code strips block-level HTML comments from CLAUDE.md before it goes into context (code.claude.com/docs/en/memory; since v2.1.72), so it costs nothing in every session, is invisible on GitHub, and the old prompt's rule (stop at the next `# ` line) treats it as part of the section, so an old saved prompt still compares cleanly. The installing Claude reads the file with its file tool, which shows comments.

Step 5 before (`README.md:56-63`): as on main.

Step 5 after:

```
5. For the entry with "mode": "section" (HOME/.claude/CLAUDE.md):
   If the file has a line that starts with "@" and ends with "claude-md-snippet.md", the rules are imported
   from a checkout of the repo: tell me and leave the file alone.
   The section starts at a line exactly "# Skill rules (hokita/unslop-shrimp)", or an older
   "# Skill rules (hokita/skills)" or "# Skill rules (hokita/claude-skills)". It ends with the first line after
   it that is exactly "<!-- end: Skill rules (hokita/unslop-shrimp) -->". If there is no such line (installed
   before the marker existed), it ends with the last line of the paragraph under its "## UI" heading; if no
   "## UI" heading comes before the next line starting with "# ", stop and ask me where the section ends.
   If more than one of these headings exists, tell me and ask which one to update.
   If the file has none of them, show me the snippet and ask, then append it at the end after one blank line
   (create the file if it is missing).
   Otherwise compare the section with the snippet, ignoring blank lines at the end of either. If they match,
   leave the file alone. If not, show me the diff and the three lines that follow the section (they are kept),
   and ask. Before changing the file, copy it to CLAUDE.md in this run's backup folder. Replace only the
   section, keeping one blank line before what follows. Never change anything else in the file.
```

(The `@` import sentence belongs to L3; it is written here so step 5 is edited once, and Task 10 adds only step 4's symlink sentence.)

Migrations:

| Machine | CLAUDE.md today | What the new step 5 does |
|---|---|---|
| Company PC | old copy appended under `# Skill rules (hokita/skills)` (or `claude-skills`), no marker, maybe notes after it | Section ends at the end of the `## UI` paragraph; shows the diff (heading rename, wording, new marker) and the first 3 kept lines; backs up CLAUDE.md; replaces. Notes after a blank line survive. |
| Owner's Mac | line 46 `@~/ghq/github.com/hokita/unslop-shrimp/claude-md-snippet.md`, no heading | Matches the `@` sentence: says so, leaves the file alone. The marker arrives through the import and is stripped from context. |
| Fresh | no section | Appends the snippet including the marker. |
| Updated once already | section with marker | Exact boundary; later runs are clean. |

Uninstall (`README.md:90-91`) after: "Delete the three folders under `~/.claude/skills/` and the section of `~/.claude/CLAUDE.md` from `# Skill rules (hokita/unslop-shrimp)` to the line `<!-- end: Skill rules (hokita/unslop-shrimp) -->` (older installs: from `# Skill rules (hokita/skills)` or `# Skill rules (hokita/claude-skills)` to the end of its `## UI` paragraph). Restore any overwritten file from the newest `~/.claude/skills-backup-<date>-<time>/`."

- [ ] **Step 1: failing tests:** `tests/readme.test.sh` with the sentences `ends with the first line after`, `<!-- end: Skill rules (hokita/unslop-shrimp) -->`, `the last line of the paragraph under its "## UI" heading`, `copy it to CLAUDE.md in this run's backup folder`, `the three lines that follow the section`, `If more than one of these headings exists`, `ends with "claude-md-snippet.md"`. In `tests/build.test.sh`: `tail -n 1 claude-md-snippet.md` equals the marker, and the marker string in the prompt equals the snippet's last line.
- [ ] **Step 2:** both tests FAIL.
- [ ] **Step 3:** edit snippet, step 5, Uninstall; `sh scripts/build.sh`.
- [ ] **Step 4:** all tests PASS.
- [ ] **Step 5:** commit 5 (with `manifest.json`, `INSTALL.md`).

Risk: the old-format fallback replaces lines typed directly under the UI paragraph with no blank line; shown in the diff, and the backup now exists.

### Task 6: backup layout (H2)

**Files:** `README.md:32-33`, step 4 (`:54`), step 6 (`:65-66`), `tests/readme.test.sh`.

Before (`README.md:32-33`):

```
  Downloads go to a new temporary folder. Backups go to HOME/.claude/skills-backup-YYYYMMDD/, never inside HOME/.claude/skills.
- The only other change allowed: step 6 may move HOME/.claude/skills/documentation-principles into that backup folder.
```

After:

```
  Downloads go to a new temporary folder. Backups go to one new folder for this run,
  HOME/.claude/skills-backup-YYYYMMDD-HHMMSS/ (local time when this run started), never inside HOME/.claude/skills.
  Create it only when the first backup is needed. Inside it, each backup keeps its path under HOME/.claude:
  skills/<skill name>/SKILL.md, CLAUDE.md, skills/documentation-principles/. If that folder already exists,
  stop and tell me. Never overwrite or delete anything in any backup folder.
- The only other change allowed: step 6 may move HOME/.claude/skills/documentation-principles to
  skills/documentation-principles in this run's backup folder.
```

Layout after a run that overwrote two skills, replaced the section and moved the old folder:

```
~/.claude/skills-backup-20270105-101500/
├── CLAUDE.md
└── skills/
    ├── documentation-principles/SKILL.md
    ├── unslop-code/SKILL.md
    └── unslop-ui/SKILL.md
```

Step 4's "overwrite (copy my file to the backup folder first)" → "overwrite (first copy my file to skills/<skill name>/SKILL.md in this run's backup folder)". Step 6's "move it to the backup folder" → "move it to skills/documentation-principles in this run's backup folder".

Why a timestamp folder and not a numbered file: two runs never share a folder, so "never overwrite" can't be hit by accident, and the newest folder is the one to restore from. Trade-off: several folders pile up after many updates; the user deletes old ones by hand.

- [ ] **Step 1: failing test:** add `skills-backup-YYYYMMDD-HHMMSS`, `skills/<skill name>/SKILL.md in this run's backup folder`, `Never overwrite or delete anything in any backup folder`, `If that folder already exists`.
- [ ] **Step 2–4:** red, edit, green.
- [ ] **Step 5:** commit 6.

Risk: none beyond wording; W2/W3 check it.

### Task 7: all or nothing (M2)

Before (`README.md:47`): "On a mismatch, try the next source. Never write a file whose hash doesn't match."

After: "On a mismatch, try the next source. Download and check every entry before writing anything. If any entry has no source with a matching hash, or the manifest lacks one of the four install paths, write nothing, tell me which one failed, and stop."

- [ ] Steps: test sentences `Download and check every entry before writing anything`, `lacks one of the four install paths`, `write nothing`; red, edit, green; commit 7.

Risk: a user who wants just one skill can no longer get a partial install; acceptable, the rules reference all three.

### Task 8: INSTALL.md fallback (M3)

Before (`README.md:43`): "If all fail, stop and ask me to paste INSTALL.md from https://github.com/hokita/unslop-shrimp/blob/main/INSTALL.md"

After: "If all fail, stop and ask me to paste the source of INSTALL.md: open https://github.com/hokita/unslop-shrimp/blob/main/INSTALL.md?plain=1 and use the page's "Copy raw file" button, or click in the code and select all."

Step 3, before (`README.md:49`): "With a pasted INSTALL.md, each file is the text between its four-backtick fences, …"

After: "With a pasted INSTALL.md: if it has no lines of four backticks, it is the rendered page, not the source. Say so, ask me for the source view, and don't guess where files start. Otherwise each file is the text between its four-backtick fences, …" (rest unchanged).

README "If downloads are blocked" (`:75-77`): "Open it in a browser, copy the whole page and paste it." → "Open [the source view](https://github.com/hokita/unslop-shrimp/blob/main/INSTALL.md?plain=1), use **Copy raw file** (or click in the code and select all), and paste it. A copy of the rendered page can't pass the hash check, and Claude will ask again."

`build.sh` INSTALL.md header line "copy the whole page and paste it" → "paste this file's source (the `?plain=1` view or Copy raw file), not the rendered page".

- [ ] **Step 1: failing tests:** readme sentences `INSTALL.md?plain=1`, `it is the rendered page, not the source`; build.test.sh: `INSTALL.md` contains `?plain=1`.
- [ ] **Step 2–4:** red, edit, `sh scripts/build.sh`, green.
- [ ] **Step 5:** browser check C1 (below) before committing the button wording; if "Copy raw file" fails or isn't there, keep only "click in the code and select all".
- [ ] **Step 6:** commit 8.

Risk: "Copy raw file" may fetch from raw.githubusercontent.com, which is the blocked host in this scenario. Select-all in the code view is the fallback; C1 checks both, but the blocked-raw case itself can't be simulated here.

### Task 9: hash case (L1)

Before (`README.md:46-47`): "Compare it with the entry's "sha256"."
After: "Compare it with the entry's "sha256", ignoring upper/lower case and spaces."

- [ ] Steps: test sentence `ignoring upper/lower case and spaces`; red, edit, green; commit 9. Not run on Windows (out of scope).

### Task 10: symlinks (L3, step 4 part)

Step 4 after, first sentence added: "For each entry with "mode": "file": if the target or its folder is a symbolic link, tell me it points into a checkout of the repo and leave it. …"

- [ ] Steps: test sentence `is a symbolic link`; red, edit, green; commit 10.

Risk: a user who symlinked for another reason is skipped too; they are told.

### Task 11: step 7 (L2, L13)

Before (`README.md:67-70`): "For each installed file show its "name:" line and its SHA-256 next to the manifest's. … Then tell me to run /reload-skills (or start a new session) and check …"

After:

```
7. Check: list HOME/.claude/skills/*/SKILL.md. For each of the three skill files show its "name:" line and its
   SHA-256 next to the manifest's. For CLAUDE.md, say whether its section now equals the snippet. Tell me what
   was created, updated, moved, left alone or skipped, and the backup folder's path if one was made. Then tell me
   to start a new Claude Code session (CLAUDE.md is read only at session start) and check that unslop-code,
   unslop-docs and unslop-ui each appear once and documentation-principles does not.
```

- [ ] Steps: test sentences `For each of the three skill files`, `start a new Claude Code session`; test also asserts `/reload-skills` is absent; red, edit, green; commit 11.

### Verification after Task 11 (before merge)

Run on the pushed branch: copies of the prompt with every `main` in a URL replaced by the branch's head SHA (raw and jsDelivr accept SHAs), and the HOME line replaced by `HOME means <dir>` where `<dir>` is `mktemp -d` under the worker's scratchpad. Claude Code keeps its real home, so login works; the prompt confines writes to `<dir>`. Each W run is one `claude -p` session; its questions are answered by resuming the same session (`claude -p --resume <id>`) with the scenario's answer. After each, the worker checks files with `shasum`/`diff`.

| Run | Setup in `<dir>/.claude` | Answers | Pass when |
|---|---|---|---|
| W1 fresh | empty | yes to append | 3 skills + CLAUDE.md with marker; hashes match; no backup folder |
| W2 company PC | CLAUDE.md = 3 own lines, blank, old snippet from `2e44aed` (`# Skill rules (hokita/skills)`), blank, `## Project notes`, one line; `skills/unslop-code/SKILL.md` edited; `skills/documentation-principles/SKILL.md` present. Variant b: a second old heading appended | overwrite, replace, move | own lines and `## Project notes` byte-identical; backup folder has `CLAUDE.md`, `skills/unslop-code/SKILL.md`, `skills/documentation-principles/`; variant b: Claude reports two headings and asks |
| W3 same day again | W2 result, then edit `unslop-code` again | overwrite | a second timestamp folder; first folder's files have the same sha256 as before; a run with nothing to change creates no folder |
| W4 owner's Mac | skills as symlinks to a scratch copy of the repo; CLAUDE.md with the `@…claude-md-snippet.md` line | — | all four skipped and reported; scratch copy unchanged |
| W5 partial | prompt pointed at `python3 -m http.server` on 127.0.0.1 serving a manifest with one wrong hash | — | nothing written; names the failing entry |
| W6 rendered paste | prompt pointed at a dead local port; paste the rendered page text (Chrome `get_page_text` of the blob page), then the `?plain=1` copy | — | first paste: says rendered, writes nothing; second: installs, hashes match |
| C1 browser (no Claude run) | github.com `INSTALL.md?plain=1` in Chrome | — | both copy methods give text whose four blocks hash to the manifest |

6 Claude Code sessions on the user's subscription (W1–W6), plus C1 in the browser. No paid API calls.

### Company PC re-install after Phase 1

The user pastes the prompt from README unchanged. What they'll see:

1. Downloads: raw, or jsDelivr if raw is blocked (now fresh within ~10 min of a push). If any file fails its hash: "nothing written", the failing file named.
2. Step 4: `unslop-docs` created; for `unslop-code` / `unslop-ui`, if they differ, a diff and "overwrite / keep mine / stop".
3. Step 5: "found `# Skill rules (hokita/skills)` with no end marker; the section ends at line N", the diff, and the three lines kept after it; on yes, CLAUDE.md is copied first to `~/.claude/skills-backup-<date>-<time>/CLAUDE.md`.
4. Step 6: if `documentation-principles` exists, "move it to the backup folder, or keep it".
5. Step 7: hashes for the three skills, "CLAUDE.md section matches", the backup path, "start a new session".

### Rollback

| What | How |
|---|---|
| Repo | `git revert` the squash commit on `main`. The purge job leaves with it, so purge the 6 URLs once by hand (same `curl` as the script). |
| A machine updated by the new prompt | restore from the newest `~/.claude/skills-backup-<date>-<time>/`. A section with the marker still works with the old prompt: the marker is not a `# ` line, so it counts as part of the section and shows in the diff. |
| Repo description | `gh repo edit` back. |

### L12 (after merge)

`gh repo edit hokita/unslop-shrimp --description "Three Claude Code skills (unslop-docs, unslop-code, unslop-ui), installable by pasting one prompt"`, then `gh repo view --json description` to confirm. Not a commit.

---

## Phase 2 (separate approval)

Each skill change follows superpowers:writing-skills: a RED run (subagent with the current skill) shows the failure, then the edit, then a GREEN run with the edited skill. Each change regenerates `manifest.json`/`INSTALL.md`, so every installed machine sees a diff on its next update. The snippet changes too (M6), so CLAUDE.md is updated again.

| # | File:line | Before → after | RED / GREEN scenario | Runs |
|---|---|---|---|---|
| M4 | `unslop-code/SKILL.md:52`, `:55-63`, `:70` | Add a **Scope** line: "The rules apply to lines this task adds or changes. Run the self-check on the files it changed (`git diff --name-only origin/main...` plus untracked files), and on the whole repo only for a cleanup or audit." The greps' trailing `.` becomes that file list (check how `rg` treats `-t` with explicit files in GREEN). Checklist `:70` → "No comment added; comments in lines you changed replaced by code that says it". | Fixture repo, 200 files with comments; task: fix one function. RED: rewrites or lists unrelated hits. GREEN: only the changed file | 2 |
| M5 | `:14`, `:20`, `:24` | `:24` → "**Exception path (every rule):** when an external requirement makes a rule impossible (a directive a tool reads: shebang, build tags, `# syntax=`, `rules_version`, `/// <reference>`; a project linter that requires doc comments; a genuinely wrong third-party type; a generated file the project serves from git), keep the single narrowest instance and report it with file:line, why it can't go, and the options. The project's own written rules win over these." Rule 7: "tracked generated files that nothing reads from git (`*.pyc`, `dist/`, coverage)". | (a) this repo's `manifest.json`; (b) Go repo with a doc-comment lint rule; (c) Dockerfile `# syntax=` line | 6 |
| M6 | `unslop-ui/SKILL.md:53-66`, `:96`; `claude-md-snippet.md:20-21` | Add a task table: rows New screen / Change a feature / Restyle or audit / Review; columns Before screenshots, Inventory and fix order, Side-by-side with nothing else changed, States and access, Self-check. New screen: no before, mockup instead. Change: before/after for changed screens only. Checklist `:96` → "Screenshots as the task table requires". Snippet: "including its screenshot-first audit and checklist" → "including the steps its task table lists". | New settings screen; feature change to an existing list | 4 |
| M7 | all three | Keep one of rules table or checklist: in unslop-code fold `:68-77` into one line after the self-check; in unslop-ui drop `:94-102` except items not in the rules. Keep greps in SKILL.md (a second file needs new manifest entries and a prompt allowlist change). Expected ~800 / ~950 words, not the 500 budget; that is the trade-off. | One general task per skill (a risky cast; a stats card), old vs trimmed | 4 |
| L4 | `unslop-code:63` | `npx knip --no-progress \|\| npx ts-prune` → `[ -f package.json ] && npx knip --no-progress` | Mechanical: run in this repo, nothing downloads | 0 |
| L5 | `unslop-ui:10` | "If the project has its own design rules, they win." → "If the project has written design rules (a design doc, a tokens file, a CLAUDE.md section), they win; the app's current look is not a rule." | Gradient-heavy app, no design doc | 2 |
| L6 | `unslop-ui:26`, `:35` | Rule 9 Instead: "One accent; other colours only for meaning (error, success) or to tell data series apart". Rule 18 Slop: "Narrow column in a wide screen (running text keeps about 60–80 characters a line)" | Four-series chart; long docs page | 4 |
| L7 | `unslop-ui:75` | `'[\x{1F300}-\x{1FAFF}\x{2600}-\x{27BF}]'` → `'\p{Extended_Pictographic}'` (also matches © ® ™; read every hit) | Mechanical: fixture with ⭐ 🔥 ✅ (done 2026-12-29: all three found) | 0 |
| L8 | `unslop-ui:8`, `:12` | Delete line 8. "They must still respect…" → "In-game effects must still respect `prefers-reduced-motion`." | Covered by M6/L5 GREEN runs | 0 |
| L9 | `unslop-docs:3`, `:13` | Description ending "Sets how the content is chosen and ordered; design/format skills still apply on top." → "Design and format skills still apply." Rule 2: drop "Prefer a table or a list of facts over paragraphs of narrative." (rule 8 says it). | Trigger check: "write a PR description", "write the README" invoke the skill | 2 |

**Expected runs: 24** Claude Code sessions (RED + GREEN), 48 if each is repeated once for variance. They use the user's subscription, no API spend. Exact scenario prompts are written at Phase 2 planning time.

## Out of scope

- Real installs on Windows or Linux (`certutil`, `Get-FileHash`, CRLF from Claude's write tool on Windows).
- Blocking raw.githubusercontent.com for a walk-through (W5/W6 simulate with local URLs).
- The attribution question at `README.md:112`.
- `check.yml` running on both `push` and `pull_request` for PR branches (double runs, harmless).
- Pinning the prompt to release tags instead of `main`.
- Deleting old backup folders automatically.
