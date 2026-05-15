# `carvetrace reconcile` — User Guide

**Status:** v0.1.0 GA. Apache 2.0.

## Why reconcile

Signing events is half the evidence story. The other half is **proving the chain
matches the system of record**. Without reconciliation, a signed `.ctp` only
guarantees that the bytes you signed were the bytes you signed — it does not
guarantee that those bytes match what's in your database, what your customer
sees, or what an auditor expects.

`carvetrace reconcile` closes that loop. It compares a `.ctp` file against an
external source-of-truth (JDBC table, CSV export, JSON dump) and reports :

- **Events present in `.ctp` but absent from the source** (`extra_in_ctp`) —
  someone added entries to the chain that the source never recorded
- **Records present in the source but absent from `.ctp`** (`missing_proof`) —
  records that should have been signed but weren't
- **Field-level discrepancies** (`tampering_detected`) — values diverge between
  the two ; this is the cryptographic evidence of tampering
- **Time anomalies** — HLC vs source timestamp deltas outside tolerance

## When to use it

### Use case 1 — Audit comptable (accounting reconciliation)

End-of-quarter audit: "Prove that every payment in our chain matches PostgreSQL."
Run `reconcile` against the production DB and attach the JSON report to the
audit binder. If exit code is 0, the auditor signs off on integrity. If 1, you
investigate the gaps. If 2, you escalate to incident response.

### Use case 2 — Investigation forensique (forensic investigation)

A customer disputes a transaction. You suspect the database was modified
post-signing. Run `reconcile` against a SQL dump from the same day → check the
`tampering_detected` section. If a row's amount diverges, the chain proves the
correct value.

### Use case 3 — Litige client (customer dispute)

A customer claims your AI scored them differently than recorded. Export the
relevant inferences from your logs as JSON, run `reconcile` against the
`.ctp` you produced when the inference fired. The report is admissible
evidence that the model output was X (chain) and not Y (claim).

## Synopsis

```
carvetrace reconcile
    --ctp <path-to-ctp-file>
    --source <connection-string-or-path>
    --source-type <jdbc|csv|json>
    [--table <table-name>]              # required when --source-type jdbc
    [--source-user <username>]          # JDBC credentials
    [--source-password <password>]
    --tx-id-column <column-name>
    --compare-columns <col1,col2,col3>
    [--pii-columns <col1,col2>]
    [--pii-key-file <path-to-p12>]
    [--pii-key-env <env-var-name>]
    [--time-tolerance <duration>]       # default: PT5S (5 seconds)
    [--time-column <column-name>]       # default: created_at
    [--output <path>]                   # default: stdout
    [--format <json|markdown>]          # default: json
    [--verbose]
```

### Exit codes

- **0** — reconciliation passed (no issues)
- **1** — passed with gaps (`missing_proof` / `extra_in_ctp` / `time_anomalies`
  but no `tampering_detected`)
- **2** — **tampering detected** (field-level discrepancies — investigate immediately)
- **3** — technical error (file missing, JDBC connection failed, etc.)

## Examples

### Example 1 — JDBC PostgreSQL audit reconciliation

```bash
carvetrace reconcile \
    --ctp /var/data/payments-week-W19.ctp \
    --source "jdbc:postgresql://db.prod.local:5432/payments" \
    --source-type jdbc \
    --source-user audit-readonly \
    --source-password "$AUDIT_PG_PW" \
    --table payments \
    --tx-id-column transaction_id \
    --compare-columns amount,currency,merchant_id,status \
    --pii-columns customer_id,card_last4 \
    --pii-key-file /etc/carvetrace/pii-keys.p12 \
    --output /tmp/reconciliation-W19.json
```

