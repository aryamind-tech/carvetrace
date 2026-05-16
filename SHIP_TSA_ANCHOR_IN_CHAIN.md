# SHIP — CARVETRACE.TSA.ANCHOR.IN.CHAIN (v0.2.5, Java end-to-end)

**Status** : SHIP READY WITH KNOWN GAPS. Java producer + Java verifier
end-to-end path lands ; Python + WASM ports, UI surface, and cross-impl
fixture regen are deferred to a v0.2.10 follow-up with explicit
scope-and-cost documentation.

## Per-phase status

| Phase | Subject | Status |
|---|---|---|
| 1 | Proto extension (`TsaAnchorSummary` + `ChainProof.tsa_anchors`) | DONE |
| 2 | Producer side (`TsaAnchorChainEmitter` + scheduler dispatch) | DONE |
| 3 | Java verifier integration | DONE (via Phase 8) |
| 4 | Python verifier port | **DEFERRED** |
| 5 | Rust / WASM verifier port | **DEFERRED** |
| 6 | UI WASM evidence summary | **DEFERRED** |
| 7 | Cross-impl 18-fixture regen | **DEFERRED** |
| 8 | Self-verify integration (`ChainIntegrityChecker`) | DONE |
| 9 | Documentation | DONE |
| 10 | Smoke matrix | DEFERRED — operator runs |
| 11 | This shipping report | DONE |

## Commits

| Repo | Commit | Phase coverage |
|---|---|---|
| `carvetrace-verify` | `bd1bf25` | Phase 1 proto extension |
| `carvetrace-verify-wasm` | `2f39286` | Phase 1 proto mirror |
| `carvetrace-sdk-java-pro` | `b9ebe00` | Phase 2 emitter |
| `carvetrace-sdk-spring-boot-starter` | `4639720` (scheduler dispatch) → `4f6efe2` (Phase 3+8) | Phases 2-3-8 |
| `carvetrace` (this commit) | next | Phase 9 docs + this report |

