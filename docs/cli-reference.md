# CarveTrace CLI Reference (v0.4 AI Evidence Platform)

> Quick reference for the operator + compliance officer CLI.

## v0.4 verb map (RICH_REPORTS Phase 5)

| v0.4 primary verb | Deprecated aliases (WARN + Sunset 2027-01-01) | What it produces |
|---|---|---|
| `coverage-report` | `article-12-coverage` | Signed `AiEvidenceCoverageReport` — AI Act Article 12 evidence coverage with rich layers ([docs](reports/coverage-report.md)) |
| `decision-audit-report` | `ai-act-report`, `annex-iv-supplement` | Signed `AiDecisionAuditReport` — Annex IV audit-trail SECTION ([docs](reports/decision-audit-report.md)) |
| `reconcile-report` | `report` | Signed `CanonicalReport` — v0.3-era reconcile / tampering audit |

**Smart-error on verb confusion** : `coverage-report` detects when you
pass a reconcile-specific flag (`--source-name`, `--tsa-anchors-dir`,
`--tsa-provider-url`, `--opentimestamps`, `--opentimestamps-calendar`,
`--allow-no-tsa`, `--event-type-registry`) and emits a helpful redirect
to `reconcile-report` instead of silently producing the wrong shape of
report.

## v0.4 rich-report flags (both report commands)

| Flag | Default | Notes |
|---|---|---|
| `--privacy-mode` | `internal` | `internal` \| `auditor` \| `regulator` \| `public` — see [`privacy-modes.md`](reports/privacy-modes.md) |
| `--sample-size` | `20` | representative sample size for the decoded-decisions section |
| `--sampling-strategy` | `most_recent` | `most_recent` \| `stratified` \| `seeded_random` — see [`sampling-strategies.md`](reports/sampling-strategies.md) |
| `--format` | `pdf` | `pdf` \| `html` \| `markdown` \| `json` \| `xml` \| `proto` |
| `--tsa-anchor-store-dir` | optional | RocksDB-backed TSA anchor store (TSA_CADENCE Phase 00). Required for non-empty `tsa_coverage` section ; omitted from rendered output when not provided (honest skip — never displayed as misleading 0% on a chain with real anchors). |

## Quickstart — 5 commands

```bash
# 1. Start the Web UI (Spring Boot embedded server)
carvetrace serve

# 2. Register a new AI model going to production
carvetrace ai-act model-register \
    --carve-data /var/lib/carvetrace/payments \
    --signing-key /etc/carvetrace/keys/producer.pem \
    --model-id credit-scoring-v3 \
    --version 3.0.1 \
    --version-hash a3f5...

# 3. Generate an Annex IV Audit Trail Supplement (monthly compliance report)
carvetrace ai-act ai-act-report \
    --carve-data /var/lib/carvetrace/payments \
    --signing-key /etc/carvetrace/keys/producer.pem \
    --range 2026-04-01..2026-04-30 \
    --output /tmp/annex-iv-2026-04.pdf

# 4. Audit Article 12 obligations
carvetrace ai-act audit --article all \
    --session-started session-started.pb \
    --session-ended session-ended.pb \
    --biometric-event match.pb

# 5. Verify chain integrity
carvetrace integrity check --carve-data /var/lib/carvetrace/payments
```

## Command groups (v1)

CarveTrace exposes a flat top-level command list **plus** a logical
`ai-act` group that consolidates the AI Act subset. Every AI Act
sub-command is reachable two ways for transition convenience :

| Top-level alias (backward compat) | Grouped form (preferred) |
|---|---|
| `carvetrace model-register` | `carvetrace ai-act model-register` |
| `carvetrace dataset-reference` | `carvetrace ai-act dataset-reference` |
| `carvetrace bias-attest` | `carvetrace ai-act bias-attest` |
| `carvetrace operator-audit` | `carvetrace ai-act operator-audit` |
| `carvetrace biometric-audit` | `carvetrace ai-act biometric-audit` |
| `carvetrace ai-act-report` | `carvetrace ai-act ai-act-report` |
| — (new) | `carvetrace ai-act audit` (unified dispatcher) |

