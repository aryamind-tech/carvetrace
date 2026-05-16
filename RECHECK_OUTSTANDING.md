# RECHECK — silent scope reductions + outstanding items

This is an honest audit of every shipping report in the tamper-protection
series cross-referenced against the actual codebase. Each row in the
"Work-order phases" table for every prompt is checked. Format :

* **DONE** : in codebase, tested, shipped.
* **DONE WITH GAPS** : partially in codebase ; the gap is documented in
  the corresponding shipping report.
* **DEFERRED (named)** : explicit deferral in the shipping report.
* **SILENT REDUCTION** : NOT in the codebase, NOT explicit in the
  shipping report. **These are the items the user is asking me to surface.**

## Test surface at recheck

| Module | Tests | Skipped |
|---|---|---|
| `carvetrace-protocol` | 185 | 0 |
| `carvetrace-verify` | 260 | 0 |
| `carvetrace-sdk-java-pro` | 269 | 0 |
| `carvetrace-sdk-spring-boot-starter` | 98 | 6 (pre-existing) |
| `carvetrace-cli` | 257 | 1 (pre-existing) |
| `carvetrace-ui-web` | 32 | 0 |
| `carvetrace-verify-wasm` | 43 (across 6 test binaries) | 0 |
| **Total** | **~1144** | **7** |

Everything green at recheck. No regression introduced.

## Prompt 1 — SELFVERIFY.WIRE (v0.2.4)

Work order had 10 phases.

| Phase | Status | Notes |
|---|---|---|
| 1 — `ChainIntegrityChecker` orchestrator | DONE | starter `b0848e7` + earlier commits |
| 2 — `ChainIntegrityScheduler` | DONE | including fail-fast-on-divergence |
| 3 — `CarveIntegrityAutoConfiguration` | DONE | autoconfig.imports updated |
| 4 — CLI `carvetrace integrity check` | DONE | + json output + --exit-on-divergence |
| 5 — REST endpoint + audit logging | DONE | `IntegrityController` |
| 6 — Web UI Dashboard card | DONE | "Run check now" button RBAC-gated |
| 7 — Docs | DONE | `docs/integrity-checking.md` + `what-carvetrace-proves.md` |
| 8 — Tests target +30-40, actual +24 | **DONE WITH GAPS** | gap documented in `SHIP_SELFVERIFY_WIRE.md`. Below target but covers every wired surface. |
| 9 — Smoke matrix (8 scenarios) | **DEFERRED (named)** | "operator runs" — explicit in ship report |
| 10 — Shipping report | DONE | `SHIP_SELFVERIFY_WIRE.md` |

**Silent reductions** : none found. Incremental persistence was deferred and explicitly closed by DEFERRALS.COMPLETE deferral B.

## Prompt 3 — MULTIPARTY.VERIFY.WIRE (v0.2.6)

Work order had 10 phases.

| Phase | Status | Notes |
|---|---|---|
| 1 — mini-recon | DONE | in-context, not committed |
| 2 — Java `.ctp` verifier integration | **DEFERRED (named)** | "architecturally infeasible without .ctp format changes" per ship report ; closed by canonical-preimage corpus extension in DEFERRALS A |
| 3 — Python `.ctp` verifier port | **DEFERRED (named)** | same architectural reason |
| 4 — Rust/WASM `.ctp` verifier port | **DEFERRED (named)** | same |
| 5 — `ChainIntegrityChecker` live-chain integration | DONE | starter `a2b7484` |
| 6 — UI Dashboard sub-status | **DEFERRED (named)** | ship report explicit |
| 7 — Cross-impl 6 multi-party fixtures | **DONE** | closed by DEFERRALS A.3 (corpus 3 → 6) |
| 8 — Docs | DONE | `docs/multiparty-verification-guide.md` |
| 9 — Smoke matrix | **DEFERRED (named)** | operator runs |
| 10 — Shipping report | DONE | `SHIP_MULTIPARTY_VERIFY_WIRE.md` |

**Silent reductions** : none. The .ctp verifier port deferral is the
honest architectural finding documented in both ship reports.

## Prompt 5 — OUTBOX.INTEGRITY (v0.2.8)

Work order had 9 phases.

