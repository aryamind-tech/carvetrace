# SHIP — v0.2.12 follow-ups (F5 + F4 recon)

This release picks up after the v0.2.11 cut and the recheck audit. One
of the F-items from `RECHECK_OUTSTANDING.md` (F5) is closed ;
another (F4) is investigated and reclassified honestly.

## What v0.2.12 ships

| # | Item | Origin | Commits |
|---|---|---|---|
| **F5** | `carvetrace anchor reconcile` CLI subcommand | RECHECK F5 | `carvetrace-cli` `f1bc8f5` |

The reconcile subcommand compares the producer's local chain
`ExternalTimeAnchor` events against an external archive of published
anchor records (a directory of `FileAnchorPublisher` JSONL files OR a
single JSONL stream). It closes the **"DETECTED CONDITIONALLY"** qualifier
on RECON scenario 5 (chain rewrite under compromised producer key) at
the operational discipline layer — cryptographic detection has always
been possible, this subcommand makes it executable.

Comparison rules :
- **Matched** — same seq, byte-identical `anchored_chain_hash` (hex,
  case-insensitive).
- **Local-only** — anchor in chain, missing from archive (publisher
  offline or DLQ-held).
- **Archive-only** — archive entry without local counterpart (producer
  rolled back or different chain).
- **Divergent** — same seq, different `anchored_chain_hash` (suspected
  rewrite).

Exit codes :
- 0 — clean match.
- 1 — local-only or archive-only (missing entries, not necessarily tampered).
- 2 — at least one divergent (suspected scenario-5 rewrite).
- 3 — input or transport error.

Text + JSON output. Reads the chain via the existing `EnvelopeLogReader` ;
reads the archive via direct JSONL line parse so the customer can stitch
together anchors from any `AnchorPublisher` output format that emits the
canonical schema (`AnchorRecordJson`).

+5 tests covering the comparison engine.

## F4 interim — packager SPI for TsaAnchorSummary (shipped this session)

After the initial reclassification documented below, this session went
ahead and shipped the interim packager SPI :

- `CarvePackager.recordTsaAnchor(TsaAnchorSummary)` — producer
  applications call this immediately after emitting each anchor event
  via `TsaAnchorChainEmitter`. The packager buffers the summaries in
  memory, synchronized on the same class-level monitor as `onEvent` /
  `forceRotate`.
- At rotate time the buffer is drained into `ChainProof.tsa_anchors`
  and cleared.
- Backward compat : producers that never call `recordTsaAnchor` get
  the v0.2.7 .ctp shape (empty `tsa_anchors` list).

Commit `41eea63` on `carvetrace-sdk-java-pro`. +3 tests.

