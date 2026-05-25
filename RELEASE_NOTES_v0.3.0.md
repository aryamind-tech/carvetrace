# CarveTrace v0.3.0 — Release Notes

> **Status** : Pre-release. Not yet tagged on remotes — see "Release
> mechanics" below for the operator-approval gate.
>
> **Status note (2026-05-25):** the "Legacy cleanup (HOLD)" section
> below contains a v0.3-era statement "will rebuild reconcile if
> customer demand validates". After v0.4, this is no longer the plan:
> the reconcile feature was removed structurally and will not be
> rebuilt — a verification that returns "clean" against a
> misconfigured external source is a false-proof risk inconsistent
> with the chain's fail-closed posture. The v0.3 statement is
> preserved as historical record of the v0.3-era forward-looking
> position.

## TL;DR

CarveTrace v0.3.0 is the **AI Act vertical pivot** release. We move
from a generic distributed-event platform (the v0.2 line) to a focused
EU AI Act Article 12 + Annex IV compliance evidence engine.

The compliance officer can now :

- See Article 12 coverage at a glance (`/ai-compliance` UI hub)
- Audit individual sessions (`carvetrace operator-audit`)
- Audit biometric matches (`carvetrace biometric-audit`)
- Generate signed Annex IV supplements (`carvetrace ai-act-report`)
- Verify any signed report without trusting CarveTrace (Java + Python + WASM verifiers)

Every Article 12 obligation has a cryptographic primitive backing it.
Every signed artefact carries algorithm-agility (`signature_algorithm`
field) for the post-quantum migration. Every operator identifier is
HMAC-pseudonymised before it enters the chain.

## What's new — the 13 work orders

Each work order has its own SHIP report at the repo root. This
section is a narrative summary.

### 01 — AI Act Primitives

Three new lifecycle event types : `ModelRegistrationEvent` (extended
with 9 new fields), `DatasetReferenceEvent`, `BiasMonitoringEvent`.
Cross-impl byte-identity via `LifecycleSchemaHashes`. SDK helpers
`AiActEvents.write*`. CLI subcommands `model-register`,
`dataset-reference`, `bias-attest`.

### 02 — Annex IV Audit Trail Supplement

The flagship report type. A signed, deterministic, schema-versioned
proto that consolidates a reporting period into a single
cryptographically-attested package. 6 typed sub-sections matching
Annex IV §1-§7. Builder + serializer + signer + verifier. PDF + HTML +
MD + JSON renderers. `carvetrace ai-act-report` CLI walks the chain
and produces the package.

### 03 — VCP Alignment

Three implementation deliverables :

- `signature_algorithm` field on every Attestation (PQC migration seam, refusing `SIGNATURE_ALGORITHM_UNKNOWN`)
- `OpenTimestampsClient` with multi-calendar failover (alongside the existing RFC 3161 TSA support)
- **CARVETRACE.OTS.COMPLETE_ROUNDTRIP** : Bitcoin upgrade + verify path is working, not aspirational. The 1-6h calendar-to-block confirmation is followed end-to-end by `carvetrace tsa-upgrade-ots` + `carvetrace verify`. Triple-source ground-truth check (library + Blockstream + Mempool) confirmed against real Bitcoin mainnet block 949900 on 2026-05-18. See `docs/ots-e2e-test.md` for verbatim evidence and `docs/opentimestamps-guide.md` for the full lifecycle.

Plus documentation : three-layer architecture, threat model, OpenTimestamps integration, full Bitcoin-upgrade lifecycle guide, dual-license posture (`LICENSING.md`).

### 04 — User report upgrade V2

Shipped pre-v0.3 (closing the V2 line). Range-completeness verifier,
signed TamperReport family, TSA auto-anchoring, cross-impl harness.

### 05 — Legacy cleanup (HOLD)

On hold post-Discovery — will rebuild reconcile if customer demand
validates.

### 06 — Article 12.3 Retention

`RetentionPolicyDeclaration` + `RetentionEnforcement` + `RetentionProof`
+ `SubjectKeyRevocation` proto. `RetentionPolicyValidator` (180-day
minimum + strategy gate + ISO-8601 parser). `RetentionProofBuilder` +
`RetentionProofVerifier` (deterministic preimage + ECDSA + Merkle
inclusion). `carvetrace verify <retention-proof.proto>` auto-detect.
GDPR Article 17 crypto-shredding via `SubjectKeyRevocation`.

### 07 — Article 12.2(c) + 12.4 Biometric

`BiometricMatchEvent` + `MatchCandidate` + `MatchOutcome` proto.
Privacy-by-design : only template hashes, never raw biometric data.
`Article124Audit` (6 obligation items : PERIOD_OF_USE,
REFERENCE_DATABASE, INPUT_DATA, HUMAN_OVERSIGHT,
PRIVACY_TEMPLATE_HASH_SHAPE, REAL_TIME_PUBLIC_FLAG_DOCUMENTED).

### 08 — Article 12.2(a) Operator Identification