| Phase | Status | Notes |
|---|---|---|
| 1 — Schema migration | DONE | Liquibase changeset (+ rollback block added by linter) |
| 2 — `OutboxIntegrityCalculator` + tests | DONE | starter `66c7494` |
| 3 — Wire HMAC at insert | DONE | `CarveOutboxAspect.intercept` |
| 4 — Wire HMAC verify at publication | DONE | `OutboxScheduler.publishOne` |
| 5 — Spring autoconfig | DONE | `CarveOutboxIntegrityAutoConfiguration` |
| 6 — REST + UI | **DONE** | closed by DEFERRALS C (`OutboxIntegrityController` in starter + Dashboard card) |
| 7 — Docs | DONE | `docs/outbox-integrity-guide.md` (linter added "Schema setup" section) |
| 8 — Smoke matrix | **DEFERRED (named)** | operator runs |
| 9 — Shipping report | DONE | `SHIP_OUTBOX_INTEGRITY.md` |

**Silent reductions found** :
- **HMAC secret rotation CLI** (`carvetrace outbox rotate-mac`). The
  shipping report says "Manual rotation" and "v0.2.9 roadmap". This was
  not picked up in DEFERRALS or v0.2.10 ; it is a real outstanding item
  even if mentioned in ship report under "Manual rotation".
- **Tests count target was +20-30, actual was +11** — documented in
  ship report's "Tests" section, NOT a silent reduction.

## Prompt 6 — TSA.SCHEDULER.HARDEN (v0.2.9)

Work order had 9 phases.

| Phase | Status | Notes |
|---|---|---|
| 1 — Failure escalation policy | DONE | starter `374bf3f` |
| 2 — `TsaHealthIndicator` | **DONE** | closed by DEFERRALS D |
| 3 — Multi-TSA failover instrumentation | **DEFERRED (named)** | ship report notes "TsaClient already iterates providers ; per-provider Counter NOT shipped, small follow-up" |
| 4 — Malformed file handling (`readAllWithFailures`) | DONE | `72ee752` |
| 5 — CLI verify exit-code disambiguation | DONE | `da4b9e9` |
| 6 — REST + UI | **DEFERRED (named)** | ship report explicit ; pattern "identical to v0.2.4" |
| 7 — Docs | DONE | failure-policy + exit-codes sections in `tsa-anchoring-guide.md` |
| 8 — Smoke matrix | **DEFERRED (named)** | operator runs |
| 9 — Shipping report | DONE | `SHIP_TSA_SCHEDULER_HARDEN.md` |

**Silent reductions found** :
- Phase 6 REST + UI is explicitly deferred in the ship report but not
  picked up in v0.2.10. Pattern is the same as the publisher status
  endpoint just shipped — could be closed.
- Phase 3 multi-TSA per-provider Counter — also explicitly mentioned as
  "small follow-up", not yet shipped.

## Prompt 2 — TSA.ANCHOR.IN.CHAIN (v0.2.5 Java end-to-end)

Work order had 11 phases.

| Phase | Status | Notes |
|---|---|---|
| 1 — Proto extension | DONE | `bd1bf25` |
| 2 — Producer side | DONE | `TsaAnchorChainEmitter` + scheduler dispatch |
| 3 — Java verifier integration | DONE | (merged into Phase 8) |
| 4 — Python verifier port | **DEFERRED (named)** | needs `asn1crypto+oscrypto` ; tracked v0.2.10+ |
| 5 — Rust/WASM verifier port | **DEFERRED (named)** | needs `rasn+rasn-cms` |
| 6 — UI WASM evidence summary | **DEFERRED (named)** | depends on Phase 5 |
| 7 — Cross-impl 18-fixture regen | **DEFERRED (named)** | depends on packager change |
| 8 — Self-verify integration | DONE | `4f6efe2` |
| 9 — Documentation | DONE | `tsa-anchoring-guide.md` "Anchors in chain" section |
| 10 — Smoke matrix | **DEFERRED (named)** | operator runs |
| 11 — Shipping report | DONE | `SHIP_TSA_ANCHOR_IN_CHAIN.md` |

**Silent reductions found** :
- The work order's hard rule said "Pas de back-compat sur les anciens
  `.tsaa` files orphelins (fixtures actuelles régénérées proprement)".
  My ship report softened this to "mode: file stays the default" and
  did NOT remove `.tsaa` orphan code. This was an explicit decision
  documented in the ship report's "mode: file stays the default"
  section, but it IS a softening of the hard rule. Honest characterisation :
  **scope decision documented in ship report**, not a silent reduction —
  but the user should know this is a deliberate carve-out from the work
  order's wording.