The flat top-level list also contains the non-AI-Act commands —
`integrity`, `anchor`, `report`, `verify`, `reconcile`, `outbox`,
`tamper-report`, `retention`, `spotlight`, etc. These are not yet
reorganised into `chain` / `ops` groups (deferred — see below).

## Unified audit dispatcher (`ai-act audit`)

```bash
carvetrace ai-act audit [--article all|12.2a|12.4] \
    [--session-started <pb> --session-ended <pb>] \
    [--biometric-event <pb>] \
    [--permissive]
```

| `--article` | What it audits | Required inputs |
|---|---|---|
| `12.2a` | Operator identification (5-item Article122aAudit) | `--session-started` + `--session-ended` |
| `12.4` | Biometric match (6-item Article124Audit) | `--biometric-event` |
| `all` (default) | Whatever inputs are supplied — runs each applicable audit | at least one of the above |

Exit codes : `0` all PASS, `1` no audit ran (missing inputs), `2` at
least one audit failed.

## Compliance officer workflows

### Monthly Annex IV supplement

```bash
# 1. Generate the supplement covering last month
carvetrace ai-act ai-act-report \
    --carve-data $CARVE_DATA \
    --signing-key $SIGNING_KEY \
    --range $(date -d "last month" +%Y-%m-01)..$(date -d "this month" +%Y-%m-01) \
    --output /tmp/annex-iv-supplement.pdf

# 2. Hand to legal / external auditor.
```

### Spot-audit Article 12.4 biometric event

```bash
# Pull the BiometricMatchEvent from the chain (placeholder ; the
# carvetrace chain-export command is deferred to a separate prompt).
carvetrace biometric-audit --event /path/to/event.pb
```

### Spot-audit Article 12.2(a) operator session

```bash
carvetrace operator-audit \
    --started /path/to/session-started.pb \
    --ended   /path/to/session-ended.pb
```

## What's shipped vs deferred (honest)

| Surface | Status |
|---|---|
| `carvetrace ai-act` group command with 7 sub-commands | ✅ shipped |
| `carvetrace ai-act audit` unified dispatcher (12.2(a) + 12.4) | ✅ shipped |
| `carvetrace biometric-audit` standalone subcommand | ✅ shipped |
| Backward-compat top-level aliases (all old names continue to work) | ✅ shipped |
| `--help` text with `<h2>Examples</h2>` blocks | ✅ shipped on `ai-act` group + `ai-act audit` + `biometric-audit` |
| 6 new CLI tests covering grouping + dispatcher + standalone | ✅ shipped |
| `cli-reference.md` documentation | ✅ shipped |
| Fully nested groups `chain` / `ops` / `retention` / `biometric` / `session` (rest of Phase 1 hierarchy) | 🗎 DEFERRED — requires Picocli SPI restructure beyond aliasing. Current SPI returns a single picocli object ; nesting `chain integrity check` requires SPI to expose group commands. Follow-up structural work. |
| Unified audit for Articles 12.1 / 12.2(b)(c)(d) / 12.3 | 🗎 DEFERRED — requires chain-walking versions of the existing audit primitives (audit a range, not a single event). Lives in the same `AiActAuditCommand` plumbing once chain walkers are wired. |
| Wizard interactive mode (`carvetrace wizard`) | 🗎 DEFERRED — bonus UX, separate prompt. |
| Session emission commands (`carvetrace session start/end/handover`) | 🗎 DEFERRED — same status as Prompt 08. |
| Flag-name standardisation across all commands (`--range`, `--format`, etc.) | 🗎 DEFERRED — would touch ~17 commands ; backward-compat aliases needed for each. |

The unified group + the dispatcher + the backward-compat aliases are
the compliance-officer-critical surfaces. The full nested hierarchy +
Phase 1 grouping is a separate structural refactor.

## See also

- `ai-act-events.md` — backend event lifecycle
- `ai-act-annex-iv-supplement.md` — what `ai-act-report` produces
- `article-12-2a-operator-identification.md` — operator-audit workflow
- `article-12-2c-12-4-biometric.md` — biometric-audit workflow
- `article-12-3-retention.md` — retention workflow
- `ui-ai-act-guide.md` — frontend hub at `/ai-compliance`
