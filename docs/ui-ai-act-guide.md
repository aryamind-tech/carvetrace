# UI — AI Act Compliance Guide

> Frontend companion to the CarveTrace AI Act vertical. Lives in the
> `carvetrace-ui-web` React app, served by the embedded Spring Boot
> server when you run `carvetrace serve`.

## What this page covers

1. The new `/ai-compliance` hub page
2. Updated sidebar navigation
3. Compliance officer typical workflow
4. What's shipped vs deferred

## The AI Compliance hub (`/ai-compliance`)

The hub answers the three questions a compliance officer asks every
morning :

1. **Where do I stand on each Article 12 obligation ?** — six
   obligation status cards, each labelled with the relevant article
   and a `Covered / Partial / Gap / Unknown` badge.
2. **What's the next action I should take ?** — quick action buttons
   for the most common workflows (generate Annex IV supplement, learn
   how to register a model, configure retention, run an operator audit).
3. **What just happened ?** — a recent-AI-Act-events list, filtered
   to AI Act event types (model registration, dataset reference, bias
   monitoring, sessions, retention, biometric matches).

### Coverage status mapping (v1)

| Card | Article | Status logic |
|---|---|---|
| Model registration | 12.1 + Annex IV §1 | `COVERED` if ≥ 1 `ai.model.registration` event on chain |
| Dataset governance | Annex IV §2 | `COVERED` if ≥ 1 `ai.dataset.reference` event |
| Bias monitoring | Article 15 | `COVERED` if ≥ 1 `ai.bias.monitoring` event |
| Sessions + operator | Article 12.2(a) | `PARTIAL` if ≥ 1 session — per-event operator audit is a backend follow-up |
| Retention enforcement | Article 12.3 | `COVERED` if ≥ 1 `lifecycle.retention.policy.declaration` event |
| Biometric matches | Article 12.2(c) + 12.4 | `COVERED` if ≥ 1 `ai.biometric.match` event, else `UNKNOWN` (biometric is opt-in) |

The status logic uses the existing `/chain/stats` endpoint
(`eventsByType` aggregation). A future iteration will add dedicated
`/ai-act/coverage` endpoints that surface per-Article granularity
(e.g. "model is registered but no associated bias monitoring within
last 30 days").

## Updated sidebar

Sidebar reordered to put compliance-oriented entries first :

| Order | Entry | Purpose |
|---|---|---|
| 1 | Dashboard | System state at a glance |
| 2 | **AI compliance** (new) | Article 12 hub |
| 3 | Events | Generic chain drill-down |
| 4 | Reports | Annex IV supplements + tamper reports |
| 5 | TSA anchoring | RFC 3161 anchor history |
| 6 | Verify | External-file forensic verification (rarely used day-to-day) |
| 7 | Reconcile | Legacy reconcile vs business DB (deprecated for AI Act use cases) |
| 8 | Prove event | Spotlight proof generation (rare forensic deep-dive) |
| 9 | Settings | Configuration |

`Verify`, `Reconcile`, and `Prove event` remain accessible but pushed
below the daily-driver compliance entries. They are not removed (the
prompt's "hide / repositioning" decisions require a separate operator
sign-off because external customers may bookmark these routes).

## Dashboard quick actions

The Dashboard's Quick actions card now leads with **Open AI compliance
hub** (no permission gate — all roles can view their compliance
position). The Annex IV supplement button is renamed from "Generate
report" → "Generate Annex IV supplement" to make the AI Act
relationship explicit.

## Compliance officer workflow

Typical 5-step morning flow :

1. Open Dashboard → see chain integrity, latest anchor, alert count
2. Click **Open AI compliance hub** → see six obligation cards
3. Spot any `Gap` or `Partial` badge → open the relevant CLI guide
   linked in Quick actions
4. Run the recommended CLI command (e.g. `carvetrace operator-audit`)
5. Click **Generate Annex IV supplement** when ready to package
   evidence for the periodic compliance report

## What's shipped vs deferred (honest)

| Surface | Status |
|---|---|
| `/ai-compliance` hub page with 6 obligation cards | ✅ shipped |
| `ComplianceStatusBadge` shared component | ✅ shipped |
| Sidebar reordering to put compliance first | ✅ shipped |
| Dashboard Quick actions repointed at AI compliance hub | ✅ shipped |
| Recent AI Act events filtered list on hub | ✅ shipped (client-side filter on existing /events) |
| Vitest coverage : hub renders, badge states, empty state | ✅ shipped (+4 tests) |
| Dedicated sub-pages : Models / Datasets / Bias monitoring / Sessions / Biometric / Retention | 🗎 DEFERRED — require new backend list endpoints + per-event-type detail views |
| Dashboard refonte with `Article 12 coverage %` + `Active alerts count` cards | 🗎 DEFERRED — requires `/ai-act/coverage` backend endpoint |
| `EventTimelineItem` / `TsaAnchorBadge` / `EventTypeFilter` shared components | 🗎 DEFERRED — `ComplianceStatusBadge` ships now ; the others follow as pages are added |
| `Verify` / `Reconcile` / `Prove event` menu removal | 🗎 DEFERRED — moved down in order, not removed (external bookmark compatibility) |
| Settings restructuration with new tabs (Retention / Operator / Biometric) | 🗎 DEFERRED — requires settings backend writes per tab |
| Cypress / Playwright E2E suite | 🗎 DEFERRED — vitest unit tests cover hub rendering ; full E2E requires CI infrastructure |
| Server unreachable indicator fix | 🗎 DEFERRED — independent bug, separate prompt |

The hub page, the shared badge component, the sidebar / dashboard
re-emphasis are shipped. The remaining UI work is gated either on new
backend endpoints (Article 12 coverage, alerts) or on operator sign-off
for menu-removal compatibility.

## See also

- `ai-act-events.md` — backend event lifecycle context
- `ai-act-annex-iv-supplement.md` — what the "Generate Annex IV supplement" action produces
- `article-12-2a-operator-identification.md` — the operator-audit workflow linked from the hub
- `article-12-2c-12-4-biometric.md` — the biometric audit workflow
- `article-12-3-retention.md` — the retention configuration workflow
