# SHIP — CARVETRACE.OUTBOX.MIGRATION.HARDEN

**Date** : 2026-05-16
**Verdict** : `SHIP READY WITH KNOWN DEFERRALS`
**Scope of WO** : close G1 + G2 from `SHIP_OUTBOX_MIGRATION_CHECK.md`.
G4 (rollback) was the optional extension — included because trivial (< 5 lines).
G3, G5, G6 remain open by design (out of scope).

---

## Phase summary

| Phase | Subject | Repo | Commit | Tests delta |
|---|---|---|---|---|
| 1 | OutboxSchemaPrecondition bean + autoconfig wire + 4 tests | carvetrace-sdk-spring-boot-starter | **e791698** (+ partial **4639720**, see note) | +4 |
| 2 | OutboxChangelogIntegrationTest + test-scope liquibase-core + global spring.liquibase.enabled=false for tests | carvetrace-sdk-spring-boot-starter | **918cd8a** | +4 (one skipped) |
| 3 | Explicit `<rollback>` on changeSet 2 + activate the skipped rollback test | carvetrace-sdk-spring-boot-starter | **ed08024** | +0 (1 skipped → active) |
| 4 | Docs : Schema setup / Migrating from legacy / Testing your integration | carvetrace (meta) | **a6e1627** | n/a |
| 5 | This ship report | carvetrace (meta) | (this commit pending) | n/a |

**Total tests delta** : starter **90 → 98 (+8 net, all active)**. Pre-work baseline was 90 (Phase 1 of CARVETRACE.OUTBOX.MIGRATION.HARDEN baseline) — this differs from the "71" recorded in `SHIP_OUTBOX_MIGRATION_CHECK.md` because the parallel operator session committed TSA-series tests (`TsaHealthIndicatorTest`, expanded `TsaAnchorSchedulerHardenTest`, etc.) between the two work orders. The +8 contribution from THIS work order is entirely owned by OutboxSchemaPreconditionTest (+4) and OutboxChangelogIntegrationTest (+4).

---

## Per-gap status

| Gap | Status | Resolution |
|---|---|---|
| **G1** — Operator wiring not auto-discovered | **RESOLVED** | `OutboxSchemaPrecondition` runs at boot (`@PostConstruct` on bean conditional on `DataSource` + `carvetrace.outbox.schema-precondition.enabled=true` matchIfMissing). Probes `SELECT integrity_mac FROM carvetrace_outbox LIMIT 1`. Three outcomes : INFO (OK), WARNING (table absent — first boot), SEVERE + `OutboxSchemaNotReadyException` (column absent — operator forgot to wire changelog). Message text is operator-actionable : points at the bundled changelog path, gives 2 example wirings, mentions the opt-out property. Commits **e791698** + **4639720** (see note below). |
| **G2** — Changelog never exercised in CI | **RESOLVED** | `OutboxChangelogIntegrationTest` (4 tests) loads `db/changelog/carvetrace-outbox.xml` via Liquibase Java API against H2 in-memory. Tests : (1) from-scratch apply produces full schema, (2) re-apply on simulated v1 schema adds only the integrity_mac column and preserves legacy rows as `isLegacy=true`, (3) explicit rollback drops the column and leaves v1 surface intact, (4) update is idempotent. liquibase-core 4.25.1 added in `<scope>test</scope>` only — NOT a runtime dep of the starter. Commit **918cd8a**. |
| **G4** — No `<rollback>` on changeSet 2 (optional ext.) | **RESOLVED** | Added `<rollback><dropColumn tableName="carvetrace_outbox" columnName="integrity_mac"/></rollback>` to changeSet `carvetrace-outbox-2-integrity-mac`. 3 lines of XML. Activated previously-skipped Test 3 of `OutboxChangelogIntegrationTest` which now exercises `liquibase.rollback(1, ...)`. Commit **ed08024**. |

---

## Honnêteté

### Phase 1 commit split (process gap, not technical)

The Phase 1 work created 5 files in the starter. **Two of them** (`OutboxSchemaNotReadyException.java`, `CarveOutboxSchemaPreconditionProperties.java`) were accidentally absorbed into the parallel operator commit `4639720 feat(tsa): scheduler dispatches chain-mode vs file-mode (TSA.ANCHOR.IN.CHAIN Phase 2)` because that parallel session used `git add -A` between my `Write` of the files and my own `git add`. End state of the working tree is correct — file content matches my Write verbatim — but Phase 1's content is now spread across two commits (`4639720` for the 2 small types, `e791698` for the bean + autoconfig wire + tests). No data loss, no behaviour drift ; just a cleanliness violation of the "one commit per phase" rule.

### Test-scope Liquibase activates Spring Boot autoconfig

Adding `liquibase-core` in `<scope>test</scope>` puts it on the test classpath, which makes Spring Boot's `LiquibaseAutoConfiguration` activate in every `@SpringBootTest`. By default it looks for `classpath:/db/changelog/db.changelog-master.yaml` which doesn't exist in this project, so context startup fails for the existing integration tests (`OutboxIntegrationTest`, `ProducerRegisteredIntegrationTest`, etc.). Mitigation : `src/test/resources/application.properties` sets `spring.liquibase.enabled=false` globally for tests. `OutboxChangelogIntegrationTest` is unaffected because it uses the Liquibase Java API directly, not Spring Boot. This is documented in Phase 2's commit message.