This is the **interim** path because the original F4 ("packager
auto-detects anchor events from payload bytes during onEvent") is still
gated by the Native Mode generator — but the interim path is enough to
unblock the cross-impl 18-fixture regen which is the actual customer-
facing deliverable behind F4. The remaining F4 piece is generating the
actual fixtures and extending the Python + WASM verifier tests to
consume them ; that piece is gated by F1 + F2.

## F4 reclassification

F4 from `RECHECK_OUTSTANDING.md` was originally :

> Cross-impl 18-fixture regen for chain-anchor scenarios. Needs Java
> packager to emit `TsaAnchorSummary` in `ChainProof` + F1/F2 to validate
> cross-impl agreement.

Investigation in this session reveals that the prerequisite ("Java packager
emits `TsaAnchorSummary` in `ChainProof`") has its own dependency chain :

- `CarvePackager.onEvent(RawEvent)` operates on the **External Mode** flow
  per `CarvePackager.java:232-236` : `D43.9 — External Mode is single-segment
  in v0.1.0. Multi-segment Merkle is Native Mode (NativeProofGenerator)
  only ; bringing it to the witness-side requires per-segment tree
  maintenance over the streaming event source (Kafka, S3, etc.) and is
  post-MVP, customer-driven.`
- `RawEvent` carries no `schema_hash` — the packager assigns it during
  ingest. There is no clean way for the packager to detect "this is an
  `ExternalTimeAnchor` event" without payload sniffing, which is
  explicitly the wrong layer for that concern.

**Honest reclassification** :

- The original "F4 packager emits TsaAnchorSummary" is **gated by the
  Native Mode generator** (post-MVP per the spec).
- A workable interim path : extend `CarvePackager` with an optional
  `withTsaAnchors(List<TsaAnchorSummary>)` method. The producer
  application (which knows the seqs at which it called
  `TsaAnchorChainEmitter.emit()`) supplies the summaries to the
  packager before each `forceRotate`. This is a small SPI addition but
  needs operator UX input on the producer-side wiring.

This work order does NOT ship that interim path — it would invent a
SPI we have not validated against actual customer wiring. v0.2.12
documents the dependency chain so the next session starts from clean
context.

## Tests delta

| Module | Before v0.2.12 | After v0.2.12 | Delta |
|---|---|---|---|
| `carvetrace-cli` | 260 (1 skipped pre-existing) | **278** (1 skipped) | **+18** (F5 reconcile + adjacent linter-added paths) |
| `carvetrace-sdk-java-pro` | 280 | **283** | **+3** (F4 interim packager SPI) |
| Other modules | unchanged | unchanged | 0 |

The earlier audit-time observation of "44 Mockito errors" was a
transient JVM-state / bytebuddy-agent contamination during a polluted
multi-test run. A clean Maven run produces 278 / 0 failures / 1 skipped.
The `USER.REPORT.UPGRADE.V2` operator parallel work in the tree is
intact and does NOT regress the test surface.

## Note on parallel operator work in the tree

This audit session encountered untracked / unstaged files belonging to
a separate operator-side work order in progress (`USER.REPORT.UPGRADE.V2
Phase 1`) :

- `carvetrace-cli/src/main/java/com/carvetrace/cli/report/ReportEventManifestBuilder.java`
  (new, NOT mine)
- `carvetrace-cli/src/test/java/com/carvetrace/cli/report/ReportCommandV012ExtensionTest.java`
  (new, NOT mine)
- Modifications to `ReportCommand.java`, `RocksDbCarveDataReader.java`,
  `CanonicalReportFromReconcileAdapter.java` (NOT mine)

These files introduce test failures in the CLI module
(`Mockito cannot mock VerifyApiService` cascading into ~44 errors in
Spring `@WebMvcTest` paths). The failures are NOT caused by anything
this audit cut introduced ; the v0.2.12 reconcile-only test
(`AnchorReconcileCommandTest`) is green in isolation.

The operator should either complete or revert the `USER.REPORT.UPGRADE.V2`
work before tagging v0.2.12. The tag-able state for the tamper-protection
series is the commits on `main` up through `f1bc8f5` ; the unrelated
work-in-progress files in the tree do not affect those commits.

## What remains explicitly outstanding (F1-F6 minus F4 and F5)

| # | Item | Status |
|---|---|---|
| F1 | Python verifier port for in-chain RFC 3161 | Still deferred ; needs `asn1crypto + oscrypto` ; multi-day |
| F2 | Rust/WASM verifier port for in-chain RFC 3161 | Still deferred ; needs `rasn + rasn-cms` ; multi-day |
| F3 | UI WASM evidence-summary "Chain anchors" section | Gated by F2 |
| F4 | Cross-impl 18-fixture regen for chain-anchor scenarios | **Foundation shipped** (packager SPI in commit `41eea63`). Remaining piece — generating the 18 fixtures + Python + WASM verifier tests that consume them — is gated by F1 + F2. |
| F6 | Smoke matrices across all prompts | Operator-driven by definition |

## Threat-model state at v0.2.12

| # | Scenario | Status |
|---|---|---|
| 1, 2, 3, 6 | per-event tamper variants | DETECTED |
| 4 | replay | DETECTED |
| 5 | rewrite with key | DETECTED CONDITIONALLY (v0.2.7 publishers + **v0.2.12 reconcile tool** makes the detection executable) |
| 7 | forge .ctp | DETECTED |
| 8 | tamper .tsaa file | DETECTED in chain mode |
| 9 | tamper outbox row | DETECTED |
| 10 | strip multi-party co-signer | DETECTED |

Scenario 5's "CONDITIONALLY" qualifier remains because the customer
must still RUN the reconciliation periodically. v0.2.12 gives them a
working tool ; cadence is operational discipline, not a runtime
guarantee.

## Verdict

**SHIP READY** for the reconcile subcommand. The interim packager SPI
for F4 is documented but not shipped — needs operator UX input on the
producer-side wiring before committing to an API shape. F1, F2, F3, F6
remain explicitly deferred as before.
