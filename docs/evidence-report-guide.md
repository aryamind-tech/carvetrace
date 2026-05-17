# `carvetrace report` + `carvetrace prove-event` + `carvetrace verify` — Evidence Report Guide

**Status:** v0.1.1 GA. Apache 2.0 (CLI) / Apache 2.0 (verify lib).

## Why signed reports

A reconciliation report or chain audit is only as trustworthy as the chain of
custody it travels through. A PDF emailed to an auditor can be edited, a JSON
stuffed into a ticket can be regenerated, a Markdown pasted into a runbook can
be tampered with — none of these surfaces protect themselves.

CarveTrace v0.1.1 ships **signed reports with embedded attestation** : every
rendered HTML / PDF / Markdown / JSON file carries the canonical bytes it was
signed over + an ECDSA P-256 signature + (optionally) one or more RFC 3161 TSA
timestamp tokens. An auditor with the producer's public key and `carvetrace
verify` can independently confirm :

- The report has not been modified since signing
- It was signed by the keypair the operator declared
- The TSA(s) attest to "this chain head existed at time T"

## Four artefact types, one verifier

| Command | Output | Verifier |
|---|---|---|
| `carvetrace reconcile --output-report` | Signed reconcile result with anomalies | `carvetrace verify` |
| `carvetrace report` | Signed periodic chain audit (no external source) | `carvetrace verify` |
| `carvetrace prove-event` | Signed single-event spotlight with Merkle proof | `carvetrace verify` |
| `carvetrace tamper-report` (v0.1.2) | Signed tamper alert (`.tamp` proto-binary) when an integrity divergence is found | `carvetrace verify` |

`carvetrace verify <file>` auto-detects the artefact type + format and runs
the appropriate verification chain. Since v0.1.2 it also accepts raw `.ctp`
witness files directly (`CtpFileReader.parse` → `CtpVerifier.verify`).

## v0.1.2 "5 W coverage" — what a compliance officer reads in a report

A v0.1.2 `CanonicalReport` carries enough business context that a non-
technical reader can answer the five compliance questions WITHOUT access
to internal mappings (fingerprint → producer, schema_hash → event type) :

| Question | v0.1.1 surface | v0.1.2 surface |
|---|---|---|
| **Who** produced the events? | 32-byte SHA-256 fingerprint (opaque) | `producer_id`, `producer_display_name`, `producer_shard_id` (fields 18-20) |
| **Where** did the data come from? | implicit (carve-data path) | `source_name` (field 21) ; defaults to the carve-data basename |
| **When** does the period cover? | `period_from_hlc` / `period_to_hlc` (epoch millis) | UTC mirrors `period_from_utc` / `period_to_utc` / `generated_at_utc` (fields 22-24) |
| **What** events happened? | `events_count` (just a number) | `event_manifest` (field 25) : per-event entry with hash, type heuristic, schema, HLC, signers — committed by `range_merkle_root` |
| **Who reviewed AI decisions?** | not surfaced | `oversight_references` (field 26) : reviewer fingerprint, action (APPROVE/OVERRIDE/REJECT), rationale |

HLC remains the cryptographic ground truth ; the UTC mirrors are purely
for human readers and the verifier does NOT cross-check them.

## v0.1.2 — selective-omission detection

The `range_merkle_root` field (proto 27) and its bracketing fields
`range_first_seq` (28), `range_last_seq` (29), `pre_range_chain_head` (30),
`post_range_chain_head` (31) commit cryptographically to the event
manifest's exact membership. A `RangeCompletenessVerifier` (called
automatically by `carvetrace verify` since v0.1.2) recomputes the Merkle
root over the manifest's `event_hash` leaves and runs 4 checks :

1. Recomputed root equals declared `range_merkle_root`.
2. `len(event_manifest) == range_last_seq - range_first_seq + 1`.
3. `event_manifest[0].chain_seq == range_first_seq`.
4. `event_manifest[last].event_hash == post_range_chain_head`.

A producer that omits any event from the manifest fails ALL four checks
unless they also re-Merkle (which requires the original event_hash and
therefore the original event payload — defeating the omission). Legacy
v0.1.1 reports lack these fields and surface as exit 1 (verified with
warnings) rather than exit 2 (failed).

## v0.1.2 — fresh TSA anchor at report time

`carvetrace report --tsa-anchor-now` mints an RFC 3161 timestamp anchor
over `chain_root` at generation time via the producer's TSA providers
(DigiCert + Sectigo by default, with failover). The outcome surfaces in
two booleans :

  - `tsa_anchor_now_attempted` (field 32)
  - `tsa_anchor_now_succeeded` (field 33)

Failure to reach any TSA provider is non-fatal — the report is still
produced (exit 0), and a verifier seeing `attempted=true, succeeded=false`
surfaces a warning rather than a hard fail. Pre-existing anchors loaded
via `--tsa-anchors-dir` remain unchanged.

## Multi-format renderers

Every signed artefact ships in 4 interchangeable formats — same canonical
bytes underneath, different presentation surfaces :

| Format | Embedding pattern | Verifier extracts via |
|---|---|---|
| HTML | `<script type="application/x-carvetrace-attestation+json">` in `<head>` | text content of the script tag |
| PDF | PDF embedded file `carvetrace-attestation.json` | PDFBox PDDocumentNameDictionary |
| Markdown | fenced `[CARVETRACE-ATTESTATION-BEGIN ... -END]` section | substring extraction |
| JSON | `_attestation_envelope_b64` field | base64 decode |

Spotlight artefacts use parallel patterns under `application/x-carvetrace-spotlight+json`
+ `carvetrace-spotlight.json` + `[CARVETRACE-SPOTLIGHT-BEGIN/END]`.

## Canonical encoding

Two distinct canonical encodings exist in CarveTrace ; do not confuse them :

1. **Event preimage** — frozen by the cross-impl harness (Java + Python +
   WASM verifiers byte-identity). Defined by `HashComputer.preimage`. The
   chain-side canonical encoding.
2. **Report canonical** — proto3 deterministic serialization of the
   `CanonicalReport` message (defined in `carvetrace_protocol/.../carve_report.proto`).
   The report-side canonical encoding. ONLY used to compute the
   `Attestation.canonical_hash` ; never confused with event preimages.

The verifier reconstructs `CanonicalReport` from the embedded envelope,
re-runs the proto3 deterministic serializer, takes SHA-256, compares to the
attested `canonical_hash`. Any tampering between signing and verification
flips this comparison.

## Reproducibility

Same `RenderedReport` → byte-identical output, every renderer. Pinned via :

- HTML / Markdown / JSON : no timestamps in the output, no random tokens,
  identical builder calls produce identical bytes.
- PDF : `PDDocumentInformation.CreationDate` and `ModDate` pinned to the
  CanonicalReport's `generated_at_hlc`. `Producer` / `Creator` strings
  pinned to fixed values. `/ID` array set to a stable digest of the
  canonical hash. (Fixes Issue 9.5 from the v0.1 REPORT.RECON.)

Tested by `RenderersTest.pdf_render_is_byte_reproducible` —
two `PdfReportRenderer.render(rendered)` calls produce identical bytes.

## EU AI Act Article 12 mapping

Every `CanonicalReport` carries an `article_12_mapping` field :

| Sub-article | What it covers in CarveTrace evidence terms |
|---|---|
| 12.1 | Logging exists for the lifetime of the AI system — chain head + period bounds |
| 12.2(a) | Inference process + outcome recorded — payload + signature |
| 12.2(b) | Reference period of operation — period_from_hlc / period_to_hlc |
| 12.2(c) | Input data sources reference — payload's input_data_reference field |
| 12.2(d) | Human oversight — `HumanOversightEvent` chained via `intended_after` |
| 12.3 | Logs accessible to providers + competent authorities — JSON / PDF outputs |
| 12.4 | Provider must keep logs at least 6 months — chain durability |

The `Article12Coverage.ComplianceStatus` enum (VERIFIED / NOT_OBSERVED /
NOT_APPLICABLE / FAILED) is set by the producer based on what events
actually appeared in the chain over the period. `STATUS_UNSPECIFIED` means
the producer didn't take a position.

## TSA anchoring

Reports may carry one or more RFC 3161 TSA tokens covering the chain root.
See `tsa-anchoring-guide.md` for the full anchoring + verification flow.

The `carvetrace verify` output line "TSA anchor i/N : VALID (provider,
gen-time)" appears once per anchor — gen-time is the TSA's claimed timestamp
which legally pins "the chain head looked like this at this time".

## Verifying a signed report

```bash
carvetrace verify /audit/2026-W19.pdf --public-key /etc/carvetrace/producer-pub.pem
```

Sample output :

```
✓ File type           : REPORT
  Schema              : carvetrace.report.v1
  Verdict             : VERIFIED
  Period (HLC)        : 1715731200000 → 1715817600000
  Events              : 1000
  Anomalies           : 0
  Producer fingerprint: ab3c...d291