Output (sample):
```json
{
  "carvetraceReconcileVersion": "0.1.0",
  "generatedAt": "2026-05-14T11:23:45Z",
  "ctpFile": "/var/data/payments-week-W19.ctp",
  "source": {
    "type": "jdbc",
    "connection": "jdbc:postgresql://db.prod.local:5432/payments",
    "table": "payments"
  },
  "summary": {
    "eventsInCtp": 4823,
    "rowsInSource": 4823,
    "matched": 4820,
    "missingProofCount": 1,
    "extraInCtpCount": 2,
    "tamperingCount": 0,
    "timeAnomaliesCount": 0,
    "piiVerification": "completed"
  },
  ...
  "verdict": "RECONCILIATION_PASSED_WITH_3_GAPS",
  "exitCode": 1
}
```

### Example 2 — CSV export, no PII

```bash
carvetrace reconcile \
    --ctp payments-week-W19.ctp \
    --source /tmp/pg-export.csv \
    --source-type csv \
    --tx-id-column transaction_id \
    --compare-columns amount,merchant_id,status \
    --output /tmp/reconciliation.md \
    --format markdown
```

### Example 3 — JSON, AI inference reconciliation with strict timing

```bash
carvetrace reconcile \
    --ctp ai-inferences.ctp \
    --source /var/log/inferences.json \
    --source-type json \
    --tx-id-column inferenceId \
    --compare-columns modelVersion,decision,confidence \
    --time-tolerance PT100MS \
    --time-column timestamp
```

For real-time AI workloads, `100ms` time tolerance is appropriate. For batched
nightly inserts, `5s` (default) is fine.

## Interpreting the report

### `summary` block

| Field | Meaning |
|---|---|
| `eventsInCtp` | Total events read from the `.ctp` file |
| `rowsInSource` | Total rows read from the external source |
| `matched` | Events that matched a source record by tx-id |
| `missingProofCount` | Source rows with no matching `.ctp` event |
| `extraInCtpCount` | `.ctp` events with no matching source row |
| `tamperingCount` | Field-level discrepancies (signed proof of tampering) |
| `timeAnomaliesCount` | HLC-vs-source-timestamp deltas outside tolerance |
| `piiVerification` | `not_applicable` / `completed` / `skipped_no_keystore` |

### `verdict` + `exitCode`

The verdict string + exit code together drive automation. CI/CD pipelines
should fail the build on exit code 2 (tampering) and at least warn on exit
code 1 (gaps).

### PII handling

When `--pii-columns` is specified :
- The runner re-pseudonymizes the source-side PII values via the configured
  `Pseudonymizer` (loaded from `--pii-key-file` or `--pii-key-env`)
- Compares the source pseudonym against the `.ctp` pseudonym
- **The reported tampering entry contains pseudonyms, NEVER raw PII** — even
  in the report file. Test `pii_discrepancy_reports_pseudonyms_not_raw`
  enforces this invariant.

