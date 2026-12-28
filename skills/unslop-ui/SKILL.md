---
name: unslop-ui
description: Use when creating, changing, restyling or reviewing any user interface in any app (pages, screens, components, forms, tables, charts, game HUDs, UI copy, empty/loading/error states), when auditing a screen for "slop", and when briefing a worker or subagent that will touch UI.
---

# Unslop UI

Rules informed by public writing on removing AI slop from UI.

Every pixel and word must help the user act. Decoration that signals "AI made this" erodes trust; delete it. If the project has its own design rules, they win.

**Game exemption:** in-game effects (particles, landing glows, shakes, ceremony effects on the play field) are gameplay feedback and are exempt from rule 11. Menus, panels, HUD and copy in games follow all 20 rules. They must still respect `prefers-reduced-motion`.

## The 20 rules

| # | Rule | Slop | Instead |
|---|---|---|---|
| 1 | No colored left borders | `border-left: 4px solid accent` on cards/callouts | Spacing, a heading, or nothing |
| 2 | One icon family | Mixed outline/filled/emoji/sets | One set, one stroke, one size scale |
| 3 | No cards in cards | Bordered box inside bordered box | One container; group with spacing |
| 4 | Real type scale | Ad-hoc 13/15/17/19px | A defined scale (e.g. 12/14/16/20/28), hierarchy from size + weight |
| 5 | Natural text wrap | Forced `<br>`, truncation that hides meaning, orphan words in headings | Let text wrap; `text-wrap: balance` for headings |
| 6 | Grid alignment | Edges that almost line up | Every element on a shared grid/edge |
| 7 | Consistent radius | 4/8/12/20px mixed | One radius token (plus full-round for pills/avatars) |
| 8 | Shadows have a light source | Shadows in all directions, colored shadows | One direction, subtle, only for elevation |
| 9 | One accent color | Several bright colors competing | One accent; other color only for meaning (error, success) |
| 10 | Remove what isn't needed | Sublabels, repeated facts, KPI tiles nobody acts on | Delete, then delete more |
| 11 | No glows or gradients | Neon glow, gradient text/buttons/backgrounds | Flat color; contrast from value, not effects |
| 12 | Emoji are not icons | 🔥⚙️💸 as nav/buttons | Icons from rule 2's family |
| 13 | No fake live dots | Pulsing "live" dots without real-time data | Show real status only when it is real |
| 14 | Avoid uppercase labels | Eyebrow caps, `text-transform: uppercase` labels | Sentence case; hierarchy via size/weight |
| 15 | Headings say something | "Overview", "Welcome back!", slogans | The fact or task: "3 bookmarks to read" |
| 16 | Buttons name the action | "Submit", "OK", "Continue" | "Save bookmark", "Delete room" |
| 17 | Fewer font sizes | 6+ sizes on one screen | 3–4 per screen |
| 18 | Use your space | Narrow column in a wide screen, cramped mobile | Fill the container; check narrow widths |
| 19 | Don't invent numbers | "10k+ users", fake stats, placeholder metrics | Real data or nothing |
| 20 | Reuse components | Three button styles, one-off inputs | Existing components; fix all siblings together |

## Required states and access (part of every audit)

| Check | Pass |
|---|---|
| Empty state | Says what the user gets and offers the action, or the section hides |
| Loading | One skeleton/indicator matching final layout; no layout shift, no empty-state flash |
| Error | Says what happened and what to do; a retry when retry is possible |
| Contrast | Text ≥ 4.5:1 (large ≥ 3:1), including disabled-looking text that is still read |
| Focus visible | Every interactive element shows focus on keyboard |
| No hover-only | Every affordance and tooltip reachable by tap and keyboard |
| Reduced motion | `prefers-reduced-motion: reduce` removes non-essential animation |
| One primary action | One filled primary button per view |
| Controls work | No dead buttons, fake toggles, links to nowhere |

## Audit workflow

1. **Screenshot first.** Capture each screen as the user sees it (desktop + 390px phone, light + dark if supported) before touching code. Include empty, loading and error states.
2. **Inventory.** For each screen list violations as `rule # · element · evidence`. Count per rule; screenshots are the evidence.
3. **Fix in this order** (highest user harm first):
   1. fake content and dead controls (19, 13, broken buttons)
   2. color, gradients, glows (9, 11, 1, 8)
   3. typography (4, 17, 14, 5)
   4. layout and spacing (3, 6, 18, 7)
   5. icons (2, 12)
   6. copy (15, 16, 10)
   7. component reuse (20)
4. **Re-screenshot** each fixed screen side by side with the original; nothing else may change.
5. **Critique, then delete more** before showing it.

## Mechanical self-check (run from the app's source root)

```bash
rg -n 'border-left:\s*[2-9]px|border-l-[2-9]|border-l-(4|8)' .
rg -n 'gradient\(|bg-gradient|from-\w+-\d+ to-|text-shadow|drop-shadow|shadow-\w+-\d+/|glow' .
rg -n 'text-transform:\s*uppercase|\buppercase\b|tracking-widest' .
rg -n 'animate-ping|animate-pulse|pulse' .
rg -n '[\x{1F300}-\x{1FAFF}\x{2600}-\x{27BF}]' -g '*.{tsx,jsx,ts,js,html,vue,svelte}' .
rg -no 'text-(xs|sm|base|lg|xl|[2-9]xl)|font-size:\s*[0-9.]+(px|rem)' . | sed 's/.*://' | sort | uniq -c | sort -rn
rg -no 'rounded(-\w+)?|border-radius:\s*[0-9.]+(px|rem)' . | sed 's/.*://' | sort | uniq -c | sort -rn
rg -n '>(Submit|OK|Continue|Click here)<|"(Submit|OK)"' .
```

Every `rg` takes an explicit path; read every hit (many are legitimate). Then check states and access by hand on the screenshots.

## Red flags

| Thought | Reality |
|---|---|
| "A gradient makes it pop" | Contrast and hierarchy make it pop |
| "The emoji is friendlier" | It reads as filler; use the icon set |
| "Users like seeing activity" | Fake activity is a lie the user will catch |
| "I'll label the section" | If the content says it, the label is noise |
| "Just one more card" | Group with spacing; borders are a last resort |
| "It's only a placeholder number" | Placeholders ship; show real data or nothing |

## Checklist before finishing

- [ ] Before/after screenshots per changed screen (desktop + phone)
- [ ] Inventory per screen with rule numbers; all fixed or listed as a reported exception
- [ ] Empty, loading, error states present and honest
- [ ] Contrast, focus visible, no hover-only, reduced motion checked
- [ ] One accent, one radius, one icon family, ≤ 4 font sizes per screen
- [ ] No invented numbers, no dead controls, one primary action per view
- [ ] Mechanical self-check run; exceptions reported with file:line and reason
