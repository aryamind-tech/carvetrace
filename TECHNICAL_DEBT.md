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

## TD-007 — v0.5 cleanup bucket (package names + legacy commands)

- **Introduced by** : `SHIP_REBRAND.md` (CARVETRACE.V04.REBRAND_TO_AI_EVIDENCE_PLATFORM Phase 2) ; extended by BUNDLE_EXPORT Phase 0 RECON (2026-05-20).
- **Accepted** : 2026-05-19 (package-name half) ; 2026-05-20 (legacy-command half).
- **Description (package names)** : package paths `com.carvetrace.verify.article12.*`,
  `com.carvetrace.verify.annex_iv.*`, `com.carvetrace.verify.annex_iv.render.*`,
  `com.carvetrace.cli.annexiv.*` retain their Article 12-coupled names
  even though their contained types are renamed to generic
  `AiEvidence*` / `AiDecisionAudit*` per the v0.4 rebrand. Awkward but
  minimizes Phase 2 blast radius — package rename would add ~30
  additional files needing import updates across sdk-core / starter /
  cli / verify-test wirings.
- **Description (legacy `evidence-package` command)** :
  `carvetrace-cli/.../evidence/EvidencePackageCommand.java` +
  `EvidencePackageSubcommand.java` exist in source but are NOT
  registered in `META-INF/services/com.carvetrace.cli.spi.CarveSubcommand`
  (dead code from operator POV). The command uses
  `com.carvetrace.verify.{CtpFile,CtpFileReader,CtpVerifier}` which are
  deprecated for removal in v0.4 (compile-time `@Deprecated(forRemoval=true)`
  warnings). v0.4 BUNDLE_EXPORT shipped a v0.4-native `BundleBuilder`
  beside it (no inheritance) ; the legacy code stays as a reference
  pattern for `writeEntry` / `signWithPkcs11` idioms but should be
  removed when v0.5 lands the package-name cleanup.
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
  cleanup ; ~2-3 hours (package rename) + ~10 lines (legacy command +
  subcommand file deletion + verify deprecated imports removed from
  classpath).

---

## TD-015 — Architectural assumption "GH Releases public asset" without infra reality check

- **Introduced by** : surfaced during operator-action sweep, JAR release
  attempt (2026-05-20). Phase 04 RECON Q5 chose "Option 2 : GH Releases
  public URL" over embedded JAR explicitly because *"GH Releases assets
  are public, unlike Packages which requires auth"*. That's true ONLY for
  public repos. All carvetrace-* repos are private. Anonymous downloads
  hit 404. The architectural decision was made without checking the infra
  reality.
- **Accepted** : 2026-05-20 (resolved by Path α — see Resolution).
- **Description** : a v0.4 design decision shipped against an
  unverified infra assumption. Symmetric trap to the dormant-WASM-work
  finding : "we assumed X without checking X". The whole verify.sh /
  GH Release / JAR upload chain was architected against a public-repo
  reality that didn't exist. Surfaced only when Task 1 of the operator-
  action sweep tried to validate the end-to-end download with an
  anonymous curl.
- **Resolution** : **RESOLVED-BY-α** (Path α, Étape 2). Eliminated by
  retiring the JAR + GH-Releases distribution chain entirely. The WASM
  verifier is embedded inside every bundle ; no external infra
  dependency, no public-repo assumption, no auth-wall risk.
- **Lesson for future phases** : when an architectural choice depends on
  a property of external infrastructure (public-repo, public-asset,
  public-DNS), validate the property at RECON time with a concrete
  probe, not at ship time. Phase 04 RECON's "GH Releases assets are
  public" claim would have failed a 30-second anonymous curl test.

---

## TD-014 — Maven artifact version still 0.3.0-SNAPSHOT for v0.4 code

- **Status** : **RESOLVED-BY-α (2026-05-20)** — no longer blocking
  bundle distribution. The bundle critical path no longer depends on
  any Maven artifact name (Path α embeds the WASM directly, not a
  Maven-published JAR). Maven Central publication of the open
  verification layer is still a worthwhile future workstream, but it's
  no longer in any user-visible critical path. Reduced from a P0
  blocker to a cosmetic cleanup.
