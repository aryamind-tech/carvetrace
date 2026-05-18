# Compliance Officer Workflow

> CarveTrace is optimised for three moments in a compliance officer's
> calendar. Every UI surface in v0.3 maps to one of them.

## Moment 1 — Monthly compliance routine

**Scenario** : End-of-month compliance review. Officer needs to
produce a signed Annex IV-style report covering the previous month
+ confirm chain integrity + spot-check any tamper events.

**Workflow** :

1. Open Dashboard → see chain integrity status (green if OK)
2. Click **"Open AI compliance hub"** in Quick actions
3. On the hub, scan the 6 obligation cards :
   - Each card shows the latest signed event of that obligation type
   - Green ✓ badge = obligation has events on chain
   - Red ✗ badge = no events for this obligation in the chain
4. Click **"Run Article 12 audit"** in Quick actions
5. Configure : default range "last 30 days", articles "all", format PDF
6. Click **Run audit**
7. See per-article verdicts (mechanism + sample evidence hashes + recommendations)
8. **Download signed report** → PDF lands locally
9. Verify offline : `carvetrace verify article-12-coverage.pb`
10. Submit to internal compliance archive

**Time** : ~5 minutes for the routine, ~30 seconds for the audit run.

**UI surfaces involved** : Dashboard → AI Compliance hub → Article 12
audit page → (download).

## Moment 2 — Regulator inquiry on a specific AI decision

**Scenario** : EU regulator asks "show me the cryptographic proof
that AI inference *X* happened on *date Y* with model *Z*".

**Workflow** :

1. Officer obtains the inference event hash from the regulator's
   inquiry (or looks it up via /events search)
2. Open `/events/<event_hash>` (Event Detail page)
3. The **Cryptographic proof** section shows :
   - Event hash + parent hash + next hash (chain context)
   - Producer key fingerprint + signature
   - Chain position : ✓ Valid
   - Temporal anchoring : "This event existed between *pre_anchor*
     and *post_anchor* per RFC 3161 timestamps"
4. Click **"Generate spotlight proof"** in Actions
5. Spotlight proof PDF lands locally — contains the event +
   inclusion path + bracketing TSA anchors + signed by producer
6. Hand the PDF to the regulator
7. Regulator runs `carvetrace verify spotlight.pdf` offline (or
   uses the Python / WASM verifier) — gets a deterministic verdict
   without trusting CarveTrace at all

**Time** : ~2 minutes from inquiry to PDF hand-off.

**UI surfaces involved** : Event detail page (`/events/<hash>`) →
Spotlight proof generation.

## Moment 3 — Multi-report retrieval for a quarter

**Scenario** : Internal legal asks "give me every report we generated
in Q1 — Annex IV supplements, Article 12 audits, retention proofs,
tamper reports".

**Workflow** :

1. Open `/reports/history`
2. Set date range : "From 2026-01-01 / Until 2026-03-31"
3. Optionally filter by format (PDF / HTML / MD / JSON)
4. Table shows every report tracked
5. For each row, click row → detail slide-over → **Download**
6. Or bulk-select + future "Download all as ZIP" (v0.3.1 follow-up)
7. Each downloaded report is independently verifiable :
   `for f in *.pdf *.pb ; do carvetrace verify "$f" ; done`

**Time** : ~3 minutes for ~10 reports.

**UI surfaces involved** : Reports history page (`/reports/history`).

## What the v0.3 UI explicitly does NOT do

- **Live recommendations / "morning briefing"** — would violate the
  architectural rule (no signed artefact backing). Compliance officer
  runs an audit when they want a verdict.
- **Auto-generated reports on a schedule** — operators wire a cron
  / scheduler outside CarveTrace ; the auto-emission helper is in the
  Spring boot starter for tamper reports specifically.
- **In-app notifications** — alerts live in operator's existing
  monitoring stack (Prometheus / Grafana / Slack). CarveTrace exposes
  Micrometer metrics ; integration is operator-side.

## See also

- `ui-architecture.md` — the permanent rule the workflow respects
- `ui-ai-act-guide.md` — earlier guide, complemented by this one
- `cli-reference.md` — the CLI commands invoked under each workflow
- `verifier-guide.md` — the offline verifier each moment ends in
