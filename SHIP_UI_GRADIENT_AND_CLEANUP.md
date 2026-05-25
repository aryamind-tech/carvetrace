# SHIP — CARVETRACE.UI.GRADIENT_AND_CLEANUP

**Status note (2026-05-25):** the Reconcile sidebar entry / route /
page discussed below was deleted entirely in v0.4 (Phase B of reconcile
removal). The "CLI-only forensic paths" framing applied to reconcile
is moot — there is no reconcile CLI either. This file is preserved as
a historical record of the v0.3 UI gradient + cleanup pass.

**Verdict :** `UI_GRADIENT_AND_CLEANUP_FUNCTIONAL`

Two specific UI improvements landed in one cut :

1. Sidebar trimmed to v0.3 strategic narrative (Verify becomes an AI Act compliance tool, Reconcile + Prove event become CLI-only forensic paths).
2. Subtle radial-mesh + per-card vertical gradients applied across the app — depth without gimmicks, brand-green tints only, static.

Bonus : gap-badge palette retuned to match the requested amber-50 surface.

## Honest screenshot caveat

**I run headless ; I cannot produce browser screenshots.** What I CAN show is :

- Verbatim Tailwind config diff (below).
- Component change list with file:line refs.
- Bundle size delta vs prior cut.
- Markers grep on the built bundle proving the gradient utilities and the sidebar cleanup made it through.

For the visual before/after, kill the stale `carvetrace serve` and relaunch the new launcher (commands at the bottom of this report), then take side-by-side screenshots from the browser yourself. The change is intentionally subtle ; Datadog / Linear / Vercel style — visible if you look, invisible if you don't.

## Sidebar — before / after

| Group | Before | After |
|---|---|---|
| Overview | Dashboard, AI compliance | unchanged |
| Evidence | Events, Reports, Reports history | unchanged |
| Infrastructure | TSA anchoring | unchanged |
| **Admin** | **Verify, Reconcile, Prove event, Settings** | **Settings only** |

The `/verify`, `/reconcile`, `/prove-event` routes remain reachable by direct URL ; the SPA still serves the pages. Only the sidebar entries are gone.

`Verify` reappears as a Quick Action card on `/ai-compliance` :

```tsx
<Link to="/verify" className="btn-ghost">
  <FileSearch size={14} className="-ml-0.5" aria-hidden />
  Verify external file
</Link>
```

## Tailwind config diff

