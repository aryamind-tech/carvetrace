# SHIP — UI sidebar cleanup + v0.3 visual polish

**Status note (2026-05-25):** the Reconcile sidebar entry / route /
page discussed below was deleted entirely in v0.4 (Phase B of reconcile
removal). The repositioning logic described here is moot ; the entries
no longer exist. This file is preserved as a historical record of the
v0.3 UI polish pass.

Closes the two issues from the `/ai-compliance` screenshot review.
Scope: sidebar entries the v0.3 AI Act work-order forgot to drop, a
stale hardcoded version footer, and five targeted visual polish passes
(A–E). No new features, no information-architecture changes, no
additional CSS frameworks.

## ISSUE 1 — Stale sidebar items + footer version

### Before / after — `Sidebar.tsx`

| Sidebar entry | Before | After |
|---|---|---|
| Dashboard | present | unchanged |
| AI compliance | present | unchanged |
| Run Article 12 audit | present | unchanged |
| Events | present | unchanged |
| Reports | present | unchanged |
| Reports history | present | unchanged |
| TSA anchoring | present | unchanged |
| **Verify** | top-level menu item | **removed from menu** ; `/verify` route still resolvable for direct URL access |
| **Reconcile** | top-level menu item | **removed from menu** ; `/reconcile` route still resolvable (back-compat) |
| **Prove event** | top-level menu item | **removed from menu** ; `/prove-event` route still resolvable ; SpotlightProof remains a CLI feature for forensic edge cases |
| Settings | present | unchanged |
| Footer line | `CarveTrace v0.2.2` (hardcoded) | `CarveTrace v{pkg.version}` — reads `package.json` at build time via `resolveJsonModule` ; `package.json` version bumped to `0.3.0-pre` |

`App.tsx` route table was NOT touched — `/verify`, `/reconcile`, and
`/prove-event` still mount their existing pages, just not from the sidebar.

### Why the package.json bump is safe

`v0.3.0-pre` is a working-version marker on a private (`"private": true`)
package. It is NOT a release tag, NOT a Maven artefact coordinate, and
NOT published anywhere — npm publish is impossible on a private package.
The formal v0.3.0 release tag remains gated by operator approval per
RELEASE_NOTES_v0.3.0.md. Reading the version from `package.json` going
forward kills a class of "stale hardcoded version string" bugs.

## ISSUE 2 — Visual polish (A–E)

### A. Card visual hierarchy + Gap badge contrast

| Element | Before | After |
|---|---|---|
| `Card` (`src/components/ui/Card.tsx`) | `rounded-lg border` only — flat against the background | `rounded-lg border shadow-sm` — separation reads on light backgrounds |
| `Card` header `<h2>` | `text-sm font-semibold` | `text-base font-semibold` — section title now anchors visually above body text |
| `ObligationCard` body title `<h3>` | `text-sm font-semibold` | `text-base font-semibold tracking-tight` — the "Latest model registered" line is now the visual anchor ; the eyebrow ("ARTICLE 12.1 + ANNEX IV §1") stays small uppercase |
| `ComplianceStatusBadge` GAP variant | `bg-rose-100 text-rose-700` (pale red) | `bg-amber-100 text-amber-800` ; PARTIAL also nudged `text-amber-700 → text-amber-800` for consistent contrast |

Pale rose on white read as "error" and had AA-borderline contrast ; amber
signals "attention needed" without the alarm tone — appropriate for a
fresh-start environment where the gap is expected, not a failure.

### B. Iconography

`ObligationCard` now takes a `LucideIcon` prop. Each Article 12
obligation got a subtle 18px monochrome icon (slate-400) :

| Obligation card | Icon |
|---|---|
| Article 12.1 + Annex IV §1 — model registration | `Cpu` |
| Annex IV §2 — dataset reference | `Database` |
| Article 15 — bias monitoring | `Activity` |
| Article 12.2(a) — AI session | `User` |
| Article 12.3 — retention policy | `Lock` |
| Article 12.2(c) + 12.4 — biometric match | `Fingerprint` |

All icons come from `lucide-react` (already a dependency — no new
packages). Sidebar already used `ShieldCheck` for AI compliance and kept it.

### C. Brand-aligned accent colour

`tailwind.config.js` — `accent` palette swapped one-shot :

| Token | Before (blue) | After (emerald, brand-aligned) |
|---|---|---|
| `accent.DEFAULT` | `#1E40AF` | `#059669` |
| `accent.50` | `#EFF6FF` | `#ECFDF5` |
| `accent.100` | `#DBEAFE` | `#D1FAE5` |
| `accent.500` | `#3B82F6` | `#10B981` |
| `accent.600` | `#2563EB` | `#059669` |
| `accent.700` | `#1D4ED8` | `#047857` |
| `accent.900` | `#1E3A8A` | `#064E3B` |

Every consumer (`btn-primary`, `text-accent`, `focus-visible:ring-accent`,
sidebar active state's `bg-accent-50`, "Run Article 12 audit" CTA,
"Download" links) automatically tracks the new palette. Zero per-page
edits required.

The `verdict.verified` colour (`#059669`) and the new `accent.DEFAULT`
now share the same hex — semantically aligned : a verified outcome is a
positive accent, not a separate visual category.

### D. Empty states

- "No audit reports generated yet" — wrapped in a `flex-col items-center`
  block with a 28px `FileText` icon (slate-300) above the text.