If `--pii-columns` is specified but no keystore is provided, the runner
emits a warning to stderr ("PII verification skipped, no keystore") and
sets `summary.piiVerification == "skipped_no_keystore"`. Exit code is then
0 (if no other gaps) or 1 (if gaps elsewhere) — never 2 (you can't claim
tampering on PII you couldn't verify).

## Pitfalls

### `--time-tolerance` too strict

PostgreSQL `created_at` is wall-clock at `INSERT` time ; CarveTrace HLC is
`max(System.currentTimeMillis(), prev_hlc + 1)` at sign time. For batched
INSERTs over a network, a 5-second tolerance is reasonable. For real-time
AI inferences, 100ms is achievable. For overnight batches with replication
lag, 30s might be needed. **Always set explicitly when in doubt.**

### `--tx-id-column` mismatch

The column / field name must EXACTLY match in both the source AND the `.ctp`
payload. Example: source `transaction_id`, `.ctp` payload `tx_id` →
nothing matches, every event ends up in `extra_in_ctp` and every row in
`missing_proof`. Fix the schema mapping or rebuild the `.ctp`.

### Schema drift

If the source table was altered after the `.ctp` was produced (column added,
renamed), you may see false `tampering_detected` entries on the renamed
column (because the `.ctp` payload still has the old name). Investigate
schema versioning before crying foul.

### JDBC driver classpath

For PostgreSQL / MySQL, the driver JAR must be on the CLI's classpath. The
default `carvetrace-cli` distribution bundles H2 only ; production deployments
add the driver via `-cp` or by extending the CLI image.

### PKCS12 keystore password

`--pii-key-file` requires the store + key passwords. v0.1 reads them from
JVM system properties :
- `-Dcarvetrace.pii.store-password=...`
- `-Dcarvetrace.pii.key-password=...`
- `-Dcarvetrace.pii.active-key-id=...` (default `default`)

For better UX, future versions will accept `--pii-key-password-env` and prompt
interactively. Track in `roadmap-v0.2.md`.

## v0.1.1 — Reconcile direct from RocksDB + signed reports

v0.1.1 adds two major capabilities :

### `--carve-data` : reconcile direct from the producer's RocksDB

Instead of feeding a JSON-array `.ctp` file (the v0.1 path, kept for back-compat),
operators can point reconcile straight at a producer's RocksDB data dir.
Real signed envelopes are read via `RocksDb.openAsSecondary` (safe alongside
a live primary writer) :

```bash
carvetrace reconcile \
    --carve-data /var/lib/carvetrace/payments \
    --producer-id payments \
    --shard-id 0 \
    --source jdbc:postgresql://db.prod/payments \
    --source-type jdbc \
    --table payments \
    --tx-id-column transaction_id \
    --compare-columns amount,merchant_id,status
```

Flags :
- `--carve-data <dir>` : producer's RocksDB data dir (heads/, events/, envelopes/)
- `--producer-id <id>` : default `"default"`
- `--shard-id <int>` : default `0`
- `--read-only` : open in read-only mode (no live writer ; faster, can't tail)
- `--since <iso8601>`, `--until <iso8601>` : HLC range filtering

Mutually exclusive with `--ctp` ; the v0.1 JSON path is preserved unchanged.

### `--output-report` : emit a signed report alongside the reconciliation JSON

```bash
carvetrace reconcile \
    --carve-data /var/lib/carvetrace/payments \
    --source jdbc:postgresql://db.prod/payments \
    --source-type jdbc --table payments \
    --tx-id-column tx_id --compare-columns amount,merchant_id \
    --output-report /audit/2026-W19.pdf \
    --report-format pdf \
    --signing-key /etc/carvetrace/operator.pem \
    --tsa-anchors-dir /var/lib/carvetrace/tsa-anchors
```

The signed report packages :
- The CanonicalReport (verdict, period, anomalies, Article 12 mapping,
  chain root, producer fingerprint)
- Operator-signed Attestation (ECDSA P-256 over canonical_hash || chain_root || hlc)
- Optional TSA RFC 3161 anchors (when `--tsa-anchors-dir` is supplied)

Verifiable offline anywhere via `carvetrace verify <file>` — see
`evidence-report-guide.md` for the full report flow.

### Backward compatibility

The v0.1 `--ctp <path>` JSON path is preserved unchanged. Existing scripts
keep working. The new flags are purely additive ; old reports without
attestation continue to render via the original JSON / Markdown renderers.

## Roadmap v0.2

The following sources are deferred to v0.2 :

- **Vault keystore** (HashiCorp Vault transit-secrets backend for PII keys)
- **AWS KMS keystore** (envelope encryption for PII key wrapping)
- **MongoDB source** (cursor-based aggregation pipeline)
- **Kafka source** (consume from a topic, build the `findById` index from
  the consumed batch)
- **S3 source** (read JSON dump from a key, useful for nightly batched
  reconciliation)
- **Streaming comparison** for `>1M` event chains that don't fit in memory
- **Schema mapping YAML** for cases where `.ctp` payload field names differ
  from source column names without a clean rename

## See also

- `/home/othman/projects/carvetrace/docs/capabilities-inventory.md` Section 7
  (CLI subcommands) + Section 9 (Article 12 mapping)
- `carvetrace-cli/src/main/java/io/carvetrace/cli/reconcile/` (source)
- `carvetrace-cli/src/test/java/io/carvetrace/cli/reconcile/` (E2E tests as
  executable spec)
