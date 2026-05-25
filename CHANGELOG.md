# Changelog

All notable changes to CarveTrace are documented in this file.

Format : [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versioning : [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

**Status note (2026-05-25):** the v0.3 "Run reconcile" → "Open AI
compliance hub" UI swap entry below references the Reconcile feature,
which was removed entirely in v0.4 (TD-RECONCILE-REPORT-GHOST chantier
+ Phase B of reconcile removal). The v0.3 entry remains accurate
to what shipped at the time ; the v0.4 removal will be documented in
the v0.4 changelog entry when v0.4 is cut.

## [0.3.0] — Unreleased (target 2026-Q2)

The **AI Act vertical pivot** release. CarveTrace pivots from a generic
distributed-event platform (v0.2.x) to a focused EU AI Act Article 12 +
Annex IV compliance evidence engine.

### Added

- **Article 12.2(a) operator identification** — `OperatorIdentity` +
  `OperatorType` enum + `OperatorHandover` on `AiSessionStarted/Ended` ;
  `Article122aAudit` (5-item compliance audit) ; `OperatorPseudonymizer`
  (HMAC-SHA-256, env-var salt, clear-text refusal) ; SDK
  `OperatorIdentityBuilder` + `OperatorAutoResolver` ; Spring Security
  conditional auto-resolver ; `carvetrace operator-audit` CLI.
- **Article 12.2(c) + 12.4 biometric matching** — `BiometricMatchEvent` +
  `MatchCandidate` + `MatchOutcome` proto ; `Article124Audit` (6-item
  obligation audit, privacy-by-design template-hash enforcement) ;
  `carvetrace biometric-audit` CLI.
- **Article 12.3 retention** — `RetentionPolicyDeclaration` +
  `RetentionEnforcement` + `RetentionProof` + `SubjectKeyRevocation`
  proto ; `RetentionPolicyValidator` (180-day minimum + strategy gate) ;
  `RetentionProofBuilder` + `RetentionProofVerifier` ; `carvetrace verify
  <retention-proof.proto>` auto-detect.
- **AI Act primitives (work order 01)** — `ModelRegistrationEvent` (9
  new fields extending v0.2 ModelRegistration), `DatasetReferenceEvent`,
  `BiasMonitoringEvent` + `FairnessMetric` ; SDK helpers
  `AiActEvents.writeModelRegistration / writeDatasetReference /
  writeBiasMonitoring` ; CLI subcommands `model-register`,
  `dataset-reference`, `bias-attest`.
- **Annex IV supplement** — `AnnexIvAuditTrailSupplement` proto (24
  fields, 6 typed sub-sections : ModelRegistrationSummary,
  DatasetReferenceSummary, BiasMonitoringSummary, TamperingObservation,
  HumanOversightStatistics, AuditTrailIntegrity, InferenceStatistics) ;
  `AnnexIvSupplementSerializer / Signer / Verifier / Builder` ; 4 PDF /
  HTML / MD / JSON renderers ; `carvetrace ai-act-report` CLI.
- **VCP alignment** — `signature_algorithm` field on every Attestation
  (algorithm-agility for PQC migration) ; `OpenTimestampsClient`
  (multi-calendar failover, alongside RFC 3161 TSA).
- **CLI grouping** — `carvetrace ai-act` group command bundling all AI
  Act subcommands ; unified `carvetrace ai-act audit` dispatcher
  (Article 12.2(a) + 12.4 in v1) ; backward-compat top-level aliases for
  every existing command name.
- **UI AI Act compliance hub** — `/ai-compliance` page with 6 Article-12
  obligation status cards + quick actions + recent-AI-Act-events ;
  `ComplianceStatusBadge` shared component ; sidebar reordered to put
  compliance first.
- **Verifier extensions** — `VerifyCommand` dispatch on
  `AnnexIvAuditTrailSupplement` + `RetentionProof` (in addition to
  CanonicalReport / SpotlightProof / CTP).
- **Documentation** — `ai-act-events.md`, `ai-act-annex-iv-supplement.md`,
  `article-12-2a-operator-identification.md`,
  `article-12-2c-12-4-biometric.md`, `article-12-3-retention.md`,
  `verifier-guide.md`, `ui-ai-act-guide.md`, `cli-reference.md`,
  `security-overview.md`, `security-known-limitations.md`,
  `migration/ctp-removal.md`.

### Changed

- **`.ctp` deprecated** (Decision D1, 2026-05-15) — `.ctp` witness
  format still verifiable in v0.3.x but prints a deprecation banner ;
  try-chain reorders `.ctp` to last position. Full code removal is the
  v0.4 milestone.
- **Dashboard quick actions** — "Open AI compliance hub" replaces
  "Run reconcile" as primary action ; "Generate Annex IV supplement"
  replaces generic "Generate report".

### Security

- **SEC-001 remediated** — `CarveTamperReportEmitter` swapped
  `new Random()` → `SecureRandom` for filename suffix (low severity,
  no crypto role).
- 7 Medium findings (SEC-002 through SEC-008) documented in
  `docs/security-known-limitations.md` with v0.4 remediation plans.

### Deprecated

- `.ctp` witness format (will be removed in v0.4)
- `carvetrace compare` CLI subcommand (depends on `.ctp`, deprecated alongside)

### Test counts

| Module | v0.2.12 | v0.3.0 | Delta |
|---|---|---|---|
| `carvetrace-protocol` | 202 | 205 | +3 |
| `carvetrace-verify` | 317 | 350 | +33 |
| `carvetrace-cli` | 309 | 318 | +9 |
| `carvetrace-sdk-spring-boot-starter` | 101 | 106 | +5 |
| `carvetrace-ui-web` | 32 | 36 | +4 |
| `carvetrace-sdk-java-core` | (baseline) | +7 | +7 |
| **TOTAL v0.3 delta** | | | **+61** |

## [0.2.12] — 2026-05-15

Closure of the v0.2 distributed-event-platform line. See individual
SHIP_*.md reports in the repo for v0.2.x history.

---

For older history see git log + the `SHIP_*.md` files at the repo root.
