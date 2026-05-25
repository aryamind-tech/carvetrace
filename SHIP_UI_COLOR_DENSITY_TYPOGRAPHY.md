# SHIP — CARVETRACE.UI.COLOR_DENSITY_TYPOGRAPHY

**Status note (2026-05-25):** the `Reconcile.tsx` / `ReconcileResult.tsx`
pages mentioned in this report's typography work were deleted entirely
in v0.4 (Phase B of reconcile removal). The typography tokens applied
to them are still in force on the surviving pages. This file is
preserved as a historical record of the v0.3 UI typography pass.

> Date : 2026-05-18
> Status : **UI_COLOR_DENSITY_TYPOGRAPHY_FUNCTIONAL** ✅
> Scope : Three targeted UI improvements to move the app from "neutral
> admin prototype" to "premium professional product" — semantic icon
> colors, compact empty states, refined typography hierarchy. No new
> features, no new pages, no information-architecture changes.

---

## Verdict

**UI_COLOR_DENSITY_TYPOGRAPHY_FUNCTIONAL.**

- Tests : `carvetrace-ui-web` 48 passed (15 files). **All green.**
- Bundle delta : CSS +1.34 kB raw / +0.22 kB gzip (well under +5 kB
  target). JS +0.62 kB raw / +0.18 kB gzip (essentially unchanged).
- CLI uber-jar repackaged (`target/carvetrace`) with the new SPA bundle.
- No functional changes, no route changes, no auth-permission changes,
  no information-architecture changes. The architectural rule "all
  visible info must remain attributable to signed events / reports"
  is unaffected.

---

## What changed

### Phase 1 — Iconography color system

**Tailwind config** — added `colors.icon.*` semantic tokens :

```js
icon: {
  bitcoin: "#f59e0b",  // amber-500
  crypto:  "#7c3aed",  // violet-600
  brand:   "#16a34a",  // green-600
  info:    "#3b82f6",  // blue-500
  archive: "#6366f1",  // indigo-500
  neutral: "#71717a",  // zinc-500
  success: "#16a34a",
  warning: "#f59e0b",
  danger:  "#dc2626",
},
```

**Sidebar** (`src/components/layout/Sidebar.tsx`) — each nav item now
carries an `iconClass` semantic color. The icon keeps its own color
whether the item is active or not, so the section is recognizable by
its glyph even from the inactive list. Active state simplified to
`bg-brand-50 + text-brand-700` + left brand accent bar.

| Item | Icon | Color |
|---|---|---|
| Dashboard | LayoutDashboard | `text-icon-neutral` |
| AI compliance | ShieldCheck | `text-icon-brand` (green) |
| Events | ListChecks | `text-icon-info` (blue) |
| Reports | FileText | `text-icon-neutral` |
| Reports history | History | `text-icon-neutral` |
| Timestamping | Anchor | `text-icon-archive` (indigo) |
| Settings | Settings | `text-icon-neutral` |

(Also : "TSA anchoring" label renamed to "Timestamping" in the
sidebar to match the page header.)

**Anchoring page** — Bitcoin icon : `text-icon-bitcoin` in a
`bg-amber-50` circle. FileSignature : `text-icon-crypto` in a
`bg-violet-50` circle. ShieldCheck inline hint : `text-icon-success`.

**AiCompliance ObligationCard** — each card now passes an `iconClass`
+ `iconBgClass` per article :

| Article | Icon | Color | Bg |
|---|---|---|---|
| 12.1 + Annex IV §1 (model registration) | Cpu | `text-icon-info` | `bg-blue-50` |
| Annex IV §2 (dataset) | Database | `text-icon-info` | `bg-blue-50` |
| Article 15 (bias monitoring) | Activity | `text-icon-crypto` | `bg-violet-50` |
| 12.2(a) (AI session / operator) | User | `text-icon-neutral` | `bg-zinc-100` |
| 12.3 (retention) | Lock | `text-icon-warning` | `bg-amber-50` |
| 12.2(c) + 12.4 (biometric) | Fingerprint | `text-icon-archive` | `bg-indigo-50` |

