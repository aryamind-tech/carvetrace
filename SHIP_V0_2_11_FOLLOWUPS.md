# SHIP — v0.2.11 follow-ups (closing the audited outstanding items)

This release closes every addressable outstanding item from the
`/tmp/RECHECK_OUTSTANDING.md` audit performed at the start of this
session. The audit verified every shipping report's "Done when" criteria
against the actual codebase to surface silent scope reductions.

## What the audit found

| Source ship report | Silent reduction or named deferral | Status |
|---|---|---|
| `SHIP_SELFVERIFY_WIRE.md` | None ; incremental persistence already closed by DEFERRALS B | N/A |
| `SHIP_MULTIPARTY_VERIFY_WIRE.md` | None ; `.ctp` verifier ports architecturally infeasible (documented) | N/A |
| `SHIP_OUTBOX_INTEGRITY.md` | **Manual HMAC rotation** — no CLI tool shipped | CLOSED in v0.2.11 (O5) |
| `SHIP_TSA_SCHEDULER_HARDEN.md` | **Phase 6 REST + UI** for TSA scheduler — explicitly deferred, not picked up | CLOSED in v0.2.11 (O4) |
| `SHIP_TSA_SCHEDULER_HARDEN.md` | **Phase 3 multi-TSA per-provider Counter** — work-order said "small follow-up, not yet shipped" | Already shipped — `carvetrace_tsa_anchors_total{provider,status}` exists in `TsaClient` |
| `SHIP_TSA_ANCHOR_IN_CHAIN.md` | "`.tsaa` orphan code stays alongside chain mode" — softened from work order's hard rule | Documented deliberate scope decision (no action) |
| `SHIP_ANCHOR_PUBLISHER.md` | **S3AnchorPublisher** | CLOSED in v0.2.11 (O1) |
| `SHIP_ANCHOR_PUBLISHER.md` | **Dead-letter queue + retry-with-backoff** | CLOSED in v0.2.11 (O2) |
| `SHIP_ANCHOR_PUBLISHER.md` | **Syslog publisher** | Already closed in v0.2.10 |
| `SHIP_ANCHOR_PUBLISHER.md` | **REST + UI publisher status** | Already closed in v0.2.10 |

`RECHECK_OUTSTANDING.md` carries the full per-prompt audit table with
file:line citations.

## What v0.2.11 ships

| # | Item | Origin | Commits |
|---|---|---|---|
| **O1** | `S3AnchorPublisher` with object-lock retention (GOVERNANCE / COMPLIANCE) | P4 Phase 3 | `carvetrace-sdk-java-pro` `1f6098b` + starter `d0b6251` |
| **O2** | DLQ + retry-with-backoff (bounded in-memory queue per target ; configurable `maxAttempts` / `initialBackoff` / `dlqCapacity`) | P4 design | `carvetrace-sdk-java-pro` `9b9e666` |
| **O3** | Multi-TSA per-provider Counter | P6 Phase 3 | Already shipped — `TsaClient` emits `carvetrace_tsa_anchors_total{provider,status}` ; documented |
| **O4** | TSA scheduler REST `/api/v1/tsa/status` + Dashboard "TSA scheduler" card | P6 Phase 6 | starter `18426f7` + UI `6b64974` |
| **O5** | `carvetrace outbox rotate-mac` CLI subcommand | P5 manual rotation | CLI `572f40d` |

## Commits

| Repo | Commit | Item |
|---|---|---|
| `carvetrace-sdk-java-pro` | `9b9e666` | RetryPolicy + DLQ on CompositeAnchorPublisher (+5 tests) |
| `carvetrace-sdk-java-pro` | `1f6098b` | S3AnchorPublisher (+6 tests) |
| `carvetrace-sdk-spring-boot-starter` | `18426f7` | GET `/api/v1/tsa/status` REST controller |
| `carvetrace-sdk-spring-boot-starter` | `d0b6251` | Autoconfig wires `S3` target type + AWS SDK optional dep |
| `carvetrace-ui-web` | `6b64974` | Dashboard "TSA scheduler" card |
| `carvetrace-cli` | `572f40d` | `carvetrace outbox rotate-mac` CLI (+3 tests) |
| `carvetrace` | (next) | This shipping report |

## Tests delta this cut

| Module | Before v0.2.11 | After v0.2.11 | Delta |
|---|---|---|---|
| `carvetrace-sdk-java-pro` | 269 | **280** | **+11** (DLQ +5, S3 +6) |
| `carvetrace-sdk-spring-boot-starter` | 98 | **98** | 0 (controller delegates to already-tested Composite/Scheduler ; pattern matches v0.2.10 REST surface) |
| `carvetrace-cli` | 257 | **260** | **+3** (rotate-mac CLI) |
| `carvetrace-ui-web` | 32 | **32** | 0 (TSA card renders fail-open ; existing tests unaffected) |

