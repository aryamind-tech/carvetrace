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

## Schema migration

Liquibase changeset `carvetrace-outbox-2-integrity-mac` in
`db/changelog/carvetrace-outbox.xml` adds the `integrity_mac BLOB`
column. Rows inserted before the migration receive `NULL` ; the
calculator's `isLegacy` helper treats both `NULL` and all-zero values as
legacy and skips verification on them. Backfilling those rows requires
re-running the rotation procedure with the existing secret.

## Metrics

- `carvetrace_outbox_tampered_total` — Counter. Increments each time the
  scheduler detects a MAC mismatch.

Standard outbox metrics (`carvetrace_outbox_published_total`,
`_publish_duration_seconds`, `_pending_count`) keep their existing
semantics ; rows that fail integrity verification do NOT count as
"failed publication" — they are a distinct outcome.