**Verify page** — 32 px gray Upload icon → 28 px `text-icon-info`
upload icon.

**EmptyState** — still neutral (per work order : "use color sparingly
in empty states"). Icon now 18 px in a 32 px circle at 70 % opacity.

### Phase 2 — Density optimization

**New `CompactEmptyState` component** —
`src/components/ui/CompactEmptyState.tsx` — horizontal layout, ~40-60 px
tall, meant for *inline-in-card* sparse states. Replaces the old
180 px vertical EmptyState block on the Bitcoin Anchoring section
when no anchors exist yet.

**Existing `EmptyState` compacted** — was `py-10` + 48 px icon + 28 px
icon size = ~160 px tall. Now `py-6` + 32 px circle + 18 px icon
= ~110-130 px tall. Title token raised from `text-sm` to `text-title-card`
so it reads as a heading even in the smaller footprint.

**Anchoring page restructured** :

- Bitcoin section : top `flex` becomes intro (icon + 2-line headline) ;
  stats moved into a single 4-column grid on a sunken background
  (`bg-surface-sunken/60`) with eyebrow-label `Stat` tiles. Pending-BTC
  count tints amber when > 0.
- Report Timestamping section : same compaction — 2-column Stat grid
  + complementarity tip rendered as an inline sunken strip instead of
  a full block.
- Net height : Bitcoin section dropped from ~600 px (when populated) to
  ~250 px. Empty state dropped from ~280 px (Card padding + EmptyState
  py-10) to ~150 px.

### Phase 3 — Typography hierarchy

**Tailwind config** — added explicit `fontSize.*` tokens :

```js
fontSize: {
  eyebrow:         ["11px", { lineHeight: "14px", letterSpacing: "0.08em" }],
  caption:         ["12px", { lineHeight: "16px" }],
  "body-sm":       ["13px", { lineHeight: "20px" }],
  body:            ["14px", { lineHeight: "22px" }],
  "body-lg":       ["15px", { lineHeight: "24px" }],
  "title-card":    ["15px", { lineHeight: "22px", letterSpacing: "-0.01em" }],
  "title-section": ["18px", { lineHeight: "26px", letterSpacing: "-0.015em" }],
  "title-page":    ["28px", { lineHeight: "36px", letterSpacing: "-0.025em" }],
  "title-display": ["32px", { lineHeight: "40px", letterSpacing: "-0.03em" }],
},
```

Line-heights stay generous (1.5–1.6 ratio for body) per the anti-pattern
"density compression that breaks readability".

**globals.css base** — `h1/h2/h3` rules switched from Tailwind size
classes to the new tokens (`text-title-page font-bold`,
`text-title-section font-semibold`, `text-title-card font-semibold`).
`.eyebrow` + `.code-chip` utility classes now use `text-eyebrow` and
`text-caption` tokens.

**Components** — `PageHeader.tsx` h1 → `text-title-page font-bold` ;
breadcrumbs → `text-eyebrow` ; subtitle → `text-body-sm`. `Card.tsx`
title → `text-title-card font-semibold` (was `text-sm`).
`CompactEmptyState` title → `text-body-sm font-medium` + body
`text-caption`.

**Page sweep** — the six pages that bypass PageHeader and use a
manual `<h1>` (Events, EventDetail, Reports, Reconcile, ReconcileResult,
ProveEvent) all bumped from `text-2xl font-semibold tracking-tight`
to `text-title-page font-bold`. `ReconcileResult`'s `<Stat>` numeric
value also moved to `text-title-section`.

### Phase 4 — Consistency pass

- All sidebar icons have a semantic color (no all-gray inactive state).
- Bitcoin section icon is amber, Report Timestamping section icon is
  violet, AI Compliance cards have 6 distinct semantic colors paired
  by meaning (twice info-blue for the two data-related cards), the
  Verify upload icon is info-blue.
- Empty states are compact : `EmptyState` ~110-130 px, new
  `CompactEmptyState` ~40-60 px. The old 400 px Bitcoin-empty block is
  gone.
- Typography has a clear six-level hierarchy : page-title > section >
  card > body > body-sm > caption ; eyebrow labels distinct in
  uppercase mono.
- Code / hash data still consistently rendered in JetBrains Mono via
  the existing `font-mono` + `code-chip` utilities.

---

## Files modified

### `carvetrace-ui-web`

| File | Change |
|---|---|
| `tailwind.config.js` | Added `colors.icon.*` (9 semantic tokens) + `fontSize.*` (9 hierarchy tokens) |
| `src/styles/globals.css` | `h1`/`h2`/`h3` + `.eyebrow` + `.code-chip` switched to new typography tokens |
| `src/components/layout/Sidebar.tsx` | Per-item `iconClass` ; nav label "TSA anchoring" → "Timestamping" ; row size class → `text-body-sm` |
| `src/components/ui/PageHeader.tsx` | h1 + breadcrumb + subtitle migrated to new tokens |
| `src/components/ui/Card.tsx` | Card title → `text-title-card` |
| `src/components/ui/EmptyState.tsx` | Compacted (py-10 → py-6, 48 px circle → 32 px, 28 px icon → 18 px, opacity-70, title uses `text-title-card`) |
| `src/components/ui/CompactEmptyState.tsx` | **NEW** — inline horizontal empty state component |
| `src/pages/Anchoring.tsx` | Bitcoin + FileSignature icons colored ; Bitcoin section uses `CompactEmptyState` + new Stat grid ; Report Timestamping section restructured ; new `Stat` helper |
| `src/pages/Anchoring.test.tsx` | Assertion updated for new compact stat tile labels |
| `src/pages/AiCompliance.tsx` | ObligationCard gains `iconClass` + `iconBgClass` props ; 6 cards passed per-article semantic colors ; card title uses `text-title-card` |
| `src/pages/Verify.tsx` | Upload icon : 32 → 28 px, gray → `text-icon-info` ; py-16 → py-10 ; title uses `text-title-card` |
| `src/pages/Events.tsx` | Manual h1 → `text-title-page font-bold` |
| `src/pages/EventDetail.tsx` | Manual h1 → `text-title-page font-bold` |
| `src/pages/Reports.tsx` | Manual h1 → `text-title-page font-bold` |
| `src/pages/Reconcile.tsx` | Manual h1 → `text-title-page font-bold` |
| `src/pages/ReconcileResult.tsx` | Manual h1 → `text-title-page font-bold` ; Stat value tile → `text-title-section` |
| `src/pages/ProveEvent.tsx` | Manual h1 → `text-title-page font-bold` |

**1 new component, 15 modified files.**

### `carvetrace-cli`

| File | Change |
|---|---|
| `target/carvetrace` | Uber-jar repackaged so the new SPA bundle ships with the binary (no source changes) |

---

## Tailwind config diff

```diff
 colors: {
   ...
+  // CARVETRACE.UI.COLOR_DENSITY_TYPOGRAPHY — semantic icon tokens.
+  icon: {
+    bitcoin: "#f59e0b",
+    crypto:  "#7c3aed",
+    brand:   "#16a34a",
+    info:    "#3b82f6",
+    archive: "#6366f1",
+    neutral: "#71717a",
+    success: "#16a34a",
+    warning: "#f59e0b",
+    danger:  "#dc2626",
+  },
 },
 letterSpacing: { ... unchanged ... },
+fontSize: {
+  eyebrow:         ["11px", { lineHeight: "14px", letterSpacing: "0.08em" }],
+  caption:         ["12px", { lineHeight: "16px" }],
+  "body-sm":       ["13px", { lineHeight: "20px" }],
+  body:            ["14px", { lineHeight: "22px" }],
+  "body-lg":       ["15px", { lineHeight: "24px" }],
+  "title-card":    ["15px", { lineHeight: "22px", letterSpacing: "-0.01em" }],
+  "title-section": ["18px", { lineHeight: "26px", letterSpacing: "-0.015em" }],
+  "title-page":    ["28px", { lineHeight: "36px", letterSpacing: "-0.025em" }],
+  "title-display": ["32px", { lineHeight: "40px", letterSpacing: "-0.03em" }],
+},
```

---

## Bundle size

| Artefact | Before | After | Δ |
|---|---|---|---|
| `dist/index.html` | 0.58 kB | 0.58 kB | 0 |
| `dist/assets/index-*.css` | 31.89 kB / gzip 5.77 kB | 33.23 kB / gzip 5.99 kB | **+1.34 kB / +0.22 kB gzip** |
| `dist/assets/index-*.js` | 356.15 kB / gzip 109.01 kB | 356.77 kB / gzip 109.19 kB | **+0.62 kB / +0.18 kB gzip** |

CSS delta : **under +5 kB target.** JS delta : **essentially unchanged.**

---

## Test count

| Repo | Before | After |
|---|---|---|
| `carvetrace-ui-web` | 48 passed | 48 passed |

No regressions. One Anchoring test assertion updated to match the
renamed Stat-tile labels in the compacted Bitcoin section.

---

## Anti-patterns avoided

| Anti-pattern | How avoided |
|---|---|
| Rainbow dashboard | Each color is repeated by semantic meaning (info-blue used twice for the two data-related cards ; neutral-zinc used for chrome ; bitcoin-amber reserved for Bitcoin) |
| Saturated brights | All tokens are 500/600 scale (`amber-500`, `violet-600`, `green-600`, `blue-500`, `indigo-500`, `zinc-500`, `red-600`) |
| Color on text | Colored text only on links / hover / amber warning value when pending > 0 |
| Density compression that breaks readability | Line-heights kept generous (eyebrow 14/11 ≈ 1.27 ; body 22/14 ≈ 1.57 ; title-page 36/28 ≈ 1.29) |
| Different fonts for different sections | Inter + JetBrains Mono only ; no new typeface |
| Empty state hidden entirely | EmptyState + CompactEmptyState both keep title + body ; the new compact form is smaller, not invisible |
| Removing the architectural rule | All surfaced data still derives from signed events / reports — only chrome / surfaces changed |
| Adding new features | No new pages, no new routes, no new permissions, no new API endpoints |

---

## Release mechanics — operator approval gate

This work order **does NOT** push, tag, or deploy. To ship :

```bash
( cd /home/othman/projects/carvetrace-ui-web && git add -A && git commit -m "..." && git push )
( cd /home/othman/projects/carvetrace-cli && git add -A && git commit -m "..." && git push )   # repackaged uber-jar
( cd /home/othman/projects/carvetrace      && git add SHIP_UI_COLOR_DENSITY_TYPOGRAPHY.md && git commit -m "..." && git push )
```

(The user authorised `commit and push` for this work order ; the
shell commands above are exactly what runs.)

---

## On screenshots

The work order spec asks for "Before/after screenshots". The sandbox
this work runs in cannot drive a real browser to capture renders. The
visual changes are described verbally throughout this report and are
trivially viewable via :

```bash
cd /home/othman/projects/carvetrace-ui-web && npm run dev   # http://localhost:5173
# OR : run the bundled SPA :
/home/othman/projects/carvetrace-cli/target/carvetrace serve \
    --carve-data /var/lib/carvetrace                          # http://127.0.0.1:8080
```

If a screenshot record is needed for the SHIP archive, the operator
can capture the five pages listed in the work order from either
target after deployment.

---

**VERDICT : UI_COLOR_DENSITY_TYPOGRAPHY_FUNCTIONAL.**
