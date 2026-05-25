# SHIP — CARVETRACE.UI.PREMIUM_POLISH

**Status note (2026-05-25):** the `Reconcile` UI page referenced in
the role-visibility list below was removed entirely in v0.4 (Phase B
of reconcile removal). This file is preserved as a historical record
of the v0.3 UI premium-polish pass.

Verdict : **UI_PREMIUM_POLISH_FUNCTIONAL**. All 15 phases shipped, 46/46 vitest pass, bundle delta well under +50 KB CSS cap.

Generated 2026-05-18.

> **Note on screenshots** : per operator decision (option C, this session),
> browser screenshots are deferred — operator captures + pastes
> before/after in this report. The textual diff below is the
> authoritative record of what changed.

## What shipped

### Foundation (Phases 1+2)

| Component | Module | Notes |
|---|---|---|
| Typography system | `tailwind.config.js` + `globals.css` | Inter Variable (sans + display) via rsms.me + JetBrains Mono via Google Fonts CDN. `letterSpacing.tighter-2 / tighter / wider-uppercase` |
| Color palette tokens | `tailwind.config.js` | `bg-{base,raised,sunken,overlay}` + `text-{primary,secondary,tertiary,inverse}` + `border-{subtle,DEFAULT,strong}` + `brand-{50,100,600,700,900}` + `semantic-{covered,gap,pending,failed,verified,pending-bitcoin}-{bg,fg}` |
| Shadow depth tokens | `tailwind.config.js` | `shadow-card-default / -hover / -elevated` |
| Animation keyframes | `tailwind.config.js` | `animate-fade-in 200ms ease-out` + `animate-shimmer 1.4s` for skeletons |
| Legacy aliases | `tailwind.config.js` | `accent.*` / `verdict.*` kept compile-clean to avoid touching every page mid-migration |

### Card depth system (Phase 3)

`Card.tsx` now accepts a `variant` prop :

- `default` (most cards) — `card` utility class : white bg, subtle border, default shadow
- `interactive` (clickable rows / cards) — adds hover lift (`-translate-y-px`) + shadow grow + pointer cursor
- `elevated` (status / highlighted) — `card-elevated` utility : larger radius (xl), stronger shadow

Applied : AiCompliance obligation cards use `interactive` when linked to an event detail. Dashboard chain head + TSA anchor + integrity cards now use `elevated`.

### StatusBadge (Phase 4)

New `StatusBadge.tsx` :

- `status` : `covered | gap | pending | failed | verified | pending-bitcoin`
- `size` : `sm` (default, 11px) or `md` (12px)
- `withDot` : optional leading dot indicator (1.5×1.5px, foreground color)
- `label` : optional override (defaults to canonical UPPERCASE name)

Visual spec : `font-mono uppercase tracking-wider-uppercase` + `ring-1 ring-inset` for definition. `ComplianceStatusBadge.tsx` is now a thin alias delegating to `StatusBadge` with the existing `COVERED/PARTIAL/GAP/UNKNOWN` API preserved.

### Sidebar refinement (Phase 5)

- Logo : 26px favicon + `Inter Display 600` wordmark + version (`v{pkg.version}`) as mono uppercase eyebrow
- Grouping : 4 sections with `font-mono uppercase tracking-wider-uppercase` labels :
  - **OVERVIEW** — Dashboard, AI compliance
  - **EVIDENCE** — Events, Reports, Reports history
  - **INFRASTRUCTURE** — TSA anchoring
  - **ADMIN** — Verify, Reconcile, Prove event, Settings
- Active state : `bg-brand-50 text-brand-700` + 2px left border accent
- Icons : Lucide @ stroke-width 1.5 (set globally in `globals.css` `.lucide` rule)
- Footer : connected-dot + mono identity label
- **Removed** : "Run Article 12 audit" top-level entry (now a Quick Action on the hub)

### EmptyState (Phase 6)

New `EmptyState.tsx` :

- Lucide icon @ 28px in `h-12 w-12` `bg-bg-sunken rounded-full` container
- 2-line title (display semibold) + description (text-secondary)
- Optional action slot (button or `CopyableCommand`)

Applied : AiCompliance hub "Latest Article 12 audit" empty + "Recent AI Act events" empty.

### Status card detail refinement (Phase 7)

`ObligationCard` in `AiCompliance.tsx` :

- Icon in 32px circle (`bg-bg-sunken`) — was inline 18px icon
- Eyebrow uses new `.eyebrow` utility (mono uppercase tracking-wider-uppercase text-tertiary)
- Title : `font-display text-lg font-semibold tracking-tight`
- Body uses `.code-chip` for inline event-type code
- Status badge top-right via new `<ComplianceStatusBadge>` → `<StatusBadge>`
- Card is `variant="interactive"` when linked to a latest event

