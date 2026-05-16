# Outbox row-integrity (v0.2.8 — CARVETRACE.OUTBOX.INTEGRITY)

Closes scenario 9 from `RECON_TAMPER_PROTECTIONS.md` : tamper with an
outbox row in the database between insert and publication.

## Mechanism

Every `OutboxEntry` row carries an HMAC-SHA256 (`integrity_mac` column,
32 bytes) over a canonical preimage :

```
"carvetrace_outbox_v1\n"
|| u64_be(id)
|| u64_be(createdAt_millis)
|| u32_be(payload.length) || payload
|| u32_be(eventType_utf8.length) || eventType_utf8
|| u32_be(producerId_utf8.length) || producerId_utf8
```

The HMAC is stamped by `CarveOutboxAspect` immediately after the JPA
insert assigns the row's identity. The `OutboxScheduler` re-verifies it
before each publication attempt :

| Row state | Behavior |
|---|---|
| MAC valid | Publish normally |
| MAC mismatch | Mark `TAMPERED`, log ERROR, publish `OutboxIntegrityViolationEvent`, DO NOT publish downstream |
| MAC all-zero (legacy row from pre-v0.2.8) | Skip integrity check, publish normally (operator backfills) |

`TAMPERED` is a terminal status — the scheduler never picks the row up
again. Investigation is a human task.

## Schema setup

The starter ships a Liquibase changelog at
`classpath:/db/changelog/carvetrace-outbox.xml`. It contains two
changeSets :

| ID | Action |
|---|---|
| `carvetrace-outbox-1` | `createTable carvetrace_outbox` (v0.1.1 columns + `(status, created_at)` index) |
| `carvetrace-outbox-2-integrity-mac` | `addColumn integrity_mac BLOB` (v0.2.8 ; has an explicit `<rollback><dropColumn/></rollback>`) |

**The starter does NOT declare `liquibase-core` as a runtime
dependency.** The SDK stays framework-agnostic about migrations ;
consumer applications wire the changelog into their own setup.

### Option 1 — include in a master Liquibase changelog (recommended)

Add to your application's master changelog (typically
`src/main/resources/db/changelog/db.changelog-master.yaml` or `.xml`) :

```xml
<include file="db/changelog/carvetrace-outbox.xml"
         relativeToChangelogFile="false"/>
```

Spring Boot's `LiquibaseAutoConfiguration` picks up the master changelog
at boot and applies both changeSets before the application beans start.

### Option 2 — apply the changelog directly via the Liquibase CLI

For deployments that manage schema out-of-band :

```bash
liquibase \
  --changeLogFile=db/changelog/carvetrace-outbox.xml \
  --url=jdbc:postgresql://localhost:5432/myapp \
  --username=... --password=... \
  update
```

### Boot-time precondition

When `carvetrace.outbox.enabled=true` (default), the starter registers
an `OutboxSchemaPrecondition` bean. At boot it probes the schema with :

```sql
SELECT integrity_mac FROM carvetrace_outbox LIMIT 1
```

| Probe outcome | Behaviour |
|---|---|
| Column present | Log INFO `schema verified`, continue. |
| Table absent | Log WARNING (first-boot scenario), continue. The outbox aspect will fail at first insert until the schema is in place. |
| Column absent | Log SEVERE with an operator-actionable message AND throw `OutboxSchemaNotReadyException` — **boot aborts**. Common cause : a pre-v0.2.8 deployment that did not include `carvetrace-outbox.xml` in its master changelog. |

Opt out of the precondition (e.g. for legacy deployments that manage
schema entirely externally) :

```yaml
carvetrace:
  outbox:
    schema-precondition:
      enabled: false
```

## Configuration

```yaml
carvetrace:
  outbox:
    enabled: true
    integrity:
      enabled: true                              # default true (on-by-default)
      hmac-secret-env: CARVETRACE_OUTBOX_HMAC    # name of env var holding the secret
```

The HMAC secret is read from the configured env var at boot. **Boot fails
fast** if integrity is enabled but the env var is unset or empty — the
autoconfig refuses to silently disable integrity protection because of a
missing secret.

Generate a strong secret :

```bash
openssl rand -base64 32 > /etc/carvetrace/outbox-hmac.secret
chmod 600 /etc/carvetrace/outbox-hmac.secret
# Inject into the process via systemd EnvironmentFile or container secret.
```

The autoconfig accepts secrets of at least 16 bytes ; 32 bytes is the
recommended minimum.

## Secret rotation

The HMAC secret is **producer-local** — it never leaves the producer
process and is not embedded in any published artefact. Rotating it
invalidates every existing row's MAC. The rotation procedure :

1. Take the producer offline (or pause the scheduler via
   `carvetrace.outbox.enabled=false` and a hot reload).
2. With the **old** secret, re-verify every row and re-stamp it with the
   **new** secret. A standalone migration tool will land alongside this
   feature — for v0.2.8, operators run the migration via a one-shot
   Spring Boot CLI app or a SQL re-import.
3. Update the env var, restart the producer.

