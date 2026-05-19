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
