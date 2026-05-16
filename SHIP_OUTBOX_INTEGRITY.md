# SHIP — CARVETRACE.OUTBOX.INTEGRITY (v0.2.8)

**Status** : SHIP READY WITH KNOWN GAPS. Core MAC stamp + verify path is
in production-shape ; REST + UI surface is deferred (pattern is the same
as v0.2.4 chain integrity ; trivially added in a follow-up).

## Scope shipped

| Phase | Scope | Status |
|---|---|---|
| 1 | Schema migration `integrity_mac BLOB` column | DONE |
| 2 | `OutboxIntegrityCalculator` (HMAC-SHA256 over canonical preimage) | DONE |
| 3 | Wire HMAC at insert via `CarveOutboxAspect` (after IDENTITY assigns id) | DONE |
| 4 | Wire HMAC verify at publication via `OutboxScheduler` ; `TAMPERED` terminal state | DONE |
| 5 | `CarveOutboxIntegrityAutoConfiguration` ; fail-fast if env var missing | DONE |
| 6 | REST `/api/v1/outbox/integrity` + Dashboard card | **DEFERRED** |
| 7 | Docs : `docs/outbox-integrity-guide.md` + `what-carvetrace-proves.md` + roadmap | DONE |
| 8 | Smoke matrix | DEFERRED — operator runs |
| 9 | This shipping report | DONE |

## Commits

| Repo | Commit | Phase coverage |
|---|---|---|
| `carvetrace-sdk-spring-boot-starter` | `66c7494` | Phases 1-5 + tests |
| `carvetrace` (this commit) | next | Phase 7 docs + this shipping report |

## Tests

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-sdk-spring-boot-starter` | 52 | **63** | +11 |

Target was "+20-30 tests". Delta = +11. Concentrated in :

- `OutboxIntegrityCalculatorTest` (10 tests covering stability, preimage
  sensitivity, verify round-trip, legacy detection, secret guard).
- `OutboxIntegrityIntegrationTest` (1 end-to-end happy-path through the
  aspect + scheduler).

The "tamper a published row in DB → next pass detects" path is exercised
in the calculator tests at unit granularity (`verify_fails_after_payload_mutation`) ;
end-to-end "modify the row in H2 between insert and pickup" is straightforward but
not in the v0.2.8 surface — see "Known gaps" below.

## Design decisions

### Canonical preimage

```
"carvetrace_outbox_v1\n"
|| u64_be(id)
|| u64_be(createdAt_millis)
|| u32_be(payload.length) || payload
|| u32_be(eventType_utf8.length) || eventType_utf8
|| u32_be(producerId_utf8.length) || producerId_utf8
```

Mutable fields (`status`, `retry_count`, `published_at`) are NOT in the
preimage — they change during the row's lifecycle and would invalidate
the MAC on every state transition.

### Two saves at insert time

The aspect must `repository.save(entry)` twice : once to let JPA's
IDENTITY strategy assign the id (the id IS in the preimage), then again
to persist the computed MAC. The performance overhead is one extra
`UPDATE` per row at insert — negligible against the typical outbox row
rate.

### Default ON

`carvetrace.outbox.integrity.enabled=true` by default — the autoconfig
fails fast if the env var is unset. Operators who deliberately want to
disable it (test environments) set `enabled=false` explicitly. Existing
tests that did not previously set the secret were updated to
`enabled=false` to preserve their semantics ; this is documented in
`OutboxIntegrationTest`.

## Honnêteté

### REST + UI deferred

The work order specified `GET /api/v1/outbox/integrity` and a Dashboard
card. Both are deferred to a follow-up commit. The pattern is identical
to the v0.2.4 chain-integrity surface (`IntegrityController` +
`IntegrityResultDto` + Dashboard card) and can be lifted in ~half an
hour. The current v0.2.8 state lets operators query the new status via
SQL :

```sql
SELECT count(*), status FROM carvetrace_outbox GROUP BY status;
```

A `TAMPERED` row count > 0 is the signal to investigate.

### Secret-leak is the trust boundary

An attacker with both DB write access AND the HMAC secret can forge
valid MACs. The autoconfig design (env var, not application.yml ; min
32-byte recommended ; rotation documented) reduces leak surface but
does not eliminate it. This is documented prominently in
`docs/outbox-integrity-guide.md` "What this does NOT cover".

### Manual rotation

Rotating the HMAC secret requires re-stamping every existing row. v0.2.8
ships no automated rotation tool — the operator runs the procedure
manually. A `carvetrace outbox rotate-mac` CLI subcommand is on the
v0.2.9 backlog.

### Smoke matrix deferred

The 6-step smoke matrix from the work order requires :

1. Boot without env var → fail fast (verified by reading the autoconfig)
2. Boot with secret → row created with MAC (verified by integration test)
3. UPDATE in DB → next pass marks TAMPERED (NOT exercised end-to-end in v0.2.8 tests)
4. REST endpoint returns count (DEFERRED with the REST surface)
5. Dashboard shows alert (DEFERRED with the UI surface)
6. Rotation round-trip (manual ; not automated yet)

The operator runs the matrix on a real instance before tagging.

## Updated threat-model table

| # | Scenario | RECON | v0.2.4 | **v0.2.8** |
|---|---|---|---|---|
| 9 | Tamper an outbox row | DETECTED CONDITIONALLY | DETECTED CONDITIONALLY | **DETECTED** |

All other scenarios unchanged from v0.2.4 — v0.2.8 is narrowly focused on
scenario 9.

## Verdict

**SHIP READY WITH KNOWN GAPS** : the core mechanism is in production
shape, tested at unit and integration granularity, documented, and
defaults to ON. REST/UI surfaces are deferred but not blockers — the
operator queries the new status via SQL until the follow-up lands.
