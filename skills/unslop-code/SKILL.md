---
name: unslop-code
description: Use when writing, changing, refactoring or reviewing code in any project, including tests, scripts and code config, and when briefing a worker or subagent that will write code. Also use before reporting coding work as done, committing, or opening a PR.
---

# Unslop Code

Code is read far more often than it is written. Every line must state its intent by itself, and nothing that does no work may stay tracked.

**Scope:** the rules apply to the lines a task adds or changes. A cleanup or audit task applies them to the whole repo.

## Rules

| # | Rule | Instead |
|---|---|---|
| 1 | No source comments, no JSDoc prose, no TODO/FIXME | Names, types, extracted functions, constants, tests |
| 2 | No workarounds | Fix the root cause. If you can't, stop and report the blocker; do not ship the workaround |
| 3 | Small files and functions | Split by responsibility before a file passes ~400 lines or a function ~40. Split a scene/module that holds UI, state, networking and rules at once |
| 4 | No type escapes: `as unknown`, `as any`, `!` on untrusted data, `@ts-ignore`, `@ts-expect-error`, `@ts-nocheck` | Parse and validate external data at the boundary (schema/guard); use typed builders and fakes in tests |
| 5 | No lint suppression: inline disables, `biome-ignore`, `eslint-disable`, `nolint`, rules turned off in config for a path | Fix the code |
| 6 | Tests never reach private internals (`obj["priv"]`, `(x as any).priv`) | Test through public behavior, or extract the logic into a module with its own public API (a seam) |
| 7 | Delete dead code, unused exports, stale already-implemented plan docs, tracked generated files (`*.pyc`, `dist/`, coverage) | Delete; add the pattern to `.gitignore` and a CI check so it cannot return |
| 8 | No stray `console.*` / `print` debugging | Keep only intentional production logging through the project's logger |
| 9 | Prefer deleting and simplifying over adding abstraction | One call site needs no interface, factory or option |

**Only exception path for rules 4 and 5:** a specific external boundary (a third-party type that is genuinely wrong, a syntax line a tool requires such as a shebang or `rules_version`) makes one unavoidable. Then keep the single narrowest one, and report it explicitly with file:line, why it can't go, and the options. Never keep one silently.

## Before / after

| Slop (before) | Unslopped (after) |
|---|---|
| `// 86400000 = one day; skip idle players`<br>`if (Date.now() - p.lastSeen > 86400000) continue;` | `const ONE_DAY_MS = 24 * 60 * 60 * 1000;`<br>`if (isIdleFor(p, ONE_DAY_MS, Date.now())) continue;` |
| `const room = snap.data() as unknown as Room;` | `const room = parseRoom(snap.data());` with a schema/guard and a test for a malformed document |
| `scene["applyMove"](move);`<br>`expect(scene["board"][3]).toBe("p1");` | Rules extracted to their own module:<br>`expect(applyMove(board, move)[3]).toBe("p1");` |
| `await new Promise((r) => setTimeout(r, 500));` before an assertion | `await waitFor(() => expect(list).toHaveLength(3));`, then fix why the state arrives late |
| `// eslint-disable-next-line @typescript-eslint/no-explicit-any` | The real type, or a parser at the boundary |
| `biome.json`: `useLiteralKeys: "off"` for `**/__tests__/**` | Tests through public API or seams; override deleted |
| `src/util/legacyFormat.ts` exported, never imported | File deleted |
| `scripts/__pycache__/check.cpython-312.pyc` tracked | `git rm --cached`, `__pycache__/` in `.gitignore`, CI fails on tracked generated files |

## Red flags

| Thought | Reality |
|---|---|
| "A comment is clearer here" | Then the name or structure is wrong. Fix that |
| "It's only a test" | Tests are code; rules 4–6 apply in full |
| "The cast is safe, I checked" | Prove it with a guard the compiler can see |
| "I'll split it later" | Split before adding the next responsibility |
| "Might be used someday" | Delete it; git keeps it |
| "Just this one disable" | That is the case to report, not to keep |

## Pre-finish self-check (mechanical, run it)

`files` lists what the check reads. For a cleanup or audit task it is every tracked file: `files() { git ls-files -z; }`. For any other task it is the files the task added or changed, against `BASE`, the commit the task started from:

```bash
files() { { git diff -z --name-only --diff-filter=d "$(git merge-base HEAD "$BASE")"; git ls-files -z -o --exclude-standard; } | sort -zu; }
files | rg --null-data '\.(ts|tsx|js|jsx|mjs|cjs|html|css|vue|svelte)$' | xargs -0 rg -n '(^|\s)//|/\*|^\s*\*(\s|/|$)|<!--' /dev/null
files | rg --null-data '\.(sh|ya?ml|py|toml)$|Dockerfile' | xargs -0 rg -n '#' /dev/null
files | rg --null-data -v '\.md$' | xargs -0 rg -n 'as unknown|as any|@ts-(ignore|expect-error|nocheck)|biome-ignore|eslint-disable|nolint|noqa' /dev/null
files | rg --null-data 'biome\.json|eslintrc|eslint\.config' | xargs -0 rg -n '"off"|overrides' /dev/null
files | xargs -0 rg -n 'console\.(log|debug|info|warn|error)|\bprint\(' /dev/null
files | rg --null-data 'test|spec' | xargs -0 rg -n "\\[['\"][A-Za-z_][A-Za-z0-9_]*['\"]\\]" /dev/null
files | rg --null-data '\.(pyc|log|map)$|__pycache__|^dist/|coverage/' | tr '\0' '\n'
files | xargs -0 wc -l /dev/null | sort -rn | head -11
[ -f package.json ] && npx knip --no-progress
```

Explicit paths make `rg` ignore `-t` and `-g`, so the list is filtered by name first. The list is NUL-separated so a name with spaces stays one path, and `/dev/null` is always a path so an empty list searches nothing rather than the whole repo. The first two greps over-match (URLs, `#` in strings); read every hit. Then run the project's lint, typecheck, tests and build.

The report has one line per hit on a line in scope (see **Scope**): fixed, or an exception with file:line, why it can't go, and the options. Lint, typecheck, tests and build pass.