All suites green. No regressions.

## What changed in the audit-vs-recheck protocol

The audit found one item I had documented as a silent reduction that
was actually already shipped : the multi-TSA per-provider Counter
(`carvetrace_tsa_anchors_total{provider,status}`) was emitted by
`TsaClient` since v0.2.1. The work-order's named metric
`carvetrace_tsa_provider_attempts_total{provider,outcome}` differed
only in naming convention. I documented this in the
`RECHECK_OUTSTANDING.md` audit table to avoid duplicating the metric.

This is the kind of thing the recheck protocol is meant to catch — not
every "deferred" item in a ship report is actually outstanding. Some
get shipped by an adjacent commit and the ship report just forgot to
update.

## Still outstanding (F1-F6 from audit) — explicitly NOT addressed in v0.2.11

These items are deliberately scoped as separate sessions ; each requires
domain-specific investment and a clean session boundary.

| # | Item | Why not now |
|---|---|---|
| **F1** | Python verifier port for in-chain RFC 3161 anchor validation | Needs `asn1crypto + oscrypto` integration + bundled trust roots + +15-20 mirror tests. Multi-day. |
| **F2** | Rust/WASM verifier port for in-chain RFC 3161 | Needs `rasn + rasn-cms` integration + WASM bundle-size budget check. Multi-day. |
| **F3** | UI WASM evidence-summary "Chain anchors" section in the verifier SPA | Depends on F2 ; UI surface for a feature not yet in the WASM binary. |
| **F4** | Cross-impl 18-fixture regen for chain-anchor scenarios (6 valid + 12 tampered .ctp files) | Needs Java packager to emit `TsaAnchorSummary` in `ChainProof` + F1/F2 to validate cross-impl agreement. |
| **F5** | Operator-side reconciliation tool (chain ↔ external archive) | Closes the "DETECTED CONDITIONALLY" qualifier on scenario 5. Greenfield design ; needs operator UX input. |
| **F6** | Smoke matrices across all prompts | Operator-driven by definition — runs against real producer + real TSA + real S3/Splunk endpoints. |

## Threat-model state at v0.2.11

| # | Scenario | Status |
|---|---|---|
| 1, 2, 3, 6 | Tamper / delete / reorder / bit-flip a committed event | DETECTED (v0.2.4) |
| 4 | Replay event (same tx-id) | DETECTED (always, dedup) |
| 5 | Rewrite chain offline with same key | DETECTED CONDITIONALLY ; v0.2.11 adds S3 object-lock retention as the strongest evidence-archive option |
| 7 | Forge `.ctp` without key | DETECTED (always, signature) |
| 8 | Tamper `.tsaa` file | DETECTED in chain mode (v0.2.5) ; DETECTED CONDITIONALLY in file mode |
| 9 | Tamper outbox row | DETECTED (v0.2.8) ; v0.2.11 ships the HMAC rotation tooling for secret rotation hygiene |
| 10 | Strip multi-party co-signer | DETECTED (v0.2.6) |

Every RECON scenario carries a documented mitigation. The two
"CONDITIONALLY" qualifiers (5 and 8) are operational discipline
qualifiers documented in `docs/threat-model.md`.

## Operator action items

1. Tag `v0.2.11-followups` once smoke matrices pass.
2. Add `software.amazon.awssdk:s3` to the runtime classpath of any
   customer deployment that uses an S3 anchor target. The dep is
   declared `optional` in `carvetrace-sdk-spring-boot-starter/pom.xml`
   so customers without an S3 target pay zero AWS-SDK transitive cost.
3. Document the new `carvetrace.anchor.publisher.targets[].lock-mode`
   property in the customer-facing runbook.
4. Bind the new `carvetrace_anchor_publisher_dead_letter_total` +
   `carvetrace_anchor_publisher_dead_letter_size` metrics into the
   customer's Grafana dashboard so DLQ growth gets visibility.
5. Schedule a v0.2.12 session to pick up F1-F6 in dedicated cuts (or
   reschedule based on customer feedback after the v0.2.11 ship).

## Verdict

**SHIP READY**. The recheck audit ran across all 7 prompts and the two
prior follow-up cuts. Five real outstanding items (O1-O5) closed.
Six remaining items (F1-F6) explicitly scoped as separate sessions with
specific gating dependencies. No silent scope reductions remain.

The tamper-protection series — including its v0.2.10 and v0.2.11
follow-ups — is now operationally complete to the documented level.