```diff
       boxShadow: { ...existing card-default / card-hover / card-elevated... },
+      backgroundImage: {
+        "app-bg": `
+          radial-gradient(at 0% 0%, rgba(16, 185, 129, 0.04) 0px, transparent 50%),
+          radial-gradient(at 100% 0%, rgba(34, 197, 94, 0.03) 0px, transparent 50%),
+          radial-gradient(at 50% 100%, rgba(132, 204, 22, 0.02) 0px, transparent 50%),
+          linear-gradient(135deg, #fafafa 0%, #f4f4f5 50%, #fafafa 100%)
+        `,
+        "card-default": "linear-gradient(180deg, #ffffff 0%, #fafafa 100%)",
+        "card-elevated":
+          "linear-gradient(180deg, #ffffff 0%, rgba(250, 250, 250, 0.5) 100%)",
+      },
```

Plus the gap-badge token retune :

```diff
-          "gap-bg": "#fef3c7",     // amber-100
+          "gap-bg": "#fffbeb",     // amber-50 — matches GRADIENT_AND_CLEANUP spec
```

All three values use the brand emerald family (`16, 185, 129` = emerald-500, `34, 197, 94` = green-500, `132, 204, 22` = lime-500) at opacities 0.04 / 0.03 / 0.02 — barely-visible tint, no gimmick.

Grep on the built CSS confirms emission :

```
radial-gradient(at 0% 0%,rgba(16,185,129,.04)
radial-gradient(at 100% 0%,rgba(34,197,94,.03)
radial-gradient(at 50% 100%,rgba(132,204,22,.02)
```

## Component changes

| File | Change | Lines touched |
|---|---|---|
| `src/components/layout/Sidebar.tsx` | drop Verify / Reconcile / Prove event entries from Admin group ; drop `FileCheck` / `GitCompare` / `Search` icon imports ; aside bg swapped from `bg-surface-raised` to `bg-gradient-to-b from-white to-zinc-50/80` ; active NavLink bg swapped from `bg-brand-50` to `bg-gradient-to-r from-brand-50 to-brand-50/60` ; minor `text-text-secondary` → `text-ink-secondary` token correction picked up while editing | ~12 lines |
| `src/pages/AiCompliance.tsx` | add `FileSearch` icon import ; append "Verify external file" `Link` to Quick actions Card | ~6 lines |
| `src/components/layout/AppLayout.tsx` | `<main>` bg : `bg-slate-50` → `bg-app-bg` | 1 line |
| `src/styles/globals.css` | `.card` bg : `bg-surface-raised` → `bg-card-default` + add `transition-shadow duration-200` ; `.card-elevated` same swap to `bg-card-elevated` ; border tightened on `.card` to `border-edge-subtle/80` | 8 lines |
| `tailwind.config.js` | new `backgroundImage` extension ; retuned `semantic.gap-bg` to `#fffbeb` | 13 lines |

The `Card.tsx` React component itself was NOT touched — variants (`default` / `elevated` / `interactive`) dispatch to the existing `.card` / `.card-elevated` / `.card-interactive` classes, which now carry the new gradients. Zero per-page edits ; status cards on the AI Compliance hub get their elevated treatment via the `variant="elevated"` pass-through that the previous Premium Polish work already wired.

## Bundle size delta (CSS + JS)

| Asset | Before | After | Δ |
|---|---|---|---|
| `dist/assets/*.css` | 31,559 B | 32,520 B | **+961 B** (~+0.94 KB) |
| `dist/assets/*.js` | 355,544 B | 354,850 B | **−694 B** (icon imports for Reconcile/Verify/Prove dropped, FileSearch added) |
| `dist/index.html` | 0.58 KB | 0.58 KB | 0 |
| **Net** | — | — | **~+0.27 KB total** |

The work order's ceiling was **+30 KB CSS**. Landed at **+0.94 KB CSS** — well under, and offset by a small JS shrink.

## Build artefacts

```
dist/assets/index-BwmpPC34.css   32.52 kB │ gzip:   5.81 kB
dist/assets/index-Ddoj78st.js   354.85 kB │ gzip: 108.43 kB
target/carvetrace                149.7 MB  (launcher, built 22:11 UTC+1)
```

Launcher embeds the fresh assets — verified by `unzip -p target/carvetrace static/index.html` showing `assets/index-Ddoj78st.js` + `assets/index-BwmpPC34.css`.

## Smoke-test markers in the built bundle

```
$ grep -oE "bg-app-bg|radial-gradient" dist/assets/index-BwmpPC34.css | sort -u
bg-app-bg
radial-gradient

$ grep -oE "label:\"Reconcile\"|label:\"Prove event\"" dist/assets/index-Ddoj78st.js
(empty — sidebar NAV entries gone)

$ grep -oE "Verify external file" dist/assets/index-Ddoj78st.js
Verify external file
Verify external file
```

The single residual `label:"Verify"` match in the JS bundle is the breadcrumb on the Verify page itself (`{label:"Home",href:"/"},{label:"Verify"}`) — page-internal, not the sidebar.

## Honest gaps / scope respected

- **No screenshots** — see caveat above ; verification is operator-side.
- **No mobile-responsive testing** — the changes only touch background / shadow / border tokens, no flex/grid/sizing utilities ; no regression expected. Pre-existing fixed-width sidebar behaviour unchanged.
- **No new routes added** — Reconcile and Prove event routes remain unchanged ; URL-direct still works.
- **Dark mode** unchanged — `dark:bg-slate-950` fallback on `<main>` preserved.
- **No animation on the background** — radial gradients are static, no `animate-*` utility applied.
- **No new dependencies** — `FileSearch` is from `lucide-react` (already on the classpath).

## Operator action (to actually see the changes)

```bash
kill $(pgrep -f "carvetrace serve")       # stop the stale 03:47-era JVM
./target/carvetrace serve --carve-data /var/lib/carvetrace
```

Then open `http://localhost:8080`. Sidebar should show **only** Settings under Admin. AI Compliance hub Quick actions should list **four** links, the last being "Verify external file" with the FileSearch icon. The app background should have a faint emerald-tinged mesh — visible if you scroll between cards, invisible against any card. Cards should have a barely-perceptible top-to-bottom gradient ; status cards on the hub have the elevated `rounded-xl` treatment with stronger shadow.

If any of the above is not visible, hard-refresh : DevTools → Network → Disable cache + reload.

## Out of scope (deliberate)

- No restructuring of the Settings page (a separate "Verify external file" Settings sub-page would be Option A from the work order ; we picked Option B — Quick Action on AI Compliance hub — for the tighter narrative).
- No dark-mode tuning of the new gradients (the work order didn't ask).
- No changes to PDF / HTML report renderers (gradients are app-shell-only ; rendered artefacts stay flat for printability).

---

**`UI_GRADIENT_AND_CLEANUP_FUNCTIONAL` — closed.**
