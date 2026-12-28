---
name: unslop-code
description: Use when writing, changing, refactoring or reviewing code in any project, including tests, scripts and code config, and when briefing a worker or subagent that will write code. Also use before reporting coding work as done, committing, or opening a PR.
---

# Unslop Code

Code is read far more often than it is written. Every line must state its intent by itself, and nothing that does no work may stay tracked.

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

Every `rg` takes an explicit path (`.`): without one it reads stdin and hangs in a non-interactive shell. Adjust globs to the project; report each hit as fixed or as a reported exception.

```bash
rg -n --hidden -g '!node_modules' -g '!dist' -g '!*.lock' -g '!pnpm-lock.yaml' '(^|\s)//|/\*|^\s*\*(\s|/|$)|<!--' -t ts -t js -t html -t css .
rg -n -g '!node_modules' '#' -t sh -t yaml -t py .
rg -n -g '!node_modules' -g '!*.md' 'as unknown|as any|@ts-(ignore|expect-error|nocheck)|biome-ignore|eslint-disable|nolint|noqa' .
rg -n -uu -g 'biome.json*' -g '.eslintrc*' -g 'eslint.config.*' -g '!node_modules' '"off"|overrides' .
rg -n -g '!node_modules' 'console\.(log|debug|info|warn|error)|\bprint\(' .
rg -n -g '*test*' -g '*spec*' -g '!node_modules' "\\[['\"][A-Za-z_][A-Za-z0-9_]*['\"]\\]" .
git ls-files | rg '\.(pyc|log|map)$|__pycache__|^dist/|coverage/'
git ls-files -z | xargs -0 wc -l 2>/dev/null | sort -rn | sed -n '2,11p'
npx knip --no-progress || npx ts-prune
```

The first two greps over-match (URLs, `#` in strings); read every hit. Then run the project's lint, typecheck, tests and build.

## Checklist

- [ ] Zero comments added; any comment touched was replaced by code that says it
- [ ] No workaround; root cause fixed or blocker reported
- [ ] No new file over ~400 lines, no function over ~40; big files split by responsibility
- [ ] No type escape or lint suppression, or each one reported with file:line and reason
- [ ] Tests use public behavior or seams, no bracket access to privates
- [ ] Dead code, unused exports, stale plan docs and tracked generated files removed
- [ ] No stray console/print
- [ ] Self-check run; lint, typecheck, tests, build pass; exceptions listed in the report