- "No AI Act events recorded yet" — same treatment with an `Inbox` icon ;
  the inline `<code>carvetrace model-register</code>` was replaced with
  a new `<CopyableCommand>` component (`src/components/ui/CopyableCommand.tsx`)
  showing a `Copy` icon → `Check` flip on click. Uses
  `navigator.clipboard.writeText` ; swallows permission failures so the
  page stays functional on non-secure contexts (`http://` outside loopback).

### E. Typography hierarchy

After the changes, the visible hierarchy on `/ai-compliance` reads :

| Level | Class | Used by |
|---|---|---|
| h1 (page) | `text-2xl font-semibold tracking-tight` | "AI Act compliance" page heading |
| h2 (card header) | `text-base font-semibold tracking-tight` | Card titles ("Quick actions", "Latest Article 12 audit", "Recent AI Act events") |
| h3 (card body title) | `text-base font-semibold tracking-tight` | Per-obligation card titles ("Latest model registered", etc.) |
| eyebrow | `text-xs uppercase tracking-wider text-slate-500` | "ARTICLE 12.1 + ANNEX IV §1" |
| body | `text-sm` | Card body text |
| meta | `text-xs text-slate-500` | Sub-text, "View latest event →" links |

All classes already in the codebase ; no new fonts, no new utility classes.

## Files changed

| File | Change |
|---|---|
| `carvetrace-ui-web/package.json` | version `0.2.2` → `0.3.0-pre` |
| `carvetrace-ui-web/src/components/layout/Sidebar.tsx` | drop 3 NAV entries (Verify, Reconcile, Prove event) ; remove 3 unused icon imports (FileCheck, GitCompare, Search) ; read version from `package.json` |
| `carvetrace-ui-web/src/components/ui/Card.tsx` | add `shadow-sm` ; bump header title from `text-sm` to `text-base` |
| `carvetrace-ui-web/src/components/ui/ComplianceStatusBadge.tsx` | GAP / PARTIAL use amber palette with `text-*-800` for AA contrast |
| `carvetrace-ui-web/src/components/ui/CopyableCommand.tsx` | NEW small component — `<code>` + clipboard button with `Copy` / `Check` toggle |
| `carvetrace-ui-web/src/pages/AiCompliance.tsx` | add `LucideIcon` per `ObligationCard` ; bump body title to `text-base` ; empty-state icons (`FileText`, `Inbox`) ; replace inline `<code>` with `<CopyableCommand>` |
| `carvetrace-ui-web/tailwind.config.js` | swap `accent` palette from blue → emerald (brand) |

## Bundle size delta

| Asset | Before this cut | After | Δ |
|---|---|---|---|
| `dist/assets/index-*.js` | 343.98 kB | 348.01 kB | **+4.03 kB** |
| `dist/assets/index-*.css` | 23.04 kB | 23.58 kB | **+0.54 kB** |
| `dist/index.html` | 0.58 kB | 0.58 kB | 0 |
| **Total** | **367.60 kB** | **372.17 kB** | **+4.57 kB** |

Well under the +20 kB ceiling. Driver of the delta : eight new Lucide
icons (`Cpu`, `Database`, `Activity`, `User`, `Lock`, `Fingerprint`,
`FileText`, `Inbox`, plus `Copy`/`Check` for `CopyableCommand`) and the
`CopyableCommand` component itself. Removing `FileCheck`, `GitCompare`,
`Search` from the sidebar imports clawed back a small amount.

## Build outputs

- `dist/assets/index-B6XJ-h6E.js` + `dist/assets/index-DABe3dwK.css`
  (different hashes from the previous `index-5jbvqsK1.js` / `index-BBnCMVYT.css` :
  fresh content, no cache collision).
- `target/carvetrace` launcher rebuilt 2026-05-18 04:47 — embedded
  `static/index.html` references the new asset hashes ; brand-green
  `#059669` present in the embedded CSS ; `0.3.0-pre` string in the JS
  bundle ; sidebar NAV patterns for `/reconcile`, `/verify`, `/prove-event`
  are gone (the string "Reconcile" / "Prove event" / "Verify" each appears
  once — page-internal labels on the still-mounted routes, NOT sidebar
  items).

## Out of scope (deliberate, per DO NOT list)

- No new charts, animations, or notifications.
- No new cards on the AI Compliance page — each visible card still has a
  signed report / signed event behind it.
- No new CSS frameworks introduced ; `lucide-react`, `tailwindcss`, `clsx`
  were all already in `package.json`.
- `Verify` was removed from the main sidebar but NOT relocated under
  Settings → Advanced. That relocation is a Settings-page restructuring
  (separate work order) — out of scope for this polish pass. `/verify`
  remains reachable by direct URL until the Settings sub-tab lands.
- No dark-mode review beyond keeping the existing dark variants in step
  with the palette swap (`bg-accent-XXX dark:bg-accent/15` etc. continue
  to work — Tailwind regenerates from the new palette automatically).
- No remote push, no Maven release, no git commit — local working changes
  only, per the operator-action-boundary rule.

## Operator restart (to actually see the changes)

```bash
kill $(pgrep -f "carvetrace serve")    # stop whatever's running
./target/carvetrace serve --carve-data /var/lib/carvetrace
```

Then hit `http://localhost:8080`. Sidebar no longer shows Reconcile /
Prove event / Verify ; footer reads `CarveTrace v0.3.0-pre` ; the
"Run Article 12 audit" CTA and active sidebar item are brand-green ;
obligation cards have icons + shadows + larger titles ; empty states
have an icon and a copyable CLI snippet.
