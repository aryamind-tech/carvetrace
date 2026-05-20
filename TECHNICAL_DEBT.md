# Technical debt — CarveTrace

Living index of debt items knowingly accepted at ship time. Each item names
the SHIP doc that introduced it, the trigger that should make us revisit, and
the rough cost of fixing.

Adding to this file is preferable to deferring the fix invisibly : if it's
not in here, future-us has no way to spot it.

---

## TD-001 — RocksDB key format duplicated between starter and CLI

- **Introduced by** : `SHIP_TSA_CADENCE.md` (CARVETRACE.V04.TSA_CADENCE_REFACTOR)
- **Location** : `carvetrace-sdk-spring-boot-starter/.../RocksDbTsaAnchorStore.java`
  (`KEY_PREFIX = "tsa_anchor:"`, `SEQ_KEY_WIDTH = 20`) +
  `carvetrace-cli/.../TsaAnchorStoreReader.java` (same constants)
- **Why accepted** : CLI cannot depend on the Spring starter at runtime
  without bloating the uber-jar with Spring infrastructure unused by the
  CLI. Both files carry matching `// Must match …` comments cross-referencing
  each other.
- **Guard test** :
  `com.carvetrace.cli.report.TsaAnchorWriterReaderCrossCompatTest#writer_starter_and_reader_cli_share_identical_key_format`
  (and the companion `..._agree_on_most_recent_and_last_anchored_seq` test)
  exercise both classes against the same RocksDB directory — any
  key-format drift either fails compilation or fails these tests.
- **Trigger to revisit** : if a third reader/writer shows up, OR if we want
  to support multiple producer keyspaces in one store (would need a CF
  marker in the prefix), extract `carvetrace-tsa-anchor-store` as a
  standalone zero-Spring module both starter and CLI depend on.
- **Rough cost to fix** : ~1 day to extract module + update 2 poms +
  re-publish snapshot.

---

## TD-002 — `coverage_fraction` is informational, not a verification gate

- **Introduced by** : `SHIP_TSA_CADENCE.md` (FLAG-2 design intent)
- **Location** : `carvetrace-verify/.../TsaAnchorCoverage.java`
- **Why accepted** : coverage gaps are operational signals (scheduler was
  down, QTSP outage, network partition) rather than cryptographic-integrity
  failures. Gating verification on coverage would falsely fail reports
  whose individual events are signed + chained correctly, just because
  background anchoring missed a window.
- **Current behaviour** : `hasGap(...)` returns true → verifier logs WARN ;
  verdict remains VERIFIED.
- **Trigger to revisit** : if regulator guidance (e.g., AI Act Article 12
  implementing acts) starts requiring minimum anchor density per period,
  or if customer pilots show operators ignoring the WARN. Then add a
  configurable `min-coverage-fraction` threshold below which the verdict
  flips to `COVERAGE_INSUFFICIENT`.
- **Rough cost to fix** : ~3 days (proto field for threshold, verifier
  enum extension, CLI flag, dashboard widget, docs).

---

## TD-003 — Retry queue is in-memory ; restart loses queued anchors

- **Introduced by** : `SHIP_TSA_CADENCE.md` (operator decision Q2)
- **Location** : `carvetrace-sdk-spring-boot-starter/.../TsaScheduler.java`
  (`ArrayDeque<RetryEntry> retryQueue`, capacity 100)
- **Why accepted** : the chain still has OpenTimestamps Bitcoin coverage
  as long-horizon fallback. Worst case after a JVM restart with N queued
  retries : N anchor attempts dropped, but the chain heads are still
  re-anchorable on the NEXT scheduled tick (the chain doesn't move
  backward). OTS Bitcoin remains the long-horizon proof regardless.
- **Trigger to revisit** : if customer SLAs surface a "no anchor gap > 1h"
  contractual obligation, OR if JVM restart frequency in production
  exceeds the cadence interval (e.g. daily restarts with hourly cadence
  → losing 1 hour of retries per day adds up).
- **Rough cost to fix** : ~2 days — extend `RocksDbTsaAnchorStore` with a
  second column family `tsa_retry_queue:`, persist on enqueue, drain on
  startup. Existing bounded-LIFO semantics carry over.

---

## TD-008 — Settings → Frameworks section + status-card secondary badges deferred to v0.5

- **Introduced by** : `SHIP_REBRAND.md` (CARVETRACE.V04.REBRAND Phase 4)
- **Accepted** : 2026-05-20 (operator decision on Phase 4 deferrals)
- **Description** : WO Phase 4.5 specified a new "Supported Frameworks"
  section in Settings listing EU AI Act, NIST AI RMF, ISO/IEC 42001,
  prEN ISO/IEC 24970, eIDAS, each with a "Show coverage" drill-down
  link. WO Phase 4.3 specified a secondary "Article 12 mapping" badge
  below each status-card title on the AI Decisions page. Neither was
  built in Phase 4.