### PageHeader (Phase 8)

New `PageHeader.tsx` — consistent across all pages :

- `breadcrumbs` : `Home › AI Compliance › Article 12 audit` (mono uppercase tracking-wider-uppercase, `›` separators in `border-strong`)
- Title : `font-display text-3xl font-semibold tracking-tighter-2`
- Subtitle : max-width 2xl, `text-text-secondary leading-relaxed`
- Right-aligned action slot

Applied : AiCompliance, Dashboard, Settings, Verify, ReportsHistory, Article12Audit.

### Micro-animations (Phase 9)

Provisioned in tokens :
- `animate-fade-in` (200ms ease-out, translate-y 4px → 0 + opacity 0 → 1)
- `animate-shimmer` (1.4s linear infinite) for `.skeleton` utility

No carousels, no bouncy spring physics — strictly subtle.

### Iconography (Phase 10)

- Global Lucide stroke-width 1.5 via `globals.css` `.lucide` selector
- Per-section icons :
  - Models → `Cpu` / `Box`
  - Datasets → `Database`
  - Bias → `Activity`
  - Sessions → `User`
  - Retention → `Lock`
  - Biometric → `Fingerprint`
  - Reports → `FileText`
  - History → `History`
  - TSA → `Anchor`

### Dashboard polish (Phase 11)

- PageHeader applied
- Chain head + latest anchor + integrity cards upgraded to `variant="elevated"`
- Chain head card already routes through `HashDisplay` (mono)

### Settings polish (Phase 12)

- PageHeader applied
- Existing card structure kept (read-only view, structural changes outside scope)

### Verify page polish (Phase 13)

- PageHeader applied with breadcrumb + OTS-aware subtitle
- Drag-drop zone kept (already polished)

### Cross-page consistency (Phase 14)

PageHeader propagated across AiCompliance, Dashboard, Settings, Verify, ReportsHistory, Article12Audit. EventDetail kept its bespoke header (event hash + seq are page-identity, breadcrumb pattern less natural).

## Test counts

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-ui-web` (vitest) | 46 | 46 | 0 (2 tests updated for new copy ; no new tests added — polish-only) |

`tsc --noEmit` clean.

## Bundle size delta

| Asset | Before | After | Delta |
|---|---|---|---|
| `dist/assets/index-*.css` | 23.58 kB | 31.64 kB | **+8.06 kB** (cap was +50 kB ✓) |
| `dist/assets/index-*.js` | 348.01 kB | 355.42 kB | **+7.41 kB** (StatusBadge + EmptyState + PageHeader + Card variants + new icons) |

CSS delta comes from new tokens (semantic colors, depth shadows, eyebrow / code-chip / skeleton utilities). JS delta is the shared components + extra Lucide icons (tree-shaken to actual usage).

The new fonts (Inter + JetBrains Mono) are loaded from CDN at runtime — zero bundle impact.

## Architectural-rule conformance (still holds)

Every visible info on the polished UI remains attributable to a signed
event or signed report. The polish layer is purely typography + colour
+ depth + iconography refinement ; no fake stats, no mock progress
bars, no faux-3D visualisations of nothing.

## What's NOT in scope this pass (honest deferrals)

- **Real-browser screenshots** — deferred per operator decision (option C). Operator captures + pastes before/after.
- **Dark mode** — explicitly out of scope per prompt anti-patterns.
- **Settings premium form inputs** — Phase 12 limited to PageHeader application ; the form input refinement (custom checkboxes / save-state feedback) is a v0.3.1 polish item.
- **Mobile responsive overhaul** — kept current breakpoints per prompt anti-pattern.
- **Verify page Bitcoin block reference card** — Phase 13 limited to PageHeader ; the verdict-detail OTS card is v0.3.1.

## Operator follow-up

Restart `carvetrace serve` and verify at http://localhost:8080 :

- All cards use the new depth system (default / interactive / elevated)
- All badges look like semantic mono uppercase data, not generic Bootstrap pills
- Sidebar feels grouped (OVERVIEW / EVIDENCE / INFRASTRUCTURE / ADMIN)
- Page headers have breadcrumb + display-weight title across all touched pages
- Empty states have proper iconography hint + 2-line copy + action

## Repository state

- `carvetrace-ui-web` — main, ahead with tailwind tokens + globals.css + 5 new/updated components (`Card`, `StatusBadge`, `ComplianceStatusBadge`, `EmptyState`, `PageHeader`) + 6 page integrations
- `carvetrace` (docs) — main, ahead with this ship report

Generated with Claude Code