`OperatorIdentity` + `OperatorType` + `OperatorHandover` additive on
`AiSessionStarted/Ended`. `OperatorPseudonymizer` (HMAC-SHA-256,
env-var-only salt). `Article122aAudit` (5-item, strict + permissive).
SDK `OperatorIdentityBuilder` + `OperatorAutoResolver` interface.
`SpringSecurityOperatorAutoResolver` + conditional auto-configuration.
`carvetrace operator-audit` CLI.

### 09 — UI AI Act Integration

`/ai-compliance` hub page with 6 obligation status cards + quick
actions + recent-AI-Act-events. `ComplianceStatusBadge` shared
component. Sidebar reordered to put compliance first. Dashboard quick
actions repointed.

### 10 — CLI AI Act Integration

`carvetrace ai-act` group command bundling all AI Act subcommands.
Unified `carvetrace ai-act audit --article {all|12.2a|12.4}` dispatcher.
Backward-compat top-level aliases for every existing command.

### 11 — Verifier AI Act Formats + `.ctp` removal (D1)

`.ctp` witness format demoted to last try-branch and prints a
deprecation banner on successful verification. Migration documented
in `docs/migration/ctp-removal.md`. Full code rip-out (Java + Python +
WASM + SDK packager + 22 corpus fixtures) is the v0.4 milestone.

### 12 — Security Audit (5 axes)

Internal audit across Key Management / Auth & RBAC / Crypto Primitives
/ Attack Surface / Dependencies. 0 Critical, 1 High (CI scanning gap,
documented), 6 Medium documented, 1 Low remediated. Threat model +
trust model + responsible-disclosure policy documented.

### 13 — Code Compliance Roadmap (this release)

`ROADMAP.md` + `CHANGELOG.md` + these release notes + (deferred to
operator approval) actual version bump + tag + push.

## Breaking changes

- **`.ctp` format deprecated** (Decision D1) — still verifiable in
  v0.3.x with a deprecation banner ; removed entirely in v0.4. Migration
  paths in `docs/migration/ctp-removal.md`.
- **ANCHOR_SIMPLIFICATION** (v0.3 follow-up) — the v0.3-pre RFC 3161
  hourly TSA scheduler + manual anchor trigger + TSA status endpoint
  + manual UI button were all removed. Hourly automatic anchoring is
  now the sole responsibility of the OpenTimestamps Bitcoin scheduler ;
  RFC 3161 timestamping happens automatically on every `carvetrace
  report` invocation (mandatory, with a `--allow-no-tsa` dev/test
  escape hatch). See [`docs/timestamping-model.md`](docs/timestamping-model.md)
  for the new mental model and `MIGRATION.md` for the property /
  endpoint / CLI-flag deltas.

## Upgrade guide

There are no production customers on v0.2.x today — the upgrade is a
clean cut. If you have v0.2.x artefacts (`.ctp` archives, etc.), keep
a v0.2.x verifier pinned for the legacy archive set (see migration
doc).

## Article 12 coverage confirmation

| Article | Coverage | Component |
|---|---|---|
| 12.1 | ✅ | SDK chain primitive |
| 12.2(a) | ✅ | `OperatorIdentity` + `Article122aAudit` |
| 12.2(b) | ✅ | `DatasetReferenceEvent` |
| 12.2(c) | ✅ | `BiometricMatchEvent` (when biometric) ; `AiInferenceEvent.input_data_reference` otherwise |
| 12.2(d) | ✅ | `HumanOversightEvent` |
| 12.3 | ✅ | `RetentionPolicyValidator` + `RetentionProofVerifier` (180-day minimum enforced) |
| 12.4 | ✅ | `Article124Audit` (6 items) |

Annex IV §1-§7 : ✅ covered by `AnnexIvAuditTrailSupplement` typed sub-sections.

## Test counts

+61 tests across the v0.3 work orders. See `CHANGELOG.md` table.

## Known limitations (Medium severity, v0.4 plan)

See `docs/security-known-limitations.md` for the 7 Medium findings
with concrete v0.4 remediation plans.

## Release mechanics — operator approval gate

The following release actions require explicit operator approval and
were NOT performed by the v0.3 development pass :

- [ ] Bump `<version>` in every `pom.xml` / `package.json` / `Cargo.toml` / `pyproject.toml` to `0.3.0`
- [ ] `git tag v0.3.0` on all 14 sibling repos
- [ ] `git push --tags`
- [ ] Maven Central publish of `carvetrace-protocol` (open-source verifier deps)
- [ ] npm publish of `carvetrace-ui-web` if applicable
- [ ] PyPI publish of `carvetrace-verify-python`
- [ ] cargo publish of `carvetrace-verify-wasm`
- [ ] GitHub release page (Discovery-call collateral)
- [ ] Branch protection on `main` across all 14 repos
- [ ] CI workflows finalisation per repo (GitHub Actions)

Operator runs the release checklist when ready for Discovery calls.

## See also

- `ROADMAP.md` — what's next (v0.3.1 + v0.4 candidates)
- `CHANGELOG.md` — machine-readable change log
- `docs/security-overview.md` — security posture
- `docs/verifier-guide.md` — verifier don't-trust pattern
- `SHIP_*.md` (29 ship reports at repo root) — per-work-order verdicts