- **Introduced by** : surfaced during operator-action sweep, JAR release
  (2026-05-20). Pre-existed since the v0.4 work started but stayed
  invisible because no v0.4 Maven release artifact had been published.
- **Accepted** : 2026-05-20 (operator decision during JAR release task).
- **Description** : All carvetrace Maven artifacts are versioned
  `0.3.0-SNAPSHOT` despite the codebase being functionally v0.4.
  Internally consistent (all consumers — cli, sdk-java-pro,
  spring-boot-starter — pin `0.3.0-SNAPSHOT`) but semantically wrong.
  The `v0.4.0` GitHub Release uses asset-rename at upload (Option C)
  to present `carvetrace-verify-0.4.0-cli.jar` while the internal
  Maven version stays `0.3.0-SNAPSHOT`. The JAR's
  `META-INF/MANIFEST.MF` and the picocli `--version` output both
  report `0.1.0` / `0.3.0-SNAPSHOT` even on the v0.4.0 release asset
  — cosmetic for direct-download users, blocking for Maven Central.
- **Target resolution** : dedicated mini-phase before Maven Central
  publication. Coordinated bump : verify `0.3.0-SNAPSHOT` → `0.4.0`,
  cascade to cli + sdk-java-pro + spring-boot-starter (3 pinned
  consumers) + any others surfaced by the bump. Proper Maven release
  (drop `-SNAPSHOT`) for the published open-layer artifacts.
- **Blocking for** : Maven Central publication of the open verification
  layer. NOT blocking for current direct-delivery / bundle distribution
  (the GH Release asset-rename mechanism closes the user-visible gap).
- **Impact if unresolved** : cannot publish to Maven Central ; internal
  JAR MANIFEST.MF shows `0.3.0-SNAPSHOT` even on the `v0.4.0` release
  asset (cosmetic for direct download, confusing for future maintainers).
- **Rough cost to fix** : ~1-2h. Mostly maven coordination — bump 4
  poms in lockstep, rebuild, re-run all tests, retag.

---

## TD-013 — Minimal-verify maven profile for embedded bundle verifier JAR

- **Status** : **RESOLVED-BY-α (2026-05-20)** — obsolete. The whole
  premise (shrink the 33 MB Java verifier JAR to fit into bundles) was
  dropped when Path α Étape 2 retired the JAR entirely in favour of the
  478 KB WASM verifier. The minimal-verify profile is not needed
  because the WASM IS the minimal verifier.
- **Introduced by** : `SHIP_BUNDLE_EXPORT.md` (CARVETRACE.V04.BUNDLE_EXPORT Phase 4a)
- **Accepted** : 2026-05-20 (operator decision on RECON Q5 STOP-gate revision)
- **Description** : the RECON proposed embedding the carvetrace-verify shaded
  cli jar (~33 MB) inside every generated bundle so external auditors could
  verify offline with zero-credentials. The actual size proved 100× higher than
  the operator's initial estimate ; embedding 33 MB into every bundle dominates
  bundle size 5× over the actual content (reports + raw events) and breaks
  email-friendly transfer. v0.4 instead ships {@code verify.sh} which downloads
  the verifier jar from a public GitHub Releases URL (no auth required, unlike
  GitHub Packages). The download trade-off : auditors verifying in an
  air-gapped environment must pre-download the jar (documented in
  verification/README.md option B).
- **Why deferred** : a "minimal-verify" maven profile that strips PDF rendering
  (openhtmltopdf + pdfbox) and BouncyCastle from the shaded jar would shrink it
  to ~6 MB — acceptable for embedding. The work :
  - New shade-plugin execution with a {@code verify-minimal} classifier that
    excludes openhtmltopdf-pdfbox + pdfbox + bcprov + bcpkix.
  - New minimal-CLI main class wiring only the bundle-relevant subcommands
    (verify-bundle + verify of non-TSA-anchored reports).
  - Maven plumbing in carvetrace-cli to copy the minimal classifier into the
    bundle classpath.
  - Verification kit generator switches back to the embedded-jar path with the
    new filename.
  Estimated 2-3h ; outside the Phase 4a 10-15h prompt cap.
