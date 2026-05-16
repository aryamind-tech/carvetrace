# Tamper-protection series — handoff

Status of the 7-prompt series from
`/tmp/carvetrace_tamper_prompts/carvetrace_prompts/` at session end.

## Done

| # | Prompt | Tag-name | Ship report |
|---|---|---|---|
| 1 | CARVETRACE.SELFVERIFY.WIRE | v0.2.4-selfverify-wire | [`SHIP_SELFVERIFY_WIRE.md`](SHIP_SELFVERIFY_WIRE.md) |
| 5 | CARVETRACE.OUTBOX.INTEGRITY | v0.2.8-outbox-integrity | [`SHIP_OUTBOX_INTEGRITY.md`](SHIP_OUTBOX_INTEGRITY.md) |
| 6 | CARVETRACE.TSA.SCHEDULER.HARDEN | v0.2.9-tsa-harden | [`SHIP_TSA_SCHEDULER_HARDEN.md`](SHIP_TSA_SCHEDULER_HARDEN.md) |
| 3 | CARVETRACE.MULTIPARTY.VERIFY.WIRE | v0.2.6-multiparty-wire | [`SHIP_MULTIPARTY_VERIFY_WIRE.md`](SHIP_MULTIPARTY_VERIFY_WIRE.md) |

Each shipping report is honest about deferred phases. Read them before
tagging.

## Remaining

### Prompt 2 — CARVETRACE.TSA.ANCHOR.IN.CHAIN (v0.2.5)

**Why this is the largest one.** It touches every verifier (Java +
Python + WASM) AND the `.ctp` file format AND the cross-impl fixture
harness. The Java side alone needs : an `ExternalTimeAnchor`-emitter
beat in the producer code, a chain-event payload codec for the new
schema_hash, integration with `CarvePackager` so the `.ctp` carries the
in-chain anchor lineage, and the verifier-side recompute logic that
checks the new schema against `LifecycleSchemaHashes.EXTERNAL_TIME_ANCHOR`.

**Cross-language burden.** Python (`carvetrace-verify-python`) and Rust
(`carvetrace-verify-wasm`) must verify byte-identically on the new
fixtures. Regenerating the cross-impl harness is the bulk of the work —
the existing V02-V06 fixtures in `carvetrace-protocol/src/test/fixtures/`
need new entries that include `ExternalTimeAnchor`-bearing events.

**Pre-work that survives.** v0.2.9 surfaced
`carvetrace_tsa_anchor_file_parse_failures_total` and
`readAllWithFailures` — both keep working unchanged. The `.tsaa` file
format is NOT removed by prompt 2 (the work order calls it a "migration"
not a deletion) ; the prompt's deferred-mode is "scheduler now writes
to chain instead of .tsaa, with .tsaa kept for compatibility windows".

**Recommended split for next session.**
1. Phase 1 mini-recon (read-only) : the ExternalTimeAnchor proto exists
   per `LifecycleSchemaHashes.EXTERNAL_TIME_ANCHOR` ; check whether any
   producer side has scaffolding.
2. Phase 2 (Java producer side) : the `anchor trigger` CLI subcommand
   is currently a stub at `AnchorCommand.java:101–114`. Turning it into
   a real chain-event emitter is one focused commit.
3. Phase 3+ (verifier-side recompute) is the long tail.

### Prompt 4 — CARVETRACE.ANCHOR.PUBLISHER (v0.2.7)

**Depends on prompt 2** per the README dependency map. The mission is
external anchor publishing (the "two-out-of-two compromise needed"
differentiator). Without prompt 2's in-chain anchor surface, the
publisher has nothing to publish.

**Recommended timing.** Ship prompt 2 first ; tag v0.2.5 ; then audit
the in-chain anchor surface before designing the publisher.

### Prompt 7 — CARVETRACE.THREAT.MODEL.DOC

**Operator-driven**, not a Claude Code work order. Run after every
shipping in the 1-6 series to keep `docs/threat-model.md` (and the
sales-facing `what-carvetrace-proves.md`) in sync. The README explicitly
flags this as not a one-shot prompt.

## What's stable in the tree at handoff

- All 4 shipped prompts compile clean and pass their tests.
- `mvn test` in `carvetrace-sdk-spring-boot-starter` : 71 / 71 passing
  (6 skipped — unchanged from pre-series).
- `mvn test` in `carvetrace-verify` (selective new test) : 3 / 3 passing.
- `npx vitest run` in `carvetrace-ui-web` : 29 / 29 passing.
- `mvn -DskipTests compile` in `carvetrace-cli` : 120 source files,
  clean.

No remote pushes were performed (per operator-action-boundary memory).
All commits are local on the affected repos' `main` / `master` branches.

## Threat-model state at handoff

| # | Scenario | Status after this session |
|---|---|---|
| 1 | Edit committed event in RocksDB | DETECTED |
| 2 | Delete tail event | DETECTED |
| 3 | Reorder events | DETECTED |
| 4 | Replay event (same tx-id) | DETECTED |
| 5 | Rewrite chain offline with same key | NOT DETECTED (v0.2.7 prompt 4) |
| 6 | Bit-flip committed event | DETECTED |
| 7 | Forge .ctp without key | DETECTED |
| 8 | Tamper `.tsaa` file | DETECTED CONDITIONALLY (v0.2.5 prompt 2 closes) |
| 9 | Tamper outbox row | DETECTED |
| 10 | Strip multi-party co-signer | DETECTED |

Two scenarios remain : 5 (needs prompt 4) and 8 (needs prompt 2). Both
are deliberate trade-offs and explicitly documented in
`docs/what-carvetrace-proves.md`.

## Suggested next session prompt

```
Continue the CARVETRACE tamper-protection series from where the previous
session stopped. Read SHIP_TAMPER_SERIES_HANDOFF.md for the state.
Start with prompt 2 (CARVETRACE.TSA.ANCHOR.IN.CHAIN) — it's the largest
and gates prompt 4. The prompt is at
/tmp/carvetrace_tamper_prompts/carvetrace_prompts/02_CARVETRACE.TSA.ANCHOR.IN.CHAIN.md.
Phase 1's mini-recon is the natural starting point ; investigate the
ExternalTimeAnchor proto + LifecycleSchemaHashes.EXTERNAL_TIME_ANCHOR
scaffolding before touching code.
```