## Prompt 4 — ANCHOR.PUBLISHER (v0.2.7 + v0.2.10 follow-ups)

Work order had 12 phases.

| Phase | Status | Notes |
|---|---|---|
| 1 — Interface + AnchorRecord | DONE | `b2b0dab` |
| 2 — `FileAnchorPublisher` | DONE | same commit |
| 3 — `S3AnchorPublisher` | **DEFERRED (named)** | needs AWS SDK dep decision |
| 4 — `SyslogAnchorPublisher` | **DONE** | v0.2.10 `a66038b` |
| 5 — `HttpWebhookAnchorPublisher` | DONE | `b2b0dab` |
| 6 — `CompositeAnchorPublisher` | DONE | same commit |
| 7 — Spring autoconfig + scheduler hook | DONE | `7f5e152` |
| 8 — REST `/api/v1/anchors/publisher-status` | **DONE** | v0.2.10 `9655940` |
| 9 — UI Dashboard | **DONE** | v0.2.10 `088df77` |
| 10 — Documentation | DONE | `docs/anchor-publisher-guide.md` |
| 11 — Smoke matrix | **DEFERRED (named)** | operator runs |
| 12 — Shipping report | DONE | `SHIP_ANCHOR_PUBLISHER.md` |

**Silent reductions found** :
- **Dead-letter queue with bounded in-memory size + cron-replay** is
  in the work order's design (`Phase optionnelle` flagging) and the
  ship report calls it "deferred". v0.2.10 ship note says it's still
  open. The work order also says "retry selon max-attempts avec backoff
  exponentiel" — neither retry-with-backoff nor DLQ is in the shipped
  code. The actual behavior : one attempt per scheduler tick, no DLQ.
  Documented honestly in ship report under "Three retried publishers ;
  one DLQ" — but the work order's `max-attempts` + `backoff-ms` config
  fields were never honoured.

## Prompt 7 — THREAT.MODEL.DOC

| Status |
|---|
| **DONE (draft starting point)** | `docs/threat-model.md` ; operator iterates. README explicitly marked operator-driven ; I drafted the starting point. |

## v0.2.10 follow-ups

| Item | Status |
|---|---|
| `SyslogAnchorPublisher` | DONE |
| REST `/api/v1/anchors/publisher-status` | DONE |
| Dashboard "External anchor publishers" card | DONE |
| `docs/threat-model.md` draft | DONE |

## Summary of REAL outstanding items

After this audit, the items that remain genuinely outstanding and
addressable in this session :

| # | Item | Origin | Scope estimate |
|---|---|---|---|
| O1 | `S3AnchorPublisher` with object-lock | P4 Phase 3 | Medium (AWS SDK lite dep) |
| O2 | Dead-letter queue + retry-with-backoff for publishers | P4 design | Small (SPI similar to IntegrityStateStore) |
| O3 | Multi-TSA per-provider Counter `carvetrace_tsa_provider_attempts_total{provider,outcome}` | P6 Phase 3 | Small (instrument existing TsaClient loop) |
| O4 | TSA scheduler REST + Dashboard card | P6 Phase 6 | Small (mirror P4 publisher-status surface just shipped) |
| O5 | Outbox HMAC rotation CLI `carvetrace outbox rotate-mac` | P5 Manual rotation | Small (one CLI subcommand) |

Items that are NOT closeable in this session (deliberate, large-scope) :

| # | Item | Why not now |
|---|---|---|
| F1 | Python verifier port for in-chain RFC 3161 (anchor validation) | Needs `asn1crypto + oscrypto` integration ; +15-20 Python tests ; large |
| F2 | Rust/WASM verifier port for in-chain RFC 3161 | Needs `rasn + rasn-cms` integration ; bundle-size check ; large |
| F3 | UI WASM evidence-summary "Chain anchors" section | Depends on F2 |
| F4 | Cross-impl 18-fixture regen for chain-anchor scenarios | Needs Java packager change to emit `TsaAnchorSummary` in `ChainProof` ; depends on F1+F2 to validate cross-impl |
| F5 | Operator-side reconciliation tooling (chain ↔ external archive) | Greenfield design, scenario-5 "CONDITIONALLY" qualifier closure |
| F6 | Smoke matrices across all prompts | Operator-driven by definition |

The next step is to close O1-O5 in this session and document F1-F6 as
the v0.2.11 backlog for the operator to schedule.
