# DEFERRALS_RECON

Factual state of the 4 deferrals listed in the
`CARVETRACE.SERIES.DEFERRALS.COMPLETE` work order, sourced from
the 4 shipping reports + direct codebase inspection. No
recommendations.

## Deferral A — Multiparty .ctp verifier ports + cross-impl fixtures

### Source (`carvetrace/SHIP_MULTIPARTY_VERIFY_WIRE.md`)

The ship report's "Deferred" section reads :

> The .ctp verifiers (Java `CtpVerifier`, Python, WASM) do NOT currently
> re-walk per-event multi-party signatures — they verify the .ctp internal
> structure + the producer's overall signature on the canonical preimage.
> Wiring `MultiPartySignatureVerifier` into them is a larger architectural
> shift than the v0.2.6 ship can absorb : the .ctp format does not embed
> per-event signatures (per project memory `project_ctp_architecture.md`),
> so the .ctp verifier would need to either accept the live chain alongside
> the .ctp, or the .ctp format would need to grow per-event signature blobs.

### Codebase state

* **Java `MultiPartySignatureVerifier`** at
  `carvetrace-verify/src/main/java/com/carvetrace/verify/chain/MultiPartySignatureVerifier.java`
  exists with `verify(CarveEvent, Function<byte[], PublicKey>)`. Wired
  by v0.2.6 into `ChainIntegrityChecker` (live chain), NOT into
  `CtpVerifier`.
* **Python `orchestrator.py`** at
  `carvetrace-verify-python/carvetrace_verify/verify/orchestrator.py:39–83`
  implements the 17-step `.ctp` verification per `CTP_SPECIFICATION.md` §7.
  Does NOT iterate per-event signatures because the `.ctp` does not
  carry them.
* **Python multi-party canonical** : `preimage_multi_party` +
  `event_hash_multi_party` already implemented at
  `carvetrace-verify-python/carvetrace_verify/canonical/preimage.py:133+`.
* **WASM `verifier.rs`** at
  `carvetrace-verify-wasm/src/verifier.rs` — same pattern as Python : .ctp
  structural + signature, no per-event walk.
* **WASM multi-party canonical** : already present at
  `carvetrace-verify-wasm/src/canonical.rs:14–73` (preimage + hash machinery).

### Cross-impl multi-party fixtures

* `carvetrace-verify-python/tests/fixtures/multi-party-vectors.json` :
  3 vectors (`C-required-all-2-of-2`, `D-threshold-3-of-5`,
  `E-tampered-multisig-cosigner-bytefllip`). Tests at
  `carvetrace-verify-python/tests/test_multi_party_vectors.py`.
* **No** `.ctp` fixtures specifically for multi-party events are present
  in `carvetrace-verify-python/tests/corpus/valid/` or
  `carvetrace-verify-wasm/tests/fixtures/`. The corpus files
  (V01–V09, T01–T20) are single-party only.

### Architectural observation (factual, no recommendation)

The `.ctp` format does not embed per-event signatures. The Java
production wiring (v0.2.6) sits in `ChainIntegrityChecker` against the
live chain (RocksDB `Iterator<CarveEvent>`), not in the `.ctp` verifier.
"Port the multi-party verifier to .ctp Python/WASM" as worded in the
deferral requires either (a) changing the .ctp format — explicitly forbidden
by the work order's hard rules — or (b) accepting a live chain alongside the
.ctp. Neither Python `orchestrator.verify(buf, trust_fingerprints)` nor WASM
`verify(buf)` accepts a live-chain side-channel today.

The closure that stays in scope : extend the existing
`multi-party-vectors.json` from 3 to 6 vectors (3 valid + 3 tampered at
the canonical-preimage layer) and confirm Python + WASM produce
byte-identical `preimage_hex` + `expected_hash` for all 6. This is the
"cross-impl harness on 6 fixtures" piece of the deferral. The .ctp-level
"port" piece is architecturally infeasible without scope extension.

## Deferral B — Incremental persistence

### Source (`carvetrace/SHIP_SELFVERIFY_WIRE.md`)

> Incremental verification : The work order specifies "Exécutions
> suivantes : incremental check depuis `lastCheckedSeq` (stocké en mémoire
> pour cette version)". The v0.2.4 scheduler currently runs a **full**
> check on every tick. The incremental state needs both `lastCheckedSeq`
> AND `lastCheckedHash` to safely resume mid-chain.

### Codebase state

* `ChainIntegrityScheduler.lastResult` at
  `carvetrace-sdk-spring-boot-starter/src/main/java/com/carvetrace/sdk/pro/spring/integrity/ChainIntegrityScheduler.java:37`
  is an `AtomicReference<IntegrityCheckResult>` — in-memory only.
* No persisted `lastCheckedSeq` exists anywhere. `IntegrityCheckResult`
  carries `firstDivergenceSeq` (-1 on success) but not a positive
  "highest verified seq".
* `ChainIntegrityChecker.checkRange(fromSeq, toSeq, expectedParent)` exists
  at `ChainIntegrityChecker.java:96–101` — already supports incremental
  starts when given the right `expectedParent`.
* No RocksDB column family for the integrity scheduler exists. The
  starter has no direct RocksDB dep ; the scheduler today operates
  through the application-supplied `Supplier<Iterator<CarveEvent>>`
  bean (`carveTraceChainEventsSupplier`) only.

### Expected persistence interface

