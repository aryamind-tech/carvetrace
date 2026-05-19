# How CarveTrace timestamps your events

> **Audience.** Operators deploying CarveTrace, compliance officers reading
> the evidence it produces, and security reviewers who want a one-page
> mental model of the timestamping subsystem.
>
> **Scope.** ANCHOR_SIMPLIFICATION (v0.3 follow-up) reduces the timestamping
> surface to two automatic mechanisms with non-overlapping responsibilities.
> Nothing here is operator-configurable beyond which TSA provider and which
> OTS calendars to use ; there are no scheduling knobs, no manual triggers,
> no failure-escalation policies to tune.
>
> **v0.4 update — TSA_CADENCE_REFACTOR.** This document was written for
> ANCHOR_SIMPLIFICATION (v0.3-pre) where RFC 3161 timestamps were minted
> only at report time. v0.4 introduces a cadence-configurable RFC 3161
> scheduler (`hourly | daily | weekly | on_report_only`) PLUS a
> persistent RocksDB anchor store so paid tokens survive JVM restarts.
> The `on_report_only` cadence preserves the behaviour described below
> exactly — it's the explicit escape hatch. Operator-facing details :
> [`tsa-cadence-configuration.md`](tsa-cadence-configuration.md). Vendor
> picking : [`qtsp-selection.md`](qtsp-selection.md).

CarveTrace uses two complementary timestamping mechanisms.

## 1. Bitcoin Anchoring (automatic, hourly)

**What it does.** Every hour, CarveTrace submits the current chain head
(32-byte SHA-256 digest) to the OpenTimestamps calendar network, which
batches it with other digests and commits the Merkle root to the Bitcoin
blockchain. Once Bitcoin mines a block containing that commit (~1–6 hours
after the calendar batch lands), the chain head's timestamp is anchored
to a globally-verifiable proof-of-work attestation.

**Purpose.** Long-term forensic permanence + counter-measure against
infrastructure compromise. The Bitcoin chain is verifiable by anyone with
access to the Bitcoin network. Even if CarveTrace SARL disappears and the
customer's infrastructure is compromised, the Bitcoin anchors remain
provably-valid and provably-pre-existing.

**Where it lives in code.**

- Scheduler : `CarveOtsUpgradeAutoConfiguration.OtsUpgradeScheduler` in
  `carvetrace-sdk-spring-boot-starter`.
- Gate : `carvetrace.ots.upgrade.enabled=true`.
- Interval : `carvetrace.ots.upgrade.interval` (default `PT1H`).
- Calendars : `carvetrace.ots.upgrade.calendars` (default : the public
  Eternity Wall calendars).

**Lifecycle.** Each tick does two things :

1. **Initial anchor.** Reads the current chain head from a
   `@Qualifier("carveTraceChainHeadSupplier") Supplier<byte[]>` bean and
   submits it to the configured OTS calendars. The freshly-returned
   partial proof is persisted via the operator-wired
   `OtsUpgradeStore.persistFreshAnchor(...)` SPI. Idempotent : skips when
   the chain head has not changed since the last successful submission.
2. **Upgrade loop.** Iterates every pending anchor (those whose Bitcoin
   confirmation has not yet been observed) and calls
   `OtsService.upgrade(...)` to fetch the block confirmation from the
   OTS calendar's published Bitcoin attestation. On success, the
   `TsaAnchor.btc_block_height` / `btc_block_hash` / `btc_block_time_unix`
   fields are populated.

**What the operator wires.** A non-NOOP `OtsUpgradeStore` bean that knows
where anchor records live in the operator's environment (chain event,
filesystem, S3, etc.). The default `NO_OP` store means the scheduler
runs but is effectively dormant — useful when the operator prefers the
manual `carvetrace tsa upgrade-ots` CLI path.

**Confirmation timing.** Anchor submitted at T+0 → Bitcoin confirmation
typically lands at T+1h to T+6h depending on calendar batch cadence and
Bitcoin block mining rate. The verifier honestly distinguishes
"pending" from "confirmed" states (see §3).

## 2. Report Timestamping (automatic, on report generation)

**What it does.** Every time `carvetrace report` runs, it requests an
RFC 3161 timestamp from a configured Time-Stamping Authority (TSA) over
the report's `chain_root` and embeds the resulting TSA token in the
`CanonicalReport.tsa_anchors` list before signing.

**Purpose.** Immediate, legally-recognized timestamp on each report
exiting the system. RFC 3161 timestamps are sub-second to obtain and
eIDAS-qualified when the TSA is on the EU Trusted List. This gives the
auditor a hard upper bound on when the report was produced — without
which the report has no time-of-existence proof for the period it
covers.

**Where it lives in code.**

- Caller : `ReportCommand.doRun()` in `carvetrace-cli`.
- TSA client : `TsaClient` in `carvetrace-verify`.
- Mandatory by default ; the `--allow-no-tsa` flag is the dev/test
  escape hatch.

**Lifecycle per report.**

1. CLI invocation begins.
2. RocksDB walked, chain head captured.
3. TSA call : either to the operator's `--tsa-provider-url` list or to
   the default DigiCert + Sectigo failover pair.
4. **On TSA success** : timestamp token embedded as a `TsaAnchor` with
   `tsa_anchor_now_attempted=true` / `succeeded=true`.
5. **On TSA failure** : report generation aborts with exit code 4. A
   report with no time-of-existence proof is forensically weaker than
   no report at all — the auditor cannot distinguish "produced now"
   from "produced last year".