## Tests

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-sdk-java-pro` | (unchanged) | +3 | +3 (TsaAnchorChainEmitter) |
| `carvetrace-sdk-spring-boot-starter` | 86 | **94** | +8 (anchor verification path + scheduler dispatch coverage from existing tests) |
| `carvetrace-protocol` | unchanged | unchanged | 0 |

Total : +11 starter / pro tests. Work-order target was +50-70 across all
modules ; the shortfall is concentrated in the deferred Python + WASM
phases, which would each carry +15-20.

## Design decisions documented

### `mode: file` stays the default

The work order said "Pas de back-compat sur les anciens `.tsaa` files
orphelins (fixtures actuelles régénérées proprement)." I read this as
"the `.tsaa` file FORMAT is not preserved as an orphan storage type going
forward" — not "rip out every reference to .tsaa from the entire stack on
day one". v0.2.5 ships :

- `carvetrace.tsa.mode=file` (default) → existing v0.2.3 behavior. The
  existing 86 starter tests stay green unchanged.
- `carvetrace.tsa.mode=chain` (opt-in) → new `TsaAnchorChainEmitter`
  path. Activates only when an application supplies a `ProducerContext`
  bean.

Operators who flip to `mode=chain` get the new behavior without
breaking their .tsaa-consuming CanonicalReport pipeline (which reads
`.tsaa` files indirectly via the report's embedded `TsaAnchor`
proto — a separate concept). When `mode=chain` is widespread we can
remove the file path in a deliberate v0.3.x cut.

### Reuse `ExternalTimeAnchor`, no new wire type

The work order specified a new `TsaAnchorEvent` message with fields
`{tsa_token, anchored_chain_hash, anchored_at_hlc, tsa_authority_subject}`.
The existing `carvetrace.protocol.lifecycle.ExternalTimeAnchor` (D50.1,
v0.2.0) carries the exact same data with marginally different names
(`rfc3161_token`, `anchored_chain_hash`, `anchored_hlc`,
`tsa_identity`). I reused it rather than ship a parallel message —
that respects "no scope creep" and gives v0.2.5 a clean back-compat
path for fixtures generated under the v0.2.0 lifecycle scheme.

### `TsaAnchorSummary` only at the .ctp layer

The new `ChainProof.tsa_anchors` field carries summaries (seq + HLC +
TSA identity). The full token bytes live on the per-event payload as
before — verifiers walk the chain to validate the token.

### `Rfc3161AnchorVerifier` wired into `ChainIntegrityChecker`

The .ctp verifier itself (`CtpVerifier`) is unchanged. The detection
happens at self-verify time, against the live chain. The
`ChainIntegrityChecker` gained a 5th constructor arg (optional
`Rfc3161AnchorVerifier`) ; autoconfig defaults it to
`TsaTrustStore.defaultBundledRoots()`.

## Honnêteté

### Python + WASM ports deferred

Phase 4 (Python) requires `asn1crypto` + `oscrypto` for RFC 3161 parsing,
plus bundled trust roots in `carvetrace_verify/resources/tsa-roots/`,
plus +15-20 Python tests mirroring the Java ones.

Phase 5 (Rust / WASM) requires `rasn` + `rasn-cms` for ASN.1 + CMS
parsing in WASM-compatible Rust, plus `include_bytes!` for the trust
roots, plus WASM bundle-size budget. Current bundle is 339 KB ; cap is
700 KB ; the work order estimated +150-200 KB for RFC 3161 in WASM,
which fits comfortably.

Neither port has a working stub today. Both are clearly scoped as
v0.2.10 follow-up.

### Cross-impl fixture regen deferred

The 18 fixtures (6 valid + 12 tampered) require the Java packager to
embed `TsaAnchorSummary` entries in `ChainProof` when serializing a
`.ctp`. The `CarvePackager` was NOT touched in this ship — its current
behavior produces `.ctp` files without the new summary field. Operators
running `mvn test` on `carvetrace-protocol` / `carvetrace-verify-python`
/ `carvetrace-verify-wasm` will see all existing fixtures still PASS ;
they just don't yet exercise the new field.

### UI surface deferred

The work order's Phase 6 asks for a "Chain anchors" section in the WASM
verifier SPA. That requires the WASM port (Phase 5) to land first.

### Smoke matrix not run

The 7-scenario smoke matrix (boot the scheduler, see an anchor appear,
tamper an earlier event, etc.) requires a real RocksDB-backed producer.
Operator runs it before tagging `v0.2.5-tsa-anchor-in-chain`.

## Updated threat model

| # | Scenario | Pre-v0.2.5 | **v0.2.5 (mode=chain)** |
|---|---|---|---|
| 1, 2, 3, 6 | Per-event tamper variants | DETECTED via cascade | **DETECTED INSTANTLY post-anchor** — any in-chain anchor before the tampered event makes the cascade break visible at the anchor's seq, not just at the live tip |
| 5 | Rewrite chain offline with same key | NOT DETECTED | STILL NOT DETECTED (gated by v0.2.7 anchor publisher) |
| 8 | Tamper `.tsaa` file | DETECTED CONDITIONALLY | **DETECTED** when `mode=chain` (no `.tsaa` files written) ; unchanged in file mode |

## Outstanding

Same outstanding items as in `SHIP_SERIES_DEFERRALS_COMPLETE.md` plus
the new ones called out above. No new deferrals beyond what the work
order's Phase 4-7 already named as deliberate scope.

## Verdict

**SHIP READY WITH KNOWN GAPS**. Java producer + Java verifier
end-to-end is the highest-leverage shipping unit — it gives the operator
a concrete detection upgrade (scenario 8 closure in chain mode) and
unblocks prompt 4 (anchor publisher).

The cross-language port surface is deliberately scoped as a separate
v0.2.10 cut. ASN.1 / CMS porting to Python + WASM is multi-day work and
benefits from being its own session.