The work order specifies "column family dédiée dans RocksDB (cohérent
avec le pattern RocksDbChainHeadStore), pas de nouvelle DB. Une seule
entrée (producer_id, last_checked_seq, last_checked_at)."

But the starter does NOT depend on `carvetrace-sdk-adapter-rocksdb`. The
v0.2.4 wiring intentionally stayed adapter-agnostic. Closing this
deferral cleanly without adding the adapter dependency means : define an
SPI in the starter (`IntegrityStateStore` with read / write / clear
methods) and an in-memory default. The application supplies a RocksDB-
backed implementation if it wants persistence ; the starter ships the
in-memory default + a clear extension point.

## Deferral C — Outbox-integrity REST + UI

### Source (`carvetrace/SHIP_OUTBOX_INTEGRITY.md`)

> The work order specified `GET /api/v1/outbox/integrity` and a Dashboard
> card. Both are deferred to a follow-up commit. The pattern is identical
> to the v0.2.4 chain-integrity surface.

### Codebase state

* **No** `OutboxIntegrityController` exists in
  `carvetrace-cli/src/main/java/com/carvetrace/cli/server/controller/`.
* **No** outbox-integrity service or DTO exists in the server.
* `OutboxRepository` (the JPA repository) is in the starter ; the CLI
  server does not currently depend on the starter (per the architectural
  finding in `SHIP_SELFVERIFY_WIRE.md`). The CLI server has no direct
  access to the outbox table today.
* The Dashboard at `carvetrace-ui-web/src/pages/Dashboard.tsx` does not
  reference outbox status.

### Response shape

The shipping report sketches the expected shape but does not document
it formally. Per the work order :

> Response : counts par status (PENDING, PUBLISHING, PUBLISHED, FAILED,
> TAMPERED), last TAMPERED timestamp, last 24h breakdown.

### Important scope note

The `OutboxRepository` is JPA, requiring `EntityManager` on the
classpath. The CLI server's pom does NOT currently include the JPA
starter or the outbox starter as a dependency — the v0.2.8 outbox surface
lives entirely in the starter, intended for embedding into the customer's
own Spring Boot producer app. Wiring an `OutboxIntegrityController` into
the CLI server requires either (a) adding the outbox starter as a CLI
dep (with its JPA transitive baggage) or (b) shipping the REST endpoint
inside the starter itself. The work order does not specify which path.

## Deferral D — TsaHealthIndicator

### Source (`carvetrace/SHIP_TSA_SCHEDULER_HARDEN.md`)

> Phase 2 (`TsaHealthIndicator` Spring Actuator bean) — DEFERRED.

### Codebase state

* **No** `TsaHealthIndicator` exists. Grep for the type name returns zero
  hits.
* The underlying metrics ARE emitted by v0.2.9 `TsaAnchorScheduler` :
  `carvetrace_tsa_anchor_consecutive_failures` (Gauge),
  `carvetrace_tsa_anchor_gap_seconds` (Gauge),
  `carvetrace_tsa_anchor_escalation_total{reason}` (Counter), plus
  `carvetrace_tsa_anchor_age_seconds` from `TsaAnchorService`.
* The scheduler tracks in-memory `consecutiveFailures` (AtomicInteger)
  and `lastSuccessfulAnchorAt` (AtomicReference<Instant>) — but neither
  has a public accessor on the bean today. Adding accessors is the
  minimum needed to wire a `HealthIndicator`.
* Spring Boot Actuator's `HealthIndicator` interface is on the classpath
  in test scope (`spring-boot-starter-test` and the actuator-autoconfigure
  test scope dep at `carvetrace-sdk-spring-boot-starter/pom.xml:192–`).
  For a runtime `HealthIndicator` bean, actuator must be on the runtime
  classpath of the consuming application — the starter conditions the
  bean on `@ConditionalOnClass(HealthIndicator.class)` so absent the
  dep, no bean is registered.

## Summary of in-scope work

| Deferral | Scope in this work order |
|---|---|
| A.1 (Python) | Extend `multi-party-vectors.json` from 3 to 6 vectors ; Python + WASM stay byte-identical on the new 3. The "port the multi-party verifier to .ctp Python" framing is architecturally infeasible without .ctp format changes ; document in the ship report. |
| A.2 (WASM/Rust) | Same as A.1 — confirm cross-impl on 3 new vectors. |
| A.3 (6 fixtures) | The 6 fixtures = the 6 multi-party-vectors.json entries (3 existing + 3 new). Not separate `.ctp` files. |
| A.4 (harness) | The harness is the existing `test_multi_party_vectors.py` + the WASM `tests/multi_party_vectors.rs`. Extending both to cover all 6 vectors. |
| B (persistence) | New `IntegrityStateStore` SPI in starter with in-memory default ; scheduler reads at boot and writes after each successful check. Application supplies a persistent implementation via DI. |
| C (REST + UI) | Ship the `OutboxIntegrityController` + DTO + service **inside the starter** (where JPA is already wired) rather than in the CLI server. UI Dashboard card consumes the new endpoint. This stays in scope and avoids forcing the CLI server to depend on JPA. |
| D (HealthIndicator) | New `TsaHealthIndicator implements HealthIndicator` conditional on Actuator class presence. Add minimal accessors to `TsaAnchorScheduler` for consecutiveFailures + lastSuccessfulAnchorAt. |

Each scope decision is bounded by the hard rules — no .ctp format changes,
no proto changes, no extended adapter dependencies.
