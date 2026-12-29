# Skill rules (hokita/unslop-shrimp)

## Documents and pages

No slop documents. Before writing any document or HTML page a person will read (artifact pages, plans,
reports, RCAs, PR descriptions, READMEs, worker result files), invoke the `unslop-docs` skill and
follow it, without being asked. Put the same requirement in every worker prompt that asks for a document
or page.

## Code

No slop code. Before writing, changing, refactoring or reviewing code in any project (source, tests,
scripts, code config), and again before reporting it done, committing or opening a PR, invoke the
`unslop-code` skill and follow it, without being asked. Put the same requirement in every worker or
subagent prompt that writes code.

## UI

No slop UI. Before creating, changing, restyling or reviewing any user interface in any app (screens,
components, copy, empty/loading/error states), invoke the `unslop-ui` skill and follow it, including its
screenshot-first audit and checklist, without being asked. Put the same requirement in every worker or
subagent prompt that touches UI.

<!-- end: Skill rules (hokita/unslop-shrimp) -->