✓ Attestation         : VALID
✓ TSA anchor 1/1      : VALID (DigiCert, 2026-05-15T11:00:00Z)
Overall: VERIFIED ✓
```

Exit codes :

- 0 — VERIFIED (everything passed)
- 1 — VERIFIED with WARNINGS (e.g., no TSA anchors, --public-key missing)
- 2 — FAILED (signature, hash, Merkle, or TSA validation failed)
- 3 — file error (not found, format unknown, parse failed)

## Verifying a spotlight (single-event proof)

```bash
carvetrace verify /disputes/tx-456.pdf
```

Output :

```
✓ File type           : SPOTLIGHT
  Schema              : carvetrace.spotlight.v1
  Tx ID               : tx-456
  Leaf index          : 42 of 1000
  Chain root          : 7f3a...c821
✓ Merkle inclusion    : VALID
Overall: VERIFIED ✓
```

The spotlight does NOT require `--public-key` — the Merkle inclusion proof
self-validates against the embedded chain root. To additionally confirm the
chain root was signed by the producer, include the spotlight inside a wider
report or check it against the producer's published chain head.

## Periodic vs spotlight : when to use which

| Need | Use |
|---|---|
| "Prove the chain over May 2026 was VERIFIED" | `carvetrace report --since ... --until ...` |
| "Reconcile signed events against PostgreSQL + ship a verdict to the auditor" | `carvetrace reconcile --output-report` |
| "Prove transaction tx-456 was signed and is in the chain" | `carvetrace prove-event --tx-id tx-456` |
| "Verify any of the above offline" | `carvetrace verify <file>` |

## See also

- `reconcile-guide.md` — full reconcile flow + flags
- `tsa-anchoring-guide.md` — TSA configuration + threat model
- `ai-compliance-guide.md` — AI Act Article 12 patterns
- `capabilities-inventory.md` Section 7 (CLI subcommands) + Section 9 (Article 12)