- **Trigger to revisit** : v0.4.1 patch release, or sooner if an operator
  reports the public-URL download is a blocker for an external-auditor use case.
- **Impact if unresolved** : auditors needing fully offline verification have
  to pre-download the verifier jar themselves (one-off, ~33 MB) instead of the
  bundle being self-contained. Documented in verification/README.md ; no silent
  flag-qui-ment.
- **Rough cost to fix** : ~2-3h. Mostly maven plumbing + verifying the stripped
  jar still verifies bundles correctly (no transitive class-loading surprise).

---

## TD-012 — Bundle raw events confined to internal privacy mode

- **Introduced by** : `SHIP_BUNDLE_EXPORT.md` (CARVETRACE.V04.BUNDLE_EXPORT Phase 4a)
- **Accepted** : 2026-05-20 (operator decision on RECON Q3)
- **Description** : when an operator runs `carvetrace coverage-report
  --format bundle` (or the equivalent `decision-audit-report --format
  bundle`), the bundle's `raw/events.proto` contains the raw chain
  envelopes with their original `producer_signature` bytes. Each event's
  ECDSA-P256 signature is computed over the canonical event bytes
  including the payload at write time. **Re-pseudonymizing the payload
  changes those bytes, invalidating the signature** AND breaks the
  chain hash chain (downstream events' `parent_hash` fields reference
  hashes that include the un-pseudonymized payload).
