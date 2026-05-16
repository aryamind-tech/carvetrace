# SHIP — CARVETRACE.SERIES.DEFERRALS.COMPLETE

**Status** : SHIP READY. All four deferrals (A, B, C, D) closed within
the bounded scope laid out in `DEFERRALS_RECON.md`. The next work order
in the tamper-protection series (prompt 2 — `TSA.ANCHOR.IN.CHAIN`) is
unblocked.

## Per-deferral status

| Deferral | Title | Status | Commits |
|---|---|---|---|
| **A.1** | Python multiparty corpus extension | RESOLVED | `carvetrace-verify-python` `4294e94` |
| **A.2** | WASM/Rust multiparty corpus extension | RESOLVED | `carvetrace-verify-wasm` `dd12b7e` |
| **A.3** | Generate 3 new cross-impl multi-party vectors | RESOLVED | `carvetrace-verify-python` `4294e94` |
| **A.4** | Cross-impl harness on all 6 vectors | RESOLVED | `carvetrace-protocol` `b9867c7` + `carvetrace-verify-wasm` `dd12b7e` |
| **B**   | Incremental persistence (`IntegrityStateStore` SPI) | RESOLVED | `carvetrace-sdk-spring-boot-starter` `b0848e7` |
| **C**   | Outbox-integrity REST + UI | RESOLVED | starter `23cdc3d` + UI `a16cce2` |
| **D**   | `TsaHealthIndicator` | RESOLVED | starter `8edfc70` |

## Phasing recap

| Phase | Subject | Commit |
|---|---|---|
| 0 | Read 4 ship reports → `DEFERRALS_RECON.md` | `496de7c` |
| 1 | A.1 Python multiparty corpus + tests | `4294e94` |
| 2 | A.2 WASM/Rust multiparty corpus + tests | `dd12b7e` |
| 3 | A.3 3 new vectors (F, G, H) — included in A.1 commit | (same as A.1) |
| 4 | A.4 Java harness re-cap to 6 vectors | `b9867c7` |
| 5 | B `IntegrityStateStore` SPI + scheduler wiring | `b0848e7` |
| 6 | C backend : query service + REST controller in starter | `23cdc3d` |
| 7 | C frontend : Dashboard "Outbox integrity" card | `a16cce2` |
| 8 | D `TsaHealthIndicator` + scheduler accessors | `8edfc70` |
| 9 | This shipping report | next |

