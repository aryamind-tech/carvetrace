# CarveTrace Roadmap

CarveTrace is an AI Act compliance evidence engine. This document
outlines our development trajectory.

**No dates are promised.** Priorities adjust based on customer feedback.

## Current : v0.3.0 — Article 12 Full Coverage

Released features (the 13 work orders shipped 2026-05-15 → 2026-05-17) :

### Article 12 obligations

| Article | What it covers | Where it lives |
|---|---|---|
| 12.1 | Automatic recording capability | `carvetrace-sdk-java-core` chain primitive |
| 12.2(a) | Operator identification in sessions | `OperatorIdentity` on `AiSessionStarted/Ended` + `Article122aAudit` + Spring Security auto-resolver |
| 12.2(b) | Dataset reference events | `DatasetReferenceEvent` proto + SDK helper + CLI |
| 12.2(c) | Input data with match traceability | `BiometricMatchEvent` (when biometric) ; `AiInferenceEvent.input_data_reference` otherwise |
| 12.2(d) | Human oversight events | `HumanOversightEvent` (shipped pre-v0.3) |
| 12.3 | Retention with cryptographic proof | `RetentionPolicyDeclaration` / `RetentionEnforcement` / `RetentionProof` + 180-day minimum enforcement |
| 12.4 | Biometric matching specialisation | `BiometricMatchEvent` + `Article124Audit` (6 obligation items) |

### Annex IV supplement

`AnnexIvAuditTrailSupplement` — signed, deterministic, schema-versioned
proto that consolidates a reporting-period summary into a single
cryptographically-attested package. 6 typed sub-sections
(ModelRegistrationSummary, DatasetReferenceSummary, BiasMonitoringSummary,
TamperingObservation, HumanOversightStatistics, AuditTrailIntegrity).

### Verifiable in Java + Python + WASM

Open-source verifier implementations producing byte-identical verdicts
across runtimes. The *"don't trust, verify"* pattern (VCP Axis 5) is
the core compliance pitch — any third party can re-verify any signed
report without trusting the CarveTrace backend.

### Privacy-by-design

- Operator pseudonymisation (HMAC-SHA-256, env-var-only salt, audit refuses clear-text)
- Biometric template hashes only (raw templates structurally rejected by `Article124Audit`)
- GDPR Article 17 crypto-shredding via `SubjectKeyRevocation`

### VCP alignment

- Algorithm-agility (`signature_algorithm` field on every Attestation, PQC-ready)
- OpenTimestamps anchoring — **full Bitcoin roundtrip**, not just partial proof : `OpenTimestampsClient` requests a calendar partial proof at report time ; `OtsService` (java-opentimestamps wrapper) upgrades the partial proof to a Bitcoin-confirmed proof on a 1-6 h window ; `carvetrace verify` and `carvetrace tsa-upgrade-ots` surface the Bitcoin block reference with 2-explorer cross-check. Verified end-to-end on Bitcoin mainnet block 949900 (2026-05-18) — see [`docs/ots-e2e-test.md`](docs/ots-e2e-test.md).
- Three-layer architecture (Event Integrity / Collection Integrity / External Verifiability)

## Next : v0.3.1 — operator ergonomics

Smaller follow-up release focused on closing v0.3 deferrals :

- Unified `--chain` flag for cross-format Level 2 verification
- SDK helper `AiActEvents.writeBiometricMatch(...)` (pattern of existing 3 helpers)
- CLI session emission commands (`carvetrace session start / end / handover`)
- Annex IV supplement `OperatorActivityStatistics` + `BiometricMatchStatistics` typed sections

## v0.4 candidates (priority TBD)

Major candidates being considered based on customer feedback :

### `.ctp` full removal (Decision D1 milestone)

- `.ctp` reader / writer / SDK packager rip-out across Java + Python + WASM
- 22 corpus fixtures migrated to AI Act formats
- ~5,000 LOC removal estimate
- See `docs/migration/ctp-removal.md` for full scope

### Security audit medium findings remediation

Seven Medium findings tracked in `docs/security-known-limitations.md` :
- SEC-002 : refuse-start on public bind without proxy whitelist
- SEC-003 : CT/RFC 6962 Merkle prefix migration
- SEC-004 : explicit TSA weak-algorithm refusal
- SEC-005 : CLI canonical-path validation
- SEC-006 : TSA URL SSRF allowlist
- SEC-007 : PEM filesystem permission check
- SEC-008 : automated CVE scanning in CI

### Multi-language SDK

- Python SDK native (vs Java sidecar)
- Node.js SDK
- Currently deferred — sidecar pattern available today

### Reconcile rebuild

- Reconcile vs business database via PITR
- Currently de-prioritised (CARVETRACE.LEGACY_CLEANUP HOLD post-Discovery)
- Will rebuild if customer demand validates

### Verticalised profiles

- HR Tech profile pre-configured
- Healthcare AI profile
- Credit scoring profile
- Currently deferred — generic Article 12 covers all profiles

### UI sub-pages + backend coverage endpoints

Per the v0.3 UI ship report deferrals :
- Per-Article dedicated sub-pages (Models / Datasets / Bias / Sessions / Biometric / Retention list+detail)
- `/ai-act/coverage` backend endpoint for Dashboard "Article 12 coverage %" card
- Settings restructuration with per-feature tabs

### CI infrastructure

- Linting strict (Checkstyle / ESLint / Clippy / Black)
- Coverage thresholds enforced
- Automated CVE scanning
- Branch protection on `main`
- Release automation (Maven Central / npm / crates.io / PyPI)

## Long term

- **Standards body engagement** — NIST NCCoE submission (VCP-aligned approach) ; ISO/IEC 42001 alignment study
- **Post-quantum migration** — `signature_algorithm` field already in place ; migration to Dilithium / Falcon when standards mature
- **Federation** — cross-organisation audit trails between multiple producers
- **Confidential computing** — Intel SGX / AMD SEV / AWS Nitro integration
- **Real-time SLA monitoring** — deferred from prior exploration

## Supply-chain monitor items

Dependencies that need a periodic health re-check because they are pinned at versions
with slow upstream maintenance cadence. Pinned for v0.3 ; revisit each item every
release cut and decide whether to upgrade, replace, or reimplement.

- **`com.eternitywall:java-opentimestamps:1.20`** (LGPL-3) — powers the OpenTimestamps
  Bitcoin-upgrade roundtrip. Last upstream commit 2024-07 ; no GitHub Releases tagged.
  Apache-2.0 reimplementation is a **v0.5 candidate** if upstream stalls further or if a
  prospect surfaces an LGPL incompatibility we can't structure around. CarveTrace's
  `OtsService` interface is the seam for a future swap — see
  `carvetrace-verify/src/main/java/com/carvetrace/verify/tsa/ots/OtsService.java`.
  License posture details + LGPL-§4 compliance path : `LICENSING.md` at repo root.

## Contributing to the roadmap

Customer feedback drives prioritisation. Reach us at :

- `security@aryamind.com` for security disclosures
- `product@aryamind.com` for feature requests

## See also

- `CHANGELOG.md` — what changed in each release
- `RELEASE_NOTES_v0.3.0.md` — narrative summary of v0.3.0
- `docs/code-quality.md` — code-quality standards
- `docs/security-overview.md` — security audit + 5-axis findings
