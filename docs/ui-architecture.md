# UI Architecture — Permanent Rules

## Core principle

> **Every info displayed in the UI must be attributable to a signed
> event in the chain or to a signed report. If an info cannot be
> projected into a portable report, it must not be displayed.**

This rule is permanent. It applies to every new UI surface CarveTrace
ships from v0.3 forward.

## Concrete consequences

| Allowed | Forbidden |
|---|---|
| "Latest model registered : *event hash abc…*" — links to `/events/<hash>` | "Models active : 42" — live count with no per-model artefact reference |
| "Latest Article 12 audit verdict : COVERED 7/7" — links to `Article12CoverageReport.canonical_hash` | "Article 12 coverage : 87%" — live calculation that never lands in a signed report |
| "3 TamperReports active" — list links to each `TamperReport.canonical_hash` | "3 alerts" — alert count with no backing artefact, vanishes if the user refreshes |
| "Last anchor : *ExternalTimeAnchor* at *timestamp*" — points at the chain event | "Anchoring is healthy" — opinion with no signed evidence |
| "Last retention policy : *RetentionPolicyDeclaration* on *date*" | "Retention is enforced" — claim with no underlying RetentionEnforcement event |

## Why the rule

The compliance pitch hinges on **don't trust, verify**. A regulator
auditing CarveTrace will :

1. Look at the UI
2. Find a number / status / claim
3. Ask : "show me the cryptographic artefact that proves it"

If the UI claim has no signed-artefact backing, the answer is
embarrassing : "it's just a UI computation". The artefact itself is
what the regulator trusts ; the UI is just a presentation layer.

Every UI claim must therefore be **projectable into the same
artefact** : if I print out the UI and hand it to the regulator,
every number / verdict / status on the printed page must have a
corresponding line in some signed report that the regulator can
re-verify.

## Application checklist (for every new page / card)

When adding a UI surface, walk through :

1. **What info am I showing ?** (number, status, list, badge)
2. **Where does the info come from ?** (computed in UI vs read from a signed artefact)
3. **If a regulator points at this and asks "prove it", what cryptographic artefact do I hand them ?**
4. **If the answer is "I don't have one", either :**
   - Find an existing signed artefact that proves it, OR
   - Add a new signed event/report that proves it, OR
   - Delete the UI claim.

## Examples from the v0.3 UI refonte (Phase 7 + 8)

### Deleted (violated the rule)

- ❌ Dashboard card "Producer / Shard / Sequence / Head / Size" — pure
  tech info with zero compliance value ; moved to Settings → System info
- ❌ AI Compliance hub computed "Article 12 coverage : 87%" — replaced
  with "Latest Article 12 audit verdict" linking to the signed report
- ❌ "Active alerts : 3" with no per-alert artefact — replaced with
  "Active TamperReports : X" listing each signed report

### Kept / reworked (compliant)

- ✅ Dashboard "Chain head" → points at latest event detail (`/events/<hash>`)
- ✅ Dashboard "Latest TSA anchor" → points at the ExternalTimeAnchor event
- ✅ AI Compliance hub obligation cards → each links to the latest
  event of the relevant type (ModelRegistration / DatasetReference / etc.)
- ✅ "Latest Article 12 audit" card → points at the signed
  Article12CoverageReport from F3
- ✅ Recent AI Act events list → each entry links to `/events/<hash>`

## Boundary cases

- **Spinner / loading states** : not a claim, allowed
- **Form inputs** : not a claim, allowed
- **Onboarding empty states** ("No models registered yet — register
  your first") : not a claim, instructional ; allowed
- **Counts displayed alongside list links** ("42 events of type X" with
  a link to filter `/events?type=X`) : allowed — the count is a
  derived view, but the underlying events are individually signed

## See also

- `compliance-officer-workflow.md` — the 3 moments the UI optimises for
- `feature-event-detail.md` — F1 reference
- `feature-report-history.md` — F2 reference
- `feature-article-12-audit.md` — F3 reference
- `what-carvetrace-proves.md` — overall threat model