6. **With `--allow-no-tsa`** : TSA call is skipped, both flags surface
   as `false`, the CLI prints a WARN line, and a verifier can detect
   the absence by inspecting the flags. **Production reports must not
   carry this flag.**

**Configurability.**

- `--tsa-provider-url <url>[,<url>...]` — comma- or
  whitespace-separated list of RFC 3161 endpoints (failover order).
- `--allow-no-tsa` — skip TSA timestamping. Dev/test only.

There is no application-property file for these — `carvetrace report`
is a standalone CLI process, not a Spring Boot app. The producer's
Spring Boot app does not call RFC 3161 from the SDK ; only the report
CLI does, and only when invoked by the operator.

## 3. Verifier behaviour

The verifier surfaces three distinct states for each `TsaAnchor` in a
report :

| State | Inputs | Verifier output |
|---|---|---|
| RFC 3161 token verified | `tsa_token_der` is a valid RFC 3161 response, signed by a TSA cert chain the verifier trusts | `✓ TSA <provider> @ <gentime>` |
| OpenTimestamps anchored | OTS proof bytes deserialise + Bitcoin block confirmation present (`btc_block_height > 0`) | `✓ OTS Bitcoin block #<N> @ <utc>` |
| OpenTimestamps pending | OTS proof bytes deserialise but Bitcoin block not yet observed | `⏳ PENDING_BITCOIN_CONFIRMATION` |

A pending OTS anchor is **not** a verification failure — it is the
normal state for an anchor submitted within the last ~6 hours. The
verifier reports it honestly.

## 4. Why two mechanisms

| | RFC 3161 TSA | Bitcoin via OTS |
|---|---|---|
| Confirmation latency | Sub-second | 1–6 hours |
| Trust model | Centralised TSP + CA chain (eIDAS) | Decentralised Bitcoin proof-of-work |
| Recovery if mechanism fails | Use a different TSP | Use a different OTS calendar |
| Long-term verifiability | Depends on TSA cert + CA root remaining trusted | Depends on Bitcoin chain remaining valid |
| Operator burden | Pick a TSA URL | Pick OTS calendar URLs |

The two mechanisms are **complementary, not redundant**. A
high-assurance report carries one of each : the RFC 3161 timestamp
proves the report existed by the moment it left the system ; the
Bitcoin anchor (once confirmed) proves the chain head it commits to
existed by a Bitcoin block timestamp that no entity can rewrite.

## 5. What CarveTrace removed (ANCHOR_SIMPLIFICATION)

Earlier v0.3-pre builds carried a third mechanism — an hourly RFC 3161
TSA scheduler that emitted a TSA anchor every hour over the chain head,
independent of report generation. The mechanism shipped with
configurable interval, failure-escalation policies, health indicator,
status REST endpoint, and a manual `POST /api/v1/anchors/manual`
trigger.

That entire surface was removed because :

- Its purpose overlapped completely with the OTS Bitcoin scheduler
  (both periodically anchored the chain head). Keeping both meant the
  operator had two clocks to monitor for one piece of evidence.
- RFC 3161 timestamps obtained outside of a report are not embedded in
  any artefact that leaves the system, so they have no auditor
  consumer.
- The configurability surface (interval, failure policy, escalation
  mode, file-vs-chain mode, manual trigger) added knobs that needed
  documentation and testing without changing the integrity guarantees.

After the simplification :

- **Hourly automatic anchoring** is owned by the OTS Bitcoin scheduler
  alone.
- **Per-report timestamping** is owned by `carvetrace report` alone,
  via RFC 3161.
- **Manual anchoring** does not exist as a UI / API trigger. Operators
  who want to force an out-of-cycle anchor run `carvetrace report
  --tsa-provider-url <url> --output <path>` which produces a real
  report with an embedded fresh timestamp.

## 6. Migration notes (for v0.3-pre operators)

If you were running a v0.3-pre build with the old TSA hourly scheduler :

- Your existing chain data is unaffected — events and reports remain
  valid.
- The `tsa-anchors/` directory you may have configured on disk stops
  growing. Existing files in it are still readable by `carvetrace
  report --tsa-anchors-dir <path>` if you want to embed them in a
  report.
- The property `carvetrace.tsa.enabled` is removed (it now has no
  consumer). `carvetrace.tsa.providers[]`, `carvetrace.tsa.anchor-interval`,
  `carvetrace.tsa.anchors-dir`, `carvetrace.tsa.failure-policy`, and
  `carvetrace.tsa.mode` are also removed.
- The `/api/v1/anchors/manual` and `/api/v1/tsa/status` REST endpoints
  are removed. `GET /api/v1/anchors` and `GET /api/v1/anchors/latest`
  remain for the read-only Timestamping page in the UI.
- The `carvetrace serve --tsa-provider name=url` CLI flag is removed.
- In `carvetrace report`, the `--tsa-anchor-now` flag is removed
  because TSA timestamping is now always on. The new
  `--allow-no-tsa` flag opts out (dev/test only).

The behavioural contract is now :
- Reports always carry a TSA timestamp (unless `--allow-no-tsa`).
- Bitcoin anchoring runs continuously in the producer's JVM (when the
  operator wires the OTS scheduler + a non-NOOP `OtsUpgradeStore`).

See [`compliance/compliance-pack.md`](compliance/compliance-pack.md)
§2.3 for the inventory of network calls each mechanism makes.