For v0.2.8, the rotation procedure is **manual**. A dedicated
`carvetrace outbox rotate-mac` CLI subcommand is on the v0.2.9 roadmap.

## Operator response to TAMPERED rows

If `carvetrace_outbox_tampered_total` reaches non-zero or an
`OutboxIntegrityViolationEvent` fires :

1. **Do not** delete the affected rows. They are evidence.
2. Pull the row, the preceding rows, and the application logs around
   the row's `createdAt` for forensic review.
3. Check whether the database server itself has been compromised
   (root cause is usually one of : DB hijack, application bug that
   bypassed the aspect, or HMAC secret leak).
4. If the leak is confirmed, rotate the HMAC secret (see above) **and**
   investigate why the attacker had write access to the outbox table in
   the first place.

## What this does NOT cover

* **Secret compromise.** An attacker with both DB write access AND the
  HMAC secret can forge valid MACs. Keep the secret out of the DB and
  away from the application user.
* **Producer-process compromise.** An attacker who controls the producer
  can simply ask the aspect to stamp a forged row. This protects against
  *post-insertion* tampering at the database layer, not against
  pre-insertion forgery in the application.
* **Schema drift.** Adding columns to `carvetrace_outbox` does not
  invalidate existing MACs (they are computed over the canonical
  preimage, not the table row).

For threat models that require defending against producer-key compromise,
combine outbox integrity with external anchor publishing (v0.2.7) and
chain self-verification (v0.2.4).

## Migrating from a legacy schema

When the `carvetrace-outbox-2-integrity-mac` changeSet runs against a
table that already contains rows (a pre-v0.2.8 deployment migrating
in-place), the new `integrity_mac` column is added with `NULL` for every
existing row — the changeSet does not specify a default value.

`OutboxIntegrityCalculator.isLegacy(entry)` recognises these rows as
*legacy* :

```java
public static boolean isLegacy(OutboxEntry entry) {
    byte[] mac = entry.getIntegrityMac();
    return mac == null || mac.length != MAC_LENGTH || Arrays.equals(mac, ZERO_MAC);
}
```

The `OutboxScheduler` consults this helper before each integrity check :

```java
if (integrity != null && !OutboxIntegrityCalculator.isLegacy(entry)) {
    // ... verify MAC, mark TAMPERED on mismatch ...
}
```

so legacy rows continue to flow through the publication path without
being verified. Every row written by the v0.2.8 aspect carries a real
MAC and is verified normally.

**There is no automatic backfill** : legacy rows stay legacy until an
operator runs the rotation procedure (see "Secret rotation" above) with
the existing secret to re-stamp every row with a fresh MAC. The
trade-off is deliberate :

* A silent automatic backfill at boot would invent MACs for rows the
  v0.2.8 aspect never touched — defeating the integrity property for
  those rows.
* Forcing operators to run an explicit rotation step makes the
  legacy-vs-protected boundary visible in operational tooling
  (`carvetrace_outbox_tampered_total`, dashboards, audit log).

## Testing your integration

The starter ships `OutboxChangelogIntegrationTest` (test scope only)
which exercises the bundled changelog end-to-end via the Liquibase Java
API. Consumer applications should add a similar smoke test in their own
suite to verify that **their master changelog actually includes**
`carvetrace-outbox.xml` — a missing `<include>` is the #1 cause of
`OutboxSchemaNotReadyException` at production boot.

Minimal example using Testcontainers (PostgreSQL) :

```java
@Test
void master_changelog_includes_carvetrace_outbox() throws Exception {
    try (PostgreSQLContainer<?> pg =
            new PostgreSQLContainer<>("postgres:16-alpine")) {
        pg.start();
        DataSource ds = dataSourceFor(pg);

        try (Connection conn = ds.getConnection()) {
            Database database =
                    DatabaseFactory.getInstance()
                            .findCorrectDatabaseImplementation(new JdbcConnection(conn));
            try (Liquibase liquibase =
                    new Liquibase(
                            "db/changelog/db.changelog-master.xml",
                            new ClassLoaderResourceAccessor(),
                            database)) {
                liquibase.update(new Contexts(), new LabelExpression());
            }
        }

        try (Connection conn = ds.getConnection();
                Statement s = conn.createStatement();
                ResultSet rs = s.executeQuery(
                        "SELECT integrity_mac FROM carvetrace_outbox LIMIT 1")) {
            // no rows is fine — what matters is the SELECT succeeds with no
            // "column not found" SQL error.
        }
    }
}
```

The H2 in-memory variant (`jdbc:h2:mem:...;DB_CLOSE_DELAY=-1;MODE=PostgreSQL`)
works for projects that don't ship Docker in CI ; trade off a real
production dialect against fast feedback.

## Metrics

- `carvetrace_outbox_tampered_total` — Counter. Increments each time the
  scheduler detects a MAC mismatch.

Standard outbox metrics (`carvetrace_outbox_published_total`,
`_publish_duration_seconds`, `_pending_count`) keep their existing
semantics ; rows that fail integrity verification do NOT count as
"failed publication" — they are a distinct outcome.