- **Why accepted** : net-new UI surface — 5 framework cards + state
  wiring + drill-down pages (Phase 4.5) plus per-status-card badge
  positioning + framework-mapping data fetch (Phase 4.3). Framework
  mapping IS represented in reports via the `FrameworkMapping` proto
  field ; the UI surface is the missing piece. Acceptable for the v0.4
  launch.
- **Trigger to revisit** : v0.5 OR earlier customer-driven if a prospect
  asks "where do I see framework support in the UI?"
- **Impact** : customers must consult `docs/article-12-mapping.md` (+
  sibling framework docs) for the list. The framework drill-down isn't
  in the product UI yet. Acceptable for v0.4 launch — the framework
  metadata exists in the report payload.
- **Rough cost to fix** : Phase 4.5 ~6-8h ; Phase 4.3 ~2-3h.

---

## TD-009 — Deprecated alias WARN messages emitted to stderr not unit-tested

- **Introduced by** : `SHIP_REBRAND.md` (CARVETRACE.V04.REBRAND Phase 3)
- **Accepted** : 2026-05-20 (operator decision on Phase 3 self-audit #7)
- **Description** : `CarveTraceCli.warnIfDeprecatedAlias()` emits
  differentiated deprecation messages to `System.err`. The
  differentiation (historical v0.3 vs intermediate vs v0.4 target) is
  implemented but not unit-tested. Refactor to inject `PrintStream` +
  test capture would be ~5 lines code + ~4 tests.
- **Why accepted** : skipped for Phase 3 scope-focus ; the WARN text is
  visible to operators running the CLI, and a regression would surface
  quickly through manual smoke-testing.
- **Trigger to revisit** : v0.4.1 OR paired with next CLI work that
  touches the dispatch shape.
- **Impact** : a regression in WARN message text could go unnoticed
  until a customer-side script (treating stderr as error output) breaks.
  Low real-world likelihood but worth tracking.
- **Rough cost to fix** : ~30 minutes.

---

## TD-007 — Java package names retain Article 12/Annex IV anchors after v0.4 rebrand

- **Introduced by** : `SHIP_REBRAND.md` (CARVETRACE.V04.REBRAND_TO_AI_EVIDENCE_PLATFORM Phase 2)
- **Accepted** : 2026-05-19 (operator decision on RECON Ambiguity #2)
- **Description** : package paths `com.carvetrace.verify.article12.*`,
  `com.carvetrace.verify.annex_iv.*`, `com.carvetrace.verify.annex_iv.render.*`,
  `com.carvetrace.cli.annexiv.*` retain their Article 12-coupled names
  even though their contained types are renamed to generic
  `AiEvidence*` / `AiDecisionAudit*` per the v0.4 rebrand. Awkward but
  minimizes Phase 2 blast radius — package rename would add ~30
  additional files needing import updates across sdk-core / starter /
  cli / verify-test wirings.
- **Why accepted** : package rename is purely cosmetic at this point —
  types, CLI verbs, HTTP routes, UI, docs all generic after Phases 2-9.
  Package paths are internal Java SPI surface ; customers wiring custom
  builders would need to update their import statements but the runtime
  behaviour is unchanged.
- **Trigger to revisit** : v0.5 — paired with the Maven `artifactId`
  rename consideration. Package renames are the canonical "we shipped
  v1.0 and now need to do a clean break" cleanup.
- **Impact if unresolved** : internal SPI users (customers wiring custom
  builders) see the old package names in their imports. Confusing but
  fully functional. A new customer reading the imports sees
  `import com.carvetrace.verify.article12.AiEvidenceCoverageBuilder` —
  jarring but not broken.
- **Rough cost to fix** : ~30 file touches across modules + import
  cleanup ; ~2-3 hours.

---

## TD-006 — Decoder dispatch precedence rules

- **Introduced by** : `SHIP_RICH_REPORTS.md` (CARVETRACE.V04.RICH_REPORTS Phase 1)
- **Accepted** : 2026-05-19 (operator patch P1.D, surfaced by self-audits #6 + #7)
- **Description** : two implicit precedence rules in the rich-reports
  decoder layer that future refactors must preserve deliberately rather
  than break silently :
  1. **OCP1 compound magic short-circuit BEFORE schema_hash dispatch.**
     `PayloadDecoderService.decode()` checks the payload's first 4 bytes
     for the OCP1 magic before consulting the schema_hash registry. An
     event whose schema_hash matches a first-class decoder BUT whose
     payload happens to start with `"OCP1"` would be routed to the
     compound decoder. In practice first-class proto payloads don't
     accidentally start with the magic, but the precedence is invariant.
  2. **CompoundPayloadDecoder.syntheticEvent() reuses parent schemaHash.**
     When dispatching sub-events from a compound, the synthetic
     `CarveEvent` constructed for each sub-event borrows the parent's
     `schemaHash` because sub-events have no schema_hash of their own.
     Sub-decoders that dispatch off `event_type` (not `event.schemaHash()`)
     work fine. A future decoder reading `event.schemaHash()` directly
     would get the parent's identity, not the sub's.
- **Why accepted** : both rules are correct for the current dispatch
  shape ; surfacing them here ensures a future refactor that wants to
  change either rule does so deliberately.
- **Trigger to revisit** : any change to `PayloadDecoderService` dispatch
  logic OR the `CompoundPayloadDecoder.syntheticEvent` helper. Both files
  reference TD-006 in their Javadoc so the cross-link is enforceable.
- **Rough cost to fix (if rules need to change)** : 2-4 hours to refactor
  + re-run decoder tests + update the Javadoc cross-references.

---

## TD-004 — RocksDB JNI version hardcoded in validator error message

- **Introduced by** : `SHIP_TSA_CADENCE.md` (pre-commit audit Q1 patch P1)
- **Location** : `carvetrace-sdk-spring-boot-starter/.../CarveTimestampingPropertiesValidator.java`
  rule (5) error message ("Add ... rocksdbjni 9.7.3 ...")
- **Why accepted** : the version string is in human-readable doc text,
  not in a build dependency. Drift would not break the build, just
  show a stale version in the error message — the operator would
  still get a valid `<dependency>` snippet, just possibly an older
  patch version than current.
- **Trigger to revisit** : if we bump the supported rocksdbjni version
  range or add a version-compatibility check, extract the version
  string into a `META-INF/carvetrace-supported-versions.properties`
  read by both the pom dep declaration and the error message.
- **Rough cost to fix** : ~30 minutes — extract to properties file +
  test that pom version and error message version match.

---

## TD-010 — HTTP AiEvidenceAuditService lacks rich layers

- **Accepted** : 2026-05-20 (RICH_REPORTS Phase 5)
- **Location** : `carvetrace-cli/.../server/service/AiEvidenceAuditService.java`
- **Description** : the HTTP-served coverage report (`AiEvidenceAuditService.run()`)
  emits proto-binary without the Phase 2/3 rich layers — no
  `OperationalSummary`, no `RepresentativeSample`, no `TsaCoverage`,
  no `privacy_mode` recorded inside the report. Only the new
  `coverage-report` CLI command (Phase 5) produces rich reports.
  HTTP consumers therefore get thinner reports than CLI users.
- **Why accepted** : Phase 5 scope was CLI-first per the prompt.
  Refactoring the HTTP service to share the `RichReportComputer`
  wiring with the CLI command would expand Phase 5 scope. The shared
  `Article12VerdictComputer` helper extracted in Phase 5 is the first
  step toward unification — the second step (sharing the rich-layer
  compute + builder wiring) is deferred.
- **Trigger to revisit** : (a) any customer asks for rich layers on
  HTTP-downloaded coverage reports ; (b) the next time
  `AiEvidenceAuditService` is touched for any reason.
- **Rough cost to fix** : ~4-6 hours. Extract a shared builder helper
  consumed by both `AiEvidenceCoverageReportCommand` and the HTTP
  service ; thread a `RichReportComputer` invocation into the service's
  `run()` ; update the service's DTO to expose the rich fields.
- **Cross-link** : `cli/.../article12/Article12VerdictComputer.java`
  already houses the shared article-walk attribution rules (the
  precedent for shared CLI ↔ HTTP helpers).

---

## TD-011 — Legacy "Generate report" UI button produces non-rich proto

- **Accepted** : 2026-05-20 (RICH_REPORTS Phase 7)
- **Location** : `carvetrace-ui-web/src/pages/CoverageReport.tsx`
  ("Run audit" button + `useMutation` hitting `POST /api/v1/audits/article-12`)
- **Description** : the Coverage Report page retains the v0.3
  "Run audit" / "Generate report" button that hits the existing
  `AiEvidenceAuditService` HTTP endpoint, which emits proto-binary
  WITHOUT the v0.4 rich layers (no `operational_summary`, no
  `representative_sample`, no `tsa_coverage`). The new
  `RichReportFlagsPreview` card sits alongside it with an amber
  "use CLI" notice — but the legacy button stays CLICKABLE and
  produces a thinner report than the CLI rich path. A user may
  click it expecting v0.4 rich output.
- **Why accepted** : Phase 7 was explicitly a UI preview placeholder
  per operator decision (option b) ; closing the gap means either
  hiding the legacy button (UX regression for v0.3 customers who
  depend on it) OR migrating it to the rich path (requires
  TD-010 closure first). Both fixes belong in Prompt 03 (Dashboard).
- **Coupling with TD-010** : closing TD-010 (HTTP service produces
  rich layers) automatically resolves TD-011 — the legacy button
  starts producing rich output. The two fixes ship together in
  Prompt 03.
- **Mitigation today** : the amber "v0.4 in-app preview" notice on
  the new card directs users to the CLI verb. The legacy button is
  still labeled "Run audit" (not "Generate rich report") so the
  wording doesn't actively oversell.
- **Trigger to revisit** : Prompt 03 (Dashboard) kickoff.
- **Rough cost to fix** (after TD-010 closes) : ~30 min to wire the
  rich flag values from `RichReportFlagsPreview` into the existing
  `useMutation` body + remove the amber notice + drop the
  copy-pasteable CLI snippet.