- **Why deferred** : the v0.4 BundleBuilder explicitly REFUSES
  `--privacy-mode auditor | regulator | public` when `--format bundle`
  is requested (returns exit 2 with a message pointing at this TD and
  the workaround : "export individual reports in auditor mode instead
  of a bundle"). The honest path forward is a SpotlightProof-style
  wrapper proto that (a) carries the pseudonymized payload, (b)
  references the original chain hash, (c) is signed by the producer's
  current key at bundle-time. The verifier verifies the wrapper signature
  + that the wrapper references a known chain hash + that the original
  chain still verifies independently. New proto + new signer + new
  verifier path — outside the 10-15h BUNDLE_EXPORT scope.
- **Trigger to revisit** : v0.5 (`BUNDLE_PRIVACY_WRAPPER` work order).
  Customer pressure if external auditors demand pseudonymized raw events
  in the bundle for regulatory submission rather than internal-only
  bundles paired with separately-shared auditor-mode PDFs.
- **Impact if unresolved** : operators wanting to share bundles with
  external parties stay restricted to internal-mode bundles (raw
  payloads exposed) OR they export individual auditor-mode reports
  (`--format pdf --privacy-mode auditor`) and skip the bundle entirely.
  The bundle command's explicit refusal prevents silent flag-that-lies
  (operator requests auditor, gets internal raw events, doesn't notice).
- **Rough cost to fix** : ~3-4 days. New `WrappedCarveEvent` proto
  message in `carvetrace-protocol`, new
  `RawEventsWrapperSigner` in `carvetrace-cli`, new
  `WrappedCarveEventVerifier` in `carvetrace-verify`, BundleBuilder /
  RawEventsExporter rewiring, BundleVerifier extension, tests for all
  four privacy modes.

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

---

## TD-016 — Dedup index grows unbounded — **CLOSED 2026-05-21 (SERVICE_MODE H3 hardening)**

- **Closed by** : `RocksDbProducerContext.pruneIdemIndex(retentionMillis)`
  + `DedupGcRunner` @Scheduled bean in `carvetrace-service-ingestion`.
  Value format extended to `[8-byte-BE-hlc][32-byte-event-hash]` (40 bytes) so
  the GC can determine per-entry age. Default retention 7 days,
  GC interval 1 hour ; both operator-configurable via
  `carvetrace.ingestion.dedup.{retention,gc-interval,gc-enabled}`.
  Boundary is conservative (strict `entryHlc < cutoff` ; equality keeps).
  Legacy 32-byte entries (pre-hardening writes) are NEVER auto-collected —
  their age is unknown ; documented as a slow leak capped by the pre-upgrade
  history. 7 new GC tests in
  `RocksDbProducerContextDedupGcTest.java` ; full suite 50 → 57 green.

- **Accepted** : 2026-05-21 (SERVICE_MODE Phase 0 — dedup gate
  foundation)
- **Location** : `carvetrace-sdk-adapter-rocksdb`,
  `RocksDbProducerContext.writeEvent` (5-arg) + atomic WriteBatch
  in `doWriteInternalUntimed`. The idem index is the column-family
  inside the `events/` RocksDB instance, keyed by
  `"idem:" + hex(token)`.
- **Description** : the dedup-gate side index records every
  non-empty idempotency token ever written, keyed by the hex of
  the token bytes. There is NO retention policy : a long-running
  ingestion service draining hundreds of millions of events
  accumulates one index entry per write, forever. The CLI never
  hit this because it is short-lived ; a service mode at
  production cadence will.
- **Why accepted** : Phase 0 of the service-mode build is the
  dedup-gate foundation. The retention window only needs to
  cover the realistic broker / endpoint replay window
  (hours-to-days, not forever) — a redelivery happens within the
  broker's restart / retention window. Unbounded growth is not a
  correctness issue ; it is a storage-bloat issue that becomes a
  problem at sustained service-mode throughput.
- **Resolution options** (future work order) :
  1. RocksDB TTL column family for the idem-index keys
     (transparent expiry, configurable window).
  2. Periodic scan-and-delete job removing index entries older
     than a configured retention (e.g. 7d).
  3. Explicit `pruneIdemIndex(Instant olderThan)` operator
     command on `ProducerContext` callable by an operator job.
- **Trigger to revisit** : when service-mode crosses ~10M events
  on a single producer / shard, OR when the operator decides on
  the broker / endpoint retention contract (which directly
  determines the safe retention window).
- **Mitigation today** : none required — the index is co-located
  with the chain in the same `events/` RocksDB instance, so
  operators already have a backup / archive workflow.
- **Coupling** : downstream service-mode work (Phase 3 internal
  buffer + Phase 7 broker sources, both at-least-once) leans on
  this index for replay correctness. Pruning logic MUST NOT
  remove a token that is still within the upstream redelivery
  window.

---

## TD-017 — Chain-head-vs-payload write-ordering atomicity gap — **CLOSED 2026-05-21 (F1 hardening)**

- **Closed by** : `RocksDbProducerContext` F1 changes :
  (1) Write ordering reversed — payload + idem WriteBatch (sync=true)
  → envelope put (sync=true, was sync=false) → head CAS. Crashes
  before head CAS leave an orphan at seq=nextSeq instead of a
  dangling head.
  (2) `events()` iteration bounded by `head.producerSeq()` — orphan
  envelopes past head are invisible to readers.
  (3) Idem-index value format extended to 48 bytes
  (`[8-byte-hlc][8-byte-seq][32-byte-hash]`) with seq-validation on
  lookup : `storedSeq > head.producerSeq()` → return null → caller
  re-writes, overwriting the orphan. Closes the phantom-idem-hash
  wrinkle that simple ordering reversal would have introduced.
  Backward-compatible with 40-byte H3 and 32-byte pre-H3 legacy
  values (returned as-is, no seq to validate).
  Self-healing chain : orphan payload/envelope at seq=N gets
  overwritten by the next successful writeEvent at the same key ;
  orphan idem entry is rejected by the seq-validation gate.
  Preimage NOT touched — write ordering only ; chain head content
  (hash + seq + hlc) unchanged. 7 new pins in
  `RocksDbProducerContextAtomicityTest` + 40→48 byte assertion
  updated in `RocksDbProducerContextDedupGcTest`. Adapter suite
  57 → 64 green ; CLI 390/0 + service-ingestion 15/0 unchanged.

- **Accepted** : 2026-05-21 (SERVICE_MODE H4 RECON — predates service
  mode ; pre-existing since v0.1 CAS-then-write ordering).
- **Location** : `carvetrace-sdk-adapter-rocksdb`,
  `RocksDbProducerContext.doWriteInternalUntimed` lines 461–516. The
  head CAS at line 486 commits to the `heads/` RocksDB BEFORE the
  WriteBatch at line 495 commits to the `events/` RocksDB ; the
  envelope put at line 511 to `envelopes/` is separate again.
  Three independent RocksDB instances ; no cross-DB atomic batch.
- **Description** : a process kill between the head CAS and the
  events WriteBatch (or between the WriteBatch and the envelope put)
  leaves the three stores in an inconsistent state :
  - Crash between CAS and WriteBatch → dangling head pointing at a
    non-existent payload. Next writeEvent's chain extension uses the
    dangling hash as parent, producing a chain whose verifier-side
    walk hits a missing event and rejects.
  - Crash between WriteBatch and envelope put → events/ has the
    payload, envelopes/ does not. `events()` iterator returns fewer
    events than the head says exist OR (when envelope log is fully
    empty) falls back to synthetic-replay mode whose hashes do not
    match the originally-signed hashes.
  The head CAS uses default WriteOptions (sync=false) ; the OS-level
  WAL buffer may or may not have flushed at kill time.
- **Reachability** : low-rate but real over months of continuous
  service-mode operation. SIGKILL, OOMKill, JVM SIGSEGV (we hit a JNI
  SIGSEGV during Phase 3 build), and power loss all trigger the
  window. The window is microseconds in normal flow.
- **Recovery today** : NONE beyond HLC watermark restore. No
  consistency check between head and events/envelope logs at ctor.
- **Recommended fix** (per H4 RECON) : **F1** — reverse the
  ordering. Write payload + envelope FIRST (sync=true), THEN CAS the
  head. Crash window leaves an orphan payload at seq=N with head at
  N-1 ; the next successful write overwrites the orphan via
  `eventLog.put(key, payload)` (same seq key). Self-healing.
  Preimage NOT touched — only the write ordering changes ; the
  chain head's content (hash + seq + hlc) is unchanged.
  **Required companion change** : `events()` iterator MUST be bounded
  by `head.producerSeq()` so transient orphans during the crash-
  recovery window are not visible to readers.
- **Alternative considered** (F3) : merge heads/events/envelopes
  into one RocksDB with column families ; atomic single WriteBatch
  + sync across all three CFs. Right answer long-term but breaks
  compatibility with existing chain data dirs and needs a migration
  story. Defer until v0.5 / on-disk-format break.
- **Reachability follow-up RECON (2026-05-21 post-H4)** : confirmed
  REACHABLE and HARMFUL. Recovery is one line at ctor
  (`hlcWatermark.set(h.hlc())`) ; no consistency check between
  heads/events/envelopes stores. A dangling head from SIGKILL /
  OOMKill (kernel keeps flushing the head WAL page after process
  death) causes next-write parent to reference a non-existent event ;
  chain walk irreversibly broken at the gap ; verifier rejects loudly
  at first audit walk ; no in-tree repair path. K8s OOMKill is the
  dominant trigger in containerized deployments — rare-but-routine
  over continuous service operation. **F1 SHOULD ship before any
  customer production deployment.**

- **Trigger to revisit** : ANY of (i) reported chain corruption from
  a production incident, (ii) the operator commits to addressing
  durability holistically as part of a v0.5 cut, (iii) regulators
  ask about durability guarantees during evidence audit. **PRODUCTION
  GATE : F1 should land before first customer prod deployment per
  the 2026-05-21 reachability RECON.**
- **Preimage** : NOT touched by F1. The fix is in write ordering, not
  in what's signed.
- **Rough cost** : F1 ~ 1 day (reorder + bound events() + tests +
  fresh-clone verify across CLI/SDK consumers). F3 ~ 1 week.
