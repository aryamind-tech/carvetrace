# Migration — `.ctp` format removal (v0.3 → v0.4)

> **Status (v0.3.x)** : DEPRECATED. `.ctp` verification still works but
> prints a deprecation banner.
>
> **Status (v0.4.x, planned)** : REMOVED. `.ctp` files will no longer
> be readable by the v0.4 verifier ; users must re-generate reports in
> the AI Act formats below.

## Why

`.ctp` was the v0.2 witness-proof container format — a Merkle proof
of a chain range, serialised with magic bytes `CTP1` and a custom
framing. It served the v0.2 distributed-event-platform pivot.

The v0.3 AI Act vertical pivot replaces `.ctp` with five
domain-specific report types, each carrying its own embedded
attestation and schema_version :

| v0.3 format | Schema version | Replaces |
|---|---|---|
| `AnnexIvAuditTrailSupplement` | `carvetrace.annex-iv-supplement.v1` | `.ctp` for compliance evidence packages |
| `RetentionProof` | `carvetrace.retention-proof.v1` | `.ctp` for retention proof-of-existence |
| `TamperReport` | `carvetrace.tamper-report.v1` | `.ctp` for tamper-evidence packaging |
| `CanonicalReport` | `carvetrace.canonical-report.v1.2` | `.ctp` for periodic chain reports |
| `SpotlightProof` | `carvetrace.spotlight-proof.v1` | `.ctp` for single-event proof |

Each format has a verifier (Java + Python + WASM) that produces
byte-identical verdicts across implementations.

Decision D1 (operator-validated 2026-05-15) : `.ctp` is removed for
the v0.3 AI Act vertical because (a) the AI Act formats are richer
(typed sections, per-Article signatures, embedded TSA anchors) and
(b) supporting both formats forever doubles the verifier surface.

## Timeline

| Release | Behaviour |
|---|---|
| v0.2.x | `.ctp` is primary format ; AI Act formats are emerging |
| v0.3.0–0.3.x | `.ctp` verification still works ; banner warns of deprecation ; AI Act formats are primary |
| v0.4.0 (planned) | `.ctp` reader / writer / SDK packager removed entirely ; 22 corpus fixtures retired ; verifier rejects `.ctp` with the friendly error message below |

## Migration path

### Option 1 — Re-generate the AI Act report (recommended)

The data behind a `.ctp` witness proof is still in your chain. Re-
generate the equivalent AI Act report :

```bash
# Annex IV supplement for a time range
carvetrace ai-act ai-act-report \
    --carve-data /var/lib/carvetrace/payments \
    --signing-key /etc/carvetrace/keys/producer.pem \
    --range 2026-04-01..2026-04-30 \
    --output /tmp/annex-iv-supplement.pdf

# Retention proof for a specific event
carvetrace retention proof \
    --carve-data /var/lib/carvetrace/payments \
    --signing-key /etc/carvetrace/keys/producer.pem \
    --event-hash <hex> \
    --output /tmp/retention-proof.pb

# Single-event spotlight proof (forensic)
carvetrace spotlight \
    --carve-data /var/lib/carvetrace/payments \
    --event-hash <hex> \
    --output /tmp/spotlight.json
```

### Option 2 — Keep the v0.2 verifier for legacy archives

If you have `.ctp` archives that pre-date the chain you currently
operate (e.g. you migrated chains across `.ctp` boundaries), pin a
v0.2.x verifier for the legacy archive set :

```bash
# Maven coordinate :
# com.carvetrace:carvetrace-verify:0.2.11
```

The v0.2.x verifier remains available indefinitely for legacy use.

### Option 3 — Extract the witnessed events first

If the `.ctp` is the only place a particular event payload lives,
extract it before v0.4 :

```bash
# Read the .ctp + emit each subject event as JSON
carvetrace verify legacy.ctp --print-subjects --format json > subjects.json
```

(`--print-subjects` is shipped in v0.3.x deprecation window only.)

## What gets removed in v0.4

| Component | Lives in | Lines (approx) |
|---|---|---|
| `CtpFileReader` + `CtpFileWriter` + `CtpFile` | `carvetrace-verify/CtpFile*` | 600 |
| `CtpVerifier` | `carvetrace-verify/CtpVerifier.java` | 250 |
| `CtpWitnessProof` proto + generated classes | `carvetrace-verify/src/main/proto/ctp_witness_proof.proto` | 200 |
| `CarvePackager` + writer interface + 2 filesystem impls | `carvetrace-sdk-java-core/persistence/` | 800 |
| Python `.ctp` parser + corpus fixtures (22) | `carvetrace-verify-python/` | 1,500 + fixtures |
| Rust/WASM `.ctp` parser + bundle bloat | `carvetrace-verify-wasm/` | 900 + bundle |
| `compare` CLI sub-command (reads two `.ctp` files) | `carvetrace-cli/compare/` | 400 |
| Cross-impl harness fixtures | `carvetrace-verify-python/tools/` | (config) |

Net removal estimate : ~5,000 lines of Java + Rust + Python ; ~22
corpus fixture files ; ~150 KiB drop in WASM bundle size.

## Implementation status (current — v0.3.x)

- ✅ Verifier prints deprecation banner on `.ctp` verification
- ✅ `.ctp` try-branch moved to last position in CLI auto-detect chain
- ✅ All Java `Ctp*` classes marked `@Deprecated(since="0.3", forRemoval=true)` — `CtpFile`, `CtpFileReader`, `CtpVerifier`, `CtpParseException`, `gen.CtpFileWriter`
- ✅ Runtime `WARNING` log emitted once-per-JVM on first `CtpFileReader.parse(...)` call
- ✅ This migration document
- 🗎 Full cross-repo removal — v0.4 milestone :
  - Delete `Ctp*` classes + `CtpWitnessProof` proto + generated code
  - Cascade: rewrite `ContentVerifier` / `NonExistenceProof` / `ProofGenerator` / `EnvelopeFileReader` to not depend on `.ctp` framing
  - Delete `CarvePackager` + filesystem writers in SDK
  - Python verifier rip-out + AI Act format parity
  - WASM verifier rip-out + AI Act format parity
  - 22 corpus fixtures migrated to AI Act formats
  - Delete `compare` CLI subcommand

## See also

- `verifier-guide.md` — current verifier surface (Java + Python + WASM)
- `ai-act-events.md` — backend event lifecycle that AI Act formats record
- `ai-act-annex-iv-supplement.md` — the primary `.ctp` replacement for compliance packages
