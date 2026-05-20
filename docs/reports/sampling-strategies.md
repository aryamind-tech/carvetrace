# Sampling strategies

The `coverage-report` and `decision-audit-report` CLI commands select a
**representative sample** of decoded decisions to embed in the signed
report (proto field `representative_sample`). The `--sampling-strategy`
flag controls which events end up in the sample ; `--sample-size N`
controls how many.

## The 3 strategies

### `most_recent` (default)

The last N events in the report's chain_seq range. Constant memory
(an `ArrayDeque<IndexedEvent>` of size N).

Use when : the operator wants to surface the freshest decisions
visible at report generation time.

### `stratified`

Proportional-to-distribution by `event_type`, with a **1-per-type
floor** when the sample size permits.

Allocation algorithm :
1. If `sampleSize >= distinct_type_count` : every type with at least
   one event gets 1 sample (floor). Remaining slots distributed
   proportionally to per-type counts.
2. If `sampleSize < distinct_type_count` : no floor possible ;
   distribute all slots proportionally (rare types may legitimately
   be absent from the sample).

Memory : per-type reservoir of size `sampleSize` (so `O(K * sampleSize)`
where K is the distinct-type count — NOT `O(N)` over the full chain).

Use when : an auditor expects "at least one example of each decision
category in the chain". The floor guarantees the rare-but-legitimate
category isn't dropped from the sample when distribution is skewed.

**Pure-proportional alternative was rejected** (operator decision Q2
in Phase 3 RECON) : on a 99%/1% distribution + `sampleSize = 5`, pure
proportional gives 5 events of the common type and 0 of the rare — the
rare type vanishes from the sample. Floor-with-rest-proportional
preserves the "you sampled across all decision categories"
defensibility property.

### `seeded_random`

Vitter's reservoir-sampling algorithm R, with a **content-derived
seed** :

```
seed = SHA-256(chain_root || range_first_seq_LE8 || range_last_seq_LE8 || "seeded_random")
       [first 8 bytes as little-endian long]
```

The seed is fully deterministic from the chain content + range. An
auditor who re-runs the report on the same chain over the same range
gets byte-identical sample selection — the auditability property
operator decision Q1 (Phase 3 RECON) required.

Memory : O(sampleSize). Each event is offered once ; reservoir
replacement happens with probability `sampleSize / n` on the n-th
event.

Use when : the operator wants a statistically unbiased sample that
an external party can independently reproduce given the same chain.

## Reproducibility property (seeded_random)

Tested in [`SeededRandomSamplingTest.reproducibility_same_seed_same_sample`](../../carvetrace-sdk-java-core/src/test/java/com/carvetrace/sdk/report/rich/SeededRandomSamplingTest.java).

Two independent passes constructed with the same `chain_root` +
`range_first_seq` + `range_last_seq` produce byte-identical sample
selections at every index. Different chain_root or swapped range bounds
yield distinguishable samples.

`System.nanoTime` is explicitly NOT used as a seed source — that would
make each re-run non-reproducible and break the auditor-replay property.

## How strategies flow through the rendered report

The selected sample is recorded as :

```proto
RepresentativeSample {
  repeated SampleDecision samples = 1;
  string sampling_strategy = 2;  // "most_recent" / "stratified" / "seeded_random"
  int32 sample_size = 3;          // requested ; may exceed samples.size() if chain is shorter
}
```

The renderer surfaces the strategy name + size in the
"Representative Decisions" section header so an auditor reading the
report sees which strategy produced the sample.

## Honest scope of `model_distribution` / `outcome_distribution`

The `OperationalSummary.model_distribution` and `outcome_distribution`
fields are computed from the DECODED SAMPLE — not the full chain. This
follows the Phase 3 decode-only-sampled performance model (decoding
every event in a 100k-event chain would 50-100× the report
generation cost ; sample-based distributions are good enough for
operator overview).

When `--sample-size` is large enough relative to the chain (e.g. 20
samples on a 100-event chain), the sample-based distributions
approximate the full-chain distributions closely. When `--sample-size`
is small relative to the chain (20 samples on 100k events), the
distributions are illustrative — not statistically robust.

Full-chain distribution accuracy (the `--full-decode` flag) is a v0.5
follow-up. Documented as a known limitation in
[`SHIP_RICH_REPORTS.md`](../../SHIP_RICH_REPORTS.md) (when it ships).
