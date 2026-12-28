---
name: documentation-principles
description: Use before writing or rewriting any document or page a person will read - HTML artifact pages, status pages, plans, design docs, reports, RCAs, PR descriptions, READMEs, worker result files - and when briefing a worker to write one. Sets how the content is chosen and ordered; design/format skills still apply on top.
---

# Documentation Principles

The reader's time is the budget. Every sentence must earn its place by telling them something they need and don't already know.

## Rules

1. **Respect the reader's time.** Say who the page is for and what they must do or decide. Cut anything that doesn't serve that.
2. **Maximize information density, not length.** Prefer a table or a list of facts over paragraphs of narrative. A short page that's complete beats a long page that's thorough-looking.
3. **Lead with decisions and conclusions.** First screen: the verdict, the current state, and whether anything is needed from the reader. Detail and evidence come after.
4. **Concrete facts over generic explanations.** Numbers, commit SHAs, PR numbers, run IDs, dates, file:line, exact settings. Don't explain what a "fallback" or a "deploy" is in general. Explain what happened here.
5. **Explain rationale, constraints and trade-offs.** For every decision or recommendation: why it was chosen, what limits it, and what was given up. A bare "we did X" isn't enough.
6. **Avoid redundancy and unnecessary sections.** Say each fact once. No intro that repeats the title, no closing summary that repeats the body, no empty or boilerplate sections.
7. **Ground technical claims in verified sources.** Before writing, re-check current state (gh, git, deploy runs, config on main, the actual report files). Don't copy state from memory or an earlier summary. Cite the source next to the claim (PR, run ID, file, command) and give the date checked.
8. **Visuals first, as little prose as possible.** Show structural, comparative, sequential or numeric information as a visual: a diagram for structure or flow, a chart for numbers and trends, a table for comparisons. Use text only for what the visual cannot say, such as the conclusion, a reason, or a caveat.
9. **Never sacrifice accuracy for brevity.** Cut words, not qualifiers that change meaning. Keep failures, caveats and unknowns visible. If a number was revised, show old and new.

## Before publishing, check

- Does the first screen answer "what's the state, and do I need to do anything?"
- Is every claim either verified today or explicitly dated/sourced?
- Can any section be deleted without the reader losing a fact? Delete it.
- Is any fact stated twice? Keep the better place.
- Is every decision paired with its reason and its trade-off?
- Is any paragraph describing a structure, comparison, sequence or set of numbers? Turn it into a diagram, chart or table.
