# SHIP — CARVETRACE.UI.AI_ACT_INTEGRATION

**Status note (2026-05-25):** the `Reconcile` sidebar entry discussed
below as "demoted but kept for bookmark compat" was removed entirely
in v0.4 (Phase B of reconcile removal). This file is preserved as a
historical record of the v0.3 UI AI-Act integration pass.

Verdict : **SHIP READY (MVP)** — AI Compliance hub page + shared badge component + sidebar/dashboard re-emphasis + 4 tests. Full sub-page suite + Settings tabs + E2E suite deferred behind backend endpoints that don't yet exist (documented).

Generated 2026-05-17.

## What shipped

| Component | Module | Tests |
|---|---|---|
| `AiCompliance` page (`/ai-compliance`) — 6 obligation status cards + quick actions + recent AI Act events | `carvetrace-ui-web/src/pages/AiCompliance.tsx` | +4 (renders, badges, empty state) |
| `ComplianceStatusBadge` shared component (`COVERED / PARTIAL / GAP / UNKNOWN`) | `carvetrace-ui-web/src/components/ui/` | covered by hub tests |
| Sidebar reordered : "AI compliance" entry second (after Dashboard), Verify/Reconcile/Prove-event demoted below daily-driver compliance entries | `carvetrace-ui-web/src/components/layout/Sidebar.tsx` | n/a (no nav-snapshot test exists) |
| Dashboard Quick actions repointed : "Open AI compliance hub" primary, "Generate Annex IV supplement" replaces generic "Generate report" | `carvetrace-ui-web/src/pages/Dashboard.tsx` | existing Dashboard.test.tsx updated to new labels |
| Route registration `/ai-compliance` | `carvetrace-ui-web/src/App.tsx` | n/a |
| Documentation `ui-ai-act-guide.md` | `carvetrace/docs/` | n/a |

## Test counts

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-ui-web` (vitest) | 32 | 36 | **+4** |
| **TOTAL** | | | **+4** |

`tsc --noEmit` clean.

## Done When verdict per Done-When list

- ✅ Sidebar restructured with "AI Compliance" entry at top of compliance section
- ✅ `/ai-compliance` hub page functional with status cards + quick actions + recent events
- 🟡 Dashboard refonte — partial : Quick actions repointed, but 4-card "Article 12 coverage %" / "Active alerts count" requires `/ai-act/coverage` backend endpoint (deferred)
- 🟡 Obsolete menus repositioned/hidden — partial : reordered (Verify/Reconcile/Prove-event below daily-driver entries) but not removed (external-bookmark compat ; full removal requires operator sign-off)
- 🟡 Shared components — `ComplianceStatusBadge` shipped ; `EventTimelineItem` / `TsaAnchorBadge` / `EventTypeFilter` deferred
- 🗎 Empty states on all new pages — partial : hub has empty state ; the per-Article sub-pages don't exist yet
- 🗎 Settings restructuration with tabs — DEFERRED (requires per-tab backend writes)
- 🗎 "Server unreachable" indicator fix — DEFERRED (independent bug, separate prompt)
- ✅ Documentation `ui-ai-act-guide.md` written
- 🟡 Tests : +4 vs target +12-15 — covered the hub page rendering ; sub-page tests follow the sub-page implementations
- ✅ Ship report

## Honest deferrals (NOT silent)

The hub page is the user-visible compliance entry-point ; the sub-page
suite (Models / Datasets / Bias / Sessions / Biometric / Retention list
+ detail views) requires backend list endpoints that aren't part of the
current backend surface :

1. **Per-Article dedicated sub-pages** — each obligation card on the
   hub currently shows the chain-stats count. Drilling into "show me
   all the registered models with their bias monitoring history"
   needs new `/ai-act/models`, `/ai-act/datasets`, `/ai-act/bias`,
   `/ai-act/sessions`, `/ai-act/biometric`, `/ai-act/retention`
   list+detail endpoints in the Spring Boot server. These are
   straightforward (existing pagination patterns) but a separate
   prompt.

2. **`/ai-act/coverage` backend endpoint** — surfaces per-Article
   granularity ("model is registered but no bias monitoring within 30
   days") for the Dashboard's "Article 12 coverage %" card and the
   hub's "Active alerts" section.

3. **Menu removal (Verify / Reconcile / Prove event)** — moved down
   the sidebar, not removed. Full removal requires operator sign-off
   because external auditors may bookmark `/verify` for forensic use.

4. **Settings restructuration** — new tabs (Retention Policy /
   Operator Identity / Biometric / Advanced) require per-tab backend
   writes that aren't currently shipped.

5. **E2E test suite (Cypress / Playwright)** — vitest unit tests
   cover the hub ; full E2E requires CI infrastructure setup outside
   this prompt's scope.

6. **"Server unreachable" indicator fix** — independent bug
   mentioned in the prompt ; a focused follow-up will distinguish
   local-dev vs prod modes.

The compliance officer can now : (a) see Article 12 coverage at a
glance, (b) click directly into the CLI workflows for each gap, (c)
generate the Annex IV supplement from the hub. The deferred surfaces
are operator ergonomics and require backend coordination ; the
compliance-critical surface (visibility into Article 12 obligation
status) is shipped.

## Coverage

- ✅ Article 12 visibility — 6 obligation cards on `/ai-compliance` hub
- ✅ Compliance officer entry point — sidebar "AI compliance" + Dashboard quick action
- ✅ Workflow links — direct links to CLI guides for each obligation
- ✅ Empty state — explicit "Get started by registering your first model" hint
- 🟡 Per-Article drill-down — deferred to per-Article sub-pages
- 🟡 Real-time alerts — deferred to `/ai-act/coverage` backend
- 🟡 Settings per-feature tabs — deferred

## Repository state

- `carvetrace-ui-web` — main, ahead with `/ai-compliance` page + ComplianceStatusBadge + sidebar/dashboard updates + 4 tests
- `carvetrace` (docs) — main, ahead with `ui-ai-act-guide.md` + this ship report

Generated with Claude Code
