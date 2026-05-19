# CarveTrace Verifier Guide

> The verifier is the *don't trust, verify* surface : any third party
> (auditor, regulator, customer's compliance team) can cryptographically
> validate any CarveTrace report without trusting the CarveTrace
> backend or the operator's signing infrastructure.

## Three implementations, byte-identical verdicts

| Verifier | Where it runs | Use case |
|---|---|---|
| **Java** (`carvetrace-verify`) | Operator infrastructure, CI pipelines, CLI tools | Day-to-day operations + chain-aware Level 2 verification |
| **Python** (`carvetrace-verify-python`) | Forensic investigator workstations | Independent re-verification by a third-party expert (Python is more accessible than a Java binary) |
| **WASM** (`carvetrace-verify-wasm`) | `verify.carvetrace.com` browser demo | Public-facing self-service verification by anyone with a browser |

The cross-impl harness (`carvetrace-verify-python/tools/run_cross_impl.py`)
asserts that the three verifiers produce **byte-identical verdicts** on
the same input fixtures. This is the integrity guarantee for the
*verifier don't trust* argument — pinning to one verifier impl never
locks you in.

## Supported formats (v0.3)

The Java verifier (canonical) currently dispatches on six formats
via the `carvetrace verify <file>` auto-detect chain :

| # | Format | Schema version | Extension(s) | Notes |
|---|---|---|---|---|
| 1 | `CanonicalReport` (rendered) | `carvetrace.canonical-report.v1.2` | `.pdf`, `.html`, `.md`, `.json` | The periodic compliance report (USER.REPORT.UPGRADE.V2). Carries `tsa_anchors` including RFC 3161 AND OpenTimestamps Bitcoin-upgrade anchors. |
| 2 | `SpotlightProof` (rendered) | `carvetrace.spotlight-proof.v1` | `.json` | Single-event proof for forensic deep-dive |
| 3 | `AnnexIvAuditTrailSupplement` (proto-binary) | `carvetrace.annex-iv-supplement.v1` | `.pb` | AI Act Annex IV supplement (CARVETRACE.AI_ACT.ANNEX_IV_REPORT) |
| 4 | `RetentionProof` (proto-binary) | `carvetrace.retention-proof.v1` | `.pb` | Article 12.3 retention proof-of-existence |
| 5 | `TamperReport` (proto-binary) | `carvetrace.tamper-report.v1` | `.pb` | Signed tampering observation envelope |
| 6 | `.ctp` (witness proof) | n/a (magic `CTP1`) | `.ctp` | **DEPRECATED v0.3** — prints deprecation banner ; removed in v0.4 (see [`migration/ctp-removal.md`](migration/ctp-removal.md)) |

The verifier tries each branch in order and dispatches to the first
one whose schema_version / shape matches.

## Cross-implementation capability matrix (v0.3)

Three reference verifiers exist : Java (canonical, v0.3+), Python (v0.3
AI Act parity shipped 2026-05-18), WASM (v0.3 AI Act parity shipped
2026-05-18, RetentionProof preimage v0.3.1).

| Capability | Java verifier | Python verifier | WASM verifier |
|---|---|---|---|
| `CanonicalReport` v0.2 (rendered, `.ctp` envelope path) | ✅ | ✅ | ✅ |
| `CanonicalReport` v0.3 (proto-binary, with v0.3 TsaAnchor) | ✅ | ❌ (v0.4) | ❌ (v0.4) |
| `CanonicalReport` v1.2 (range Merkle root) | ✅ | ❌ (v0.4) | ❌ (v0.4) |
| `SpotlightProof` | ✅ | ✅ | ✅ |
| `AnnexIvAuditTrailSupplement` | ✅ | ✅ | ✅ |
| `RetentionProof` | ✅ | ✅ | 🟡 (RetentionProof preimage v0.3.1) |
| `TamperReport` | ✅ | ❌ (v0.3.1) | ✅ (v0.3 WASM Scope B) |
| `Article12CoverageReport` | ✅ | ✅ | ✅ |
| `.ctp` witness (deprecated) | ✅ (deprecation banner) | ✅ | ✅ |
| RFC 3161 TSA anchor — signature verify | ✅ | ✅ | ❌ (codec only — wasm32-friendly CMS crate pending) |
| **OpenTimestamps Bitcoin upgrade — verify** | ✅ | ❌ (v0.4) | ❌ (v0.4 — Scope C, blocked on zero-network promise) |
| **OpenTimestamps Bitcoin upgrade — display** | ✅ | ❌ | ✅ (v0.3 WASM Scope A — proto fields 5-9 + explorer URLs, `verified_by_wasm: false` flag) |
| Algorithm-agility (`signature_algorithm`) | ECDSA-P256 default + reject unknown | ECDSA-P256 only | ECDSA-P256 only |

**VCP Axis 5 honoured for v0.3** : the *"any third party can re-verify
any signed v0.3 report without trusting CarveTrace"* commitment holds
across all three runtimes for `AnnexIvAuditTrailSupplement` and
`Article12CoverageReport` (and now `TamperReport` via the Java + WASM
lanes). v0.2 reports remain verifiable in all three runtimes for
backward compatibility with archived audit trails.

**Honesty correction landed in WASM Scope A+B (2026-05-19)** :
- WASM does NOT verify v0.3-shape `CanonicalReport` (the proto-binary
  variant carrying v0.3 TsaAnchor entries). The earlier matrix row "✅
  (v0.2 schema)" referred to the `.ctp` envelope path only ; the new
  matrix splits the two rows for clarity.
- WASM does NOT verify RFC 3161 token signatures — the `src/anchor.rs`
  module parses the token's outer ASN.1 shape but defers CMS signature
  validation pending a wasm32-friendly Rust CMS crate. The Java + Python
  verifiers DO verify the token signature.
- WASM DISPLAYS Bitcoin block reference fields (proto fields 5-9 on
  `TsaAnchor`) with explorer cross-check URLs but does NOT independently
  re-verify the Bitcoin proof tree. The `verified_by_wasm: false` flag
  in the JSON output makes this explicit.

`RetentionProof` length-prefixed preimage on WASM is the remaining
v0.3.1 follow-up. OpenTimestamps Bitcoin-chain verification (Scope C)
remains Java-only in v0.3+ — operator decision required on relaxing
the WASM verifier's zero-network-after-load privacy promise.

## OpenTimestamps verifier output

When `carvetrace verify` encounters an `OpenTimestamps:*` anchor, it routes
through `OtsService` (java-opentimestamps) instead of the RFC 3161 BouncyCastle
path. Three possible verdicts :

- **`✓ TSA anchor i/N : OpenTimestamps:... BITCOIN BLOCK <N>`** —
  cross-checked by the library's internal 2-explorer consensus
  (Blockstream + Mempool). Exit-code 0.
- **`⏳ TSA anchor i/N : PENDING_BITCOIN_CONFIRMATION (OpenTimestamps:...)`** —
  partial proof valid ; calendar has not yet bundled the digest into a
  Bitcoin block. Exit-code 0 (this is honest success, not failure).
- **`✗ TSA anchor i/N : FAILED — <status>`** — deserialize failure,
  calendar-unreachable, explorer-disagreement, etc. Exit-code 2.

A single `carvetrace verify` call performs a live upgrade attempt for
any not-yet-upgraded anchor (the slow path calls
`OtsService.upgrade()`), so PENDING → BITCOIN_VERIFIED state changes are
picked up automatically without an out-of-band `tsa-upgrade-ots` run.

For the full lifecycle including operator workflows for batch upgrade
and re-sign, see [`opentimestamps-guide.md`](opentimestamps-guide.md).

## Verification levels

### Level 1 — File-only (always available)

What it checks :
- Format auto-detection
- ECDSA-P256 signature verification with the embedded producer public
  key (or against `--public-key <pem>` if supplied)
- TSA anchors embedded in the report (RFC 3161 / OpenTimestamps)
- Per-format structural checks (Merkle root self-consistency,
  required fields)

What it does NOT check :
- That the events the report references actually exist in any
  particular chain (the report is self-contained ; you trust the
  signature, not the chain)

Use Level 1 when : you have a report file and the producer's public
key, but no access to the operator's chain.

### Level 2 — Chain-aware (optional, `--chain <path>` flag)

Level 1 PLUS :
- For `AnnexIvAuditTrailSupplement` : recompute the `range_merkle_root`
  by walking the chain over the declared range ; assert it matches
  the value the report claims
- For `RetentionProof` : recompute the Merkle inclusion path against
  the current chain root ; assert the event hash is reachable
- For `TamperReport` : verify the bracketing TSA anchors are present
  in the chain

Use Level 2 when : you have read access to the operator's chain
storage and want to assert "this report describes the real chain
state, not just a signed claim about it".

### Sample output

Level 1 :

```
$ carvetrace verify annex-iv-supplement.pb

✓ File type           : ANNEX IV AUDIT TRAIL SUPPLEMENT
  Schema version      : carvetrace.annex-iv-supplement.v1
  Reporting period    : 2026-04-01..2026-04-30
✓ Signature           : VALID (producer key fingerprint: ab12...)
✓ TSA anchors         : 3 anchors, all VALID
✓ Range Merkle root   : self-consistent
Overall: SIGNED, NOT TAMPERED ✓
```

Level 2 (with `--chain`) :

```
$ carvetrace verify annex-iv-supplement.pb --chain /var/lib/carvetrace/payments

[Level 1 output above]
✓ Range completeness  : VERIFIED (50 events, sequence continuous, root recomputed matches)
Overall: SIGNED, NOT TAMPERED, RANGE COMPLETE ✓
```

> **Note (v0.3.x)** : Level 2 is implemented per-format, not via a
> unified `--chain` flag yet. Today : `RetentionProof` verifier reads
> the chain when supplied ; the unified `--chain` CLI flag is a v0.3.1
> deliverable.

## How to verify

### Option 1 — Operator CLI (Java)

```bash
carvetrace verify /path/to/report.pdf
carvetrace verify /path/to/annex-iv.pb
carvetrace verify /path/to/retention-proof.pb
```

### Option 2 — Forensic expert (Python)

```bash
pip install carvetrace-verify
python -m carvetrace_verify /path/to/report.pdf
```

### Option 3 — Self-service (browser)

Drag-and-drop a report onto `verify.carvetrace.com` (deferred —
deployment is part of the v0.3.1 / v0.4 milestone). Until that's
live, use Option 1 or 2.

## Verifier don't trust pattern

CarveTrace's compliance pitch hinges on **the regulator (or
customer's auditor) being able to verify without trusting CarveTrace**.
The three-impl + byte-identical-verdicts + open-source verifier
combination is what makes that argument credible :

- No CarveTrace binary in the verification path
- No CarveTrace backend in the verification path
- Three independent implementations cross-checking each other
- Schema versions printed in every verdict so a future verifier knows
  exactly which format it's reading

This is VCP Axis 5 (*"independent verifiability"*) — verbatim.

## What's shipped vs deferred

| Surface | Status |
|---|---|
| Java verifier dispatch on 5 formats | ✅ shipped |
| ECDSA-P256 signature verification (algorithm-agility) | ✅ shipped |
| TSA anchor verification (RFC 3161 + OpenTimestamps) | ✅ shipped |
| `.ctp` deprecation banner | ✅ shipped (v0.3.x) |
| Migration guide `migration/ctp-removal.md` | ✅ shipped |
| Unified `--chain` flag for cross-format Level 2 | 🗎 DEFERRED (v0.3.1) — per-format chain support exists piecewise today |
| `.ctp` full removal (Java + Python + WASM + SDK packager + 22 corpus fixtures) | 🗎 DEFERRED (v0.4 milestone) — see migration doc for the rip-out scope |
| Python verifier parity for new AI Act formats (Annex IV, RetentionProof) | 🗎 DEFERRED — Python verifier covers the V2 formats today ; AI Act format support follows |
| WASM verifier parity + `verify.carvetrace.com` deployment | 🗎 DEFERRED — same status as Python ; bundle-size budget must be respected after .ctp removal |
| Cross-impl harness on new fixtures | 🗎 DEFERRED — harness exists for V2 formats ; AI Act formats follow Python + WASM parity |

## See also

- `ai-act-events.md` — what the AI Act formats record
- `ai-act-annex-iv-supplement.md` — the supplement format details
- `article-12-3-retention.md` — `RetentionProof` details
- `migration/ctp-removal.md` — `.ctp` deprecation timeline
- `what-carvetrace-proves.md` — the cryptographic invariants the verifier asserts