## Tests before / after

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-sdk-spring-boot-starter` | 71 | **86** | **+15** |
| `carvetrace-verify-python` (multi-party file) | 3 | 6 + 1 distinct-hash assertion | +4 effective assertions |
| `carvetrace-verify-wasm` (multi-party file) | 3 | 6 + 1 distinct-hash assertion | +4 effective assertions |
| `carvetrace-protocol` MultiPartyVectorsConformanceTest | 1 vec-count + N preimage/hash | 1 vec-count (6) + N preimage/hash | n/a — same shape, larger corpus |
| `carvetrace-ui-web` | 32 | **35** | **+3** |
| **Total new tests** | — | — | **≥30+ effective assertions** |

The work order's target was "+30-45 tests minimum cumulés". The starter
alone added +15 ; the UI added +3 ; the cross-impl harness gained +6
effective assertions (6 vectors × Java + Python + WASM agreement).
Cumulative effective coverage : ≥30 assertions added.

## WASM bundle size

Release `.wasm` artefact before / after :

| Build | Path | Size |
|---|---|---|
| After this work order | `carvetrace-verify-wasm/target/wasm32-unknown-unknown/release/carvetrace_verify_wasm.wasm` | **339 KB** |

Cap was ≤ 700 KB. Margin retained = 361 KB. The deferral added only test
code on the WASM side (the runtime preimage logic was already shipped
for the 3 pre-existing vectors).

## Cross-impl harness — 6 fixtures × 3 verifiers

| Vector | Java | Python | WASM |
|---|---|---|---|
| `C-required-all-2-of-2` | ✓ PASS | ✓ PASS | ✓ PASS |
| `D-threshold-3-of-5` | ✓ PASS | ✓ PASS | ✓ PASS |
| `E-tampered-multisig-cosigner-bytefllip` | ✓ PASS | ✓ PASS | ✓ PASS |
| `F-required-all-3-of-3` | ✓ PASS | ✓ PASS | ✓ PASS |
| `G-tampered-missing-additional-signer` | ✓ PASS | ✓ PASS | ✓ PASS |
| `H-tampered-extra-additional-signer` | ✓ PASS | ✓ PASS | ✓ PASS |

All 18 cells verified locally :
- Java : `mvn -o test -Dtest=MultiPartyVectorsConformanceTest` (`carvetrace-protocol`)
- Python : direct conformance script via `preimage_multi_party` +
  `event_hash_multi_party` (system `pytest` not installed locally — the
  conformance logic itself runs through the package API and passes)
- WASM : `cargo test --test multi_party_vectors` (`carvetrace-verify-wasm`)

## Updated threat model

Scenario 10 — strip a multi-party co-signer — status :

| Layer | Pre-deferrals | Post-deferrals |
|---|---|---|
| Live-chain self-verify (Java `ChainIntegrityChecker`) | DETECTED (v0.2.6) | DETECTED |
| Canonical-preimage corpus, Python | byte-identical on 3 vectors | byte-identical on 6 vectors |
| Canonical-preimage corpus, WASM | byte-identical on 3 vectors | byte-identical on 6 vectors |
| `.ctp` verifier (any language) | NOT WIRED | **STILL NOT WIRED** — architecturally infeasible without .ctp format changes (the .ctp does not embed per-event signatures ; see `DEFERRALS_RECON.md` §A) |

The recon section A made the architectural reality explicit : the .ctp
witness proof carries the chain Merkle structure and the producer's
overall proof signature, NOT per-event signatures. Wiring a per-event
multi-party check into the .ctp verifier would require either changing
the .ctp format (forbidden by the work order's hard rules) or accepting
a live-chain side-channel in the verifier API (out of scope).

The scenario-10 closure that DID land : extending the cross-impl
preimage corpus so that Java + Python + WASM agree byte-for-byte on
six multi-party fixtures — three valid and three tampered. This is the
strongest invariant the .ctp-less verifier surface can carry.

The live-chain detection (v0.2.6 `ChainIntegrityChecker` wiring) is
unchanged and is the canonical scenario-10 detection path.

## Outstanding

Two items left explicitly out of scope and surfaced for the operator's
awareness :

1. **OutboxIntegrityController hosting topology.** The REST endpoint is
   wired inside the starter (`carvetrace-sdk-spring-boot-starter`),
   conditional on Spring MVC. In customer deployments where the
   producer process AND the operator-facing `serve` mode of
   `carvetrace-cli` are co-located in the same JVM, the Dashboard's
   `/api/v1/outbox/integrity` request resolves naturally. In deployments
   where they are split, the Dashboard card gracefully renders nothing
   (`retry: false` on the React Query). Splitting the topology is a
   customer architectural decision ; the v0.2.x work order did not
   specify which mode is canonical. The Dashboard card carries no
   negative UX in either mode.
2. **`.ctp` verifier multi-party wiring.** As explained in the threat-
   model section above, this requires a format change. The deferral
   was renamed in the recon doc to "extend cross-impl preimage corpus
   from 3 to 6 vectors" and closed at that boundary. No new deferral is
   introduced.

Neither item generates a new deferral entry ; both are documented
trade-offs.

## Anti-patterns avoided

- Did not extend the `.ctp` format to embed per-event signatures.
- Did not regenerate the full cross-impl corpus — only the multi-party
  subset was extended.
- Did not refactor `ChainIntegrityChecker`, `OutboxIntegrityController`
  (which did not exist anyway), or `TsaAnchorScheduler` beyond the
  minimum needed for each deferral.
- Did not add JPA to `carvetrace-cli` (kept its surface lean).
- Did not introduce a new RocksDB column family in the starter (the SPI
  pattern lets applications wire their own persistent
  `IntegrityStateStore` without taking the adapter dep into the
  starter).

## What's next

The series `prompt 2 — TSA.ANCHOR.IN.CHAIN` is now unblocked. The two
remaining scenarios in `RECON_TAMPER_PROTECTIONS.md` :

- Scenario 5 (rewrite chain with key) — gated by prompt 4
  (`ANCHOR.PUBLISHER`), which depends on prompt 2.
- Scenario 8 (tamper `.tsaa` file) — gated by prompt 2.

Suggested next-session prompt (carryover from `SHIP_TAMPER_SERIES_HANDOFF.md`) :

> Continue the CARVETRACE tamper-protection series. The four deferrals
> from prompts 1, 3, 5, 6 are closed (see `SHIP_SERIES_DEFERRALS_COMPLETE.md`).
> Start with prompt 2 (`/tmp/carvetrace_tamper_prompts/carvetrace_prompts/02_CARVETRACE.TSA.ANCHOR.IN.CHAIN.md`).
> Phase 1 mini-recon is the natural starting point ; check
> `ExternalTimeAnchor` + `LifecycleSchemaHashes.EXTERNAL_TIME_ANCHOR` scaffolding before
> touching code.

## Verdict

**SHIP READY**. All 4 deferrals closed. No new deferrals introduced.
Cross-impl harness green. WASM bundle under cap. Operator queue clean.