### G3 — Test E2E "legacy row → publication skip" — partially covered

`OutboxIntegrityIntegrationTest` (pre-existing) does NOT exercise a legacy zero-MAC row going through the scheduler's `isLegacy` skip branch. My new `OutboxChangelogIntegrationTest.changelog_adds_integrity_mac_column_to_pre_existing_v1_schema` covers the SCHEMA side : it inserts a legacy row, runs the migration, asserts `OutboxIntegrityCalculator.isLegacy(entry)` returns true for a NULL-MAC row. But the full Spring Boot end-to-end ("legacy row from migration → OutboxScheduler picks it up → publishes WITHOUT calling integrity.verify()") is still not exercised in CI. Note for future work — out of scope for THIS WO per the anti-patterns ("Ne pas modifier OutboxIntegrityCalculator.isLegacy()").

### G5 — Column type `BLOB` vs `BINARY(32)` — cosmetic deferral

The changelog still uses `BLOB` (variable-length) for `integrity_mac`. The application enforces exactly 32 bytes via `OutboxIntegrityCalculator.MAC_LENGTH`. A future column-tightening would require a data-migration step (re-validate all existing MACs ARE 32 bytes before applying the `BINARY(32) NOT NULL` constraint). Explicitly listed in the work order's anti-patterns as out of scope.

### G6 — `intended_after` JPA-vs-DB inconsistency — cosmetic deferral

`OutboxEntry.java:72` constructor sets `intendedAfter = new byte[0]` ; the changelog declares the column nullable. The JPA default never produces `NULL` in practice. Cosmetic — no operational impact. Out of scope.

### Hibernate naming-strategy reliance

The starter relies on Hibernate's default snake_case naming for the `integrityMac` field → `integrity_mac` column. If a consumer overrides `spring.jpa.hibernate.naming.physical-strategy` to something non-snake-case, the precondition probe will still hit `integrity_mac` (hardcoded in the SQL) but Hibernate will map to a different column name and the runtime insert path will fail. This was the existing implicit contract before this WO — not regressed, not strengthened. Note for the future.

---

## Outstanding

Items NOT in scope of this WO :

| # | Item | Owner |
|---|---|---|
| G3 | Full E2E test of legacy row through OutboxScheduler.publish | Future test work |
| G5 | Tighten `integrity_mac` column type to `BINARY(32) NOT NULL` | Future changelog (with data-migration step) |
| G6 | Resolve `intended_after` nullable/byte[0] inconsistency | Cosmetic ; can be left as-is |
| — | Add `LiquibaseAutoConfiguration` exclude to existing `@SpringBootTest` properties to avoid relying on the global `spring.liquibase.enabled=false` mitigation | Future cleanup |

---

## Files changed (this WO, owned by these phases)

### carvetrace-sdk-spring-boot-starter
- NEW : `src/main/java/com/carvetrace/sdk/pro/spring/outbox/OutboxSchemaPrecondition.java`
- NEW : `src/main/java/com/carvetrace/sdk/pro/spring/outbox/OutboxSchemaNotReadyException.java` *(absorbed into 4639720 — see note above)*
- NEW : `src/main/java/com/carvetrace/sdk/pro/spring/outbox/CarveOutboxSchemaPreconditionProperties.java` *(absorbed into 4639720)*
- MOD : `src/main/java/com/carvetrace/sdk/pro/spring/outbox/CarveOutboxAutoConfiguration.java` (wire precondition bean, add `CarveOutboxSchemaPreconditionProperties` to `@EnableConfigurationProperties`)
- MOD : `src/main/resources/db/changelog/carvetrace-outbox.xml` (add `<rollback>` to changeSet 2)
- NEW : `src/test/java/com/carvetrace/sdk/pro/spring/outbox/OutboxSchemaPreconditionTest.java` (4 tests)
- NEW : `src/test/java/com/carvetrace/sdk/pro/spring/outbox/OutboxChangelogIntegrationTest.java` (4 tests)
- NEW : `src/test/resources/application.properties` (`spring.liquibase.enabled=false`)
- MOD : `pom.xml` (add liquibase-core 4.25.1 test scope)

### carvetrace (meta)
- MOD : `docs/outbox-integrity-guide.md` (3 new sections : Schema setup / Migrating from a legacy schema / Testing your integration ; doc grew 126 → 270 lines)
- NEW : `SHIP_OUTBOX_MIGRATION_HARDEN.md` (this file)

**No file outside the explicit scope was modified**. `OutboxEntry`, `OutboxIntegrityCalculator`, `OutboxScheduler`, `CarveOutboxAspect` are untouched per the hard rules.

---

## Tag

No tag posted (operator-driven — consistent with the rest of the tamper series : `v0.2.x-...` tags remain ready-to-place after smoke matrix).

A natural tag for this WO would be `v0.2.8-outbox-migration-harden` to land alongside the pending `v0.2.8-outbox-integrity` tag, but this is operator decision (see the existing pattern in `SHIP_OUTBOX_INTEGRITY.md` and `SHIP_TSA_SCHEDULER_HARDEN.md`).

**Fin.**
