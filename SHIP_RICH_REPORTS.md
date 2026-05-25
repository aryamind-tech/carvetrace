# SHIP_RICH_REPORTS — CARVETRACE.V04.RICH_REPORTS

**Status note (2026-05-25):** the `reconcile-report` verb and smart-error
mechanism referenced below were renamed/removed in v0.4 as part of the
TD-RECONCILE-REPORT-GHOST chantier. `reconcile-report` is now an alias
for `chain-audit-report` (sunset 2027-07-01) ; the smart-error and 7
hidden reconcile-discriminant flags on `coverage-report` were
hard-deleted. The reconcile feature itself was removed in Phase B of
the same series. This file is preserved as a historical record of the
v0.4 RICH_REPORTS pass.

**Verdict** : RICH_REPORTS_FUNCTIONAL — Phases 1-8 shipped to `origin/v0.4-competitive-closure` 2026-05-19 through 2026-05-20. Phase 9 (build + tests) covered cumulatively. Phase 7 is a UI preview placeholder per operator decision ; in-app rich-report generation arrives in Prompt 03 (Dashboard).

## Phases shipped

| Phase | Subject | Shipped SHAs | Date |
|---|---|---|---|
| 1 | Payload decoder layer (5 first-class + raw fallback) | sdk-java-core `b4e0d37`, protocol `f7b30aa`, carvetrace `0477ee1` | 2026-05-19 |
| 2 | Proto extensions (OperationalSummary, RepresentativeSample, TsaCoverage, FrameworkMapping, privacy_mode + consensus messages Actor/Subject/Decision/References/HumanOversight) | protocol `8ebb013` | 2026-05-20 |
| 3 | Builders + compute layer (ChainEventCursor SPI, RichReportComputer, 3 sampling strategies, B1 builders return v0.4 types) | sdk-java-core `96306b1`, verify `87f90c6`, cli `b8fe9c2` | 2026-05-20 |
| 4a | Audit-shape renderers 8-section rewrite + CLI dispatch regression fix (latent bug since `986604a`) | verify `55e121f`, cli `e2e4b38` | 2026-05-20 |
| 4b | Coverage-shape renderers from scratch + 2 XML renderers (simple signed-XML) | verify `a3fc64a` | 2026-05-20 |
| 5 | CLI rich flags + verb rename (`coverage-report` v0.4 rebind, `reconcile-report` for v0.3) + smart-error + audit RichLayer parity | cli `a6c41ed`, carvetrace `603a813` | 2026-05-20 |
| 6 | Integration + privacy + sampling + perf smoke tests | cli `c3e79ca` | 2026-05-20 |
| 6.1 | TSA anchors wiring (real `TsaAnchorStoreReader` + honest skip) | cli `d307f89` | 2026-05-20 |
| 6.2 | TsaCoverage truth contract tests (real-anchors + honest-skip × 2 commands) | cli `65f448f` | 2026-05-20 |
| 7 | UI preview placeholder (no HTTP endpoint, CLI-for-now notice) | ui-web (in this commit) | 2026-05-20 |
| 8 | Docs (`docs/reports/` 5 files + CLI reference v0.4) | carvetrace `ed5d705` | 2026-05-20 |
| 10 | This ship report | carvetrace (in this commit) | 2026-05-20 |

## Test counts (cumulative, fresh-clone `mvn clean install`)

| Module | Tests | Δ vs pre-RICH_REPORTS |
|---|---|---|
| carvetrace-protocol | 216 | +2 (wire-equivalence rows for rich fields) |
| carvetrace-sdk-java-core | 155 | +14 (decoder layer 4 + rich compute layer 10) |
| carvetrace-verify | 441 | +28 (rebrand + Phase 4a/4b renderer rewrites + rich sections + XML) |
| carvetrace-sdk-spring-boot-starter | 144 | unchanged |
| carvetrace-cli | 355 | +22 (RICH_REPORTS Phase 5/6/6.1/6.2 dispatch + smart-error + integration + perf smoke + TsaCoverage contract) |
| carvetrace-ui-web | 50 | +2 (Phase 7 rich-flags preview placeholder + dynamic CLI command) |
| **TOTAL** | **1361** | **+68** |

0 checkstyle violations across all 5 Maven modules. All shipped phases validated via fresh-clone `mvn clean install` (the durable pre-push rule from REBRAND).

## Bundle / output size deltas

| Format | Before (pre-rich) | After (Phase 4b rich, sample chain) | Δ |
|---|---|---|---|
| Coverage HTML | ~3 KB | ~12 KB | +9 KB (8-section layout + rich tables) |
| Coverage PDF | ~14 KB | ~22 KB | +8 KB |
| Coverage Markdown | ~2 KB | ~10 KB | +8 KB |
| Coverage JSON | proto-to-JSON projection | same shape, +rich-layer fields | size scales with `--sample-size` |
| Coverage XML | new in 4b | ~9 KB | first ship |

100k-event chain projection (per Phase 6 perf smoke at 100 events / <5s) : coverage report < 30s, PDF < 5 MB, JSON < 20 MB targets are achievable IF perf scales linearly. Real 100k bench is operator-run (see Operator Actions below).

## Privacy mode comparison (decoder posture, same chain × 4 modes)

| Mode | Subject ID rewrite | Free-text fields | Use case |
|---|---|---|---|
| `internal` | pass-through (`IdentityPseudonymizer`) | verbatim | self-review (default) |
| `auditor` | re-pseudonymized (audience-scoped HMAC) | verbatim | external auditor under NDA |
| `regulator` | re-pseudonymized (scope-keyed) | verbatim | authority inspection |
| `public` | re-pseudonymized | `"[REDACTED: public mode]"` sentinel | demo / training |

`publicInterestSignalsPreserved` (P1.C) : in `public` mode, biometric Article 5 flags (`real_time_in_public`, `modality`, `reference_database_id`) remain visible despite the redaction posture — without them an external auditor cannot detect prohibited deployments.

**Honest caveat** : the CLI commands today inject `IdentityPseudonymizer` regardless of `--privacy-mode`. Mode `internal` works correctly ; modes `auditor` / `regulator` / `public` record the mode honestly in the report but do NOT actually re-pseudonymize subject IDs (the injected pseudonymizer is the identity one). Tracked as a follow-up : CLI flag for audience-scope key (e.g. `--audience-key`). See [`docs/reports/privacy-modes.md`](docs/reports/privacy-modes.md) §"Anti-pattern".

## Decoder coverage

| Event proto | Decoder class | Status |
|---|---|---|
| `AiInferenceEvent` | `AiInferencePayloadDecoder` | first-class |
| `HumanOversightEvent` | `HumanOversightEventDecoder` | first-class |
| `BiometricMatchEvent` | `BiometricMatchEventDecoder` | first-class |
| `ModelRegistrationEvent` | `ModelRegistrationEventDecoder` | first-class |
| `OperatorIdentityEvent` (synthetic from `AiSessionStarted.operator`) | `OperatorIdentityExtractor` utility | first-class |
| `InferenceEvent` (slim variant) | `InferenceEventDecoder` | first-class (P3.B distinct from `AiInferenceEvent`) |
| Compound events (OCP1 magic) | `CompoundPayloadDecoder` | depth-1 recursion |
| Everything else (Retention*, DatasetReference, BiasMonitoring, etc.) | `RawPayloadFallbackDecoder` | raw fallback with `decodeQuality` annotation |

## Sample report outputs

Sample outputs are NOT committed to the repo in this ship (the operator's local chain is the only one available ; sample outputs would carry placeholder data of dubious value to a reviewer). The repo's renderer tests (`AiDecisionAuditRenderersTest`, `AiEvidenceCoverageRenderersTest`) exercise each format on synthetic chains and assert byte-reproducibility + section presence.

An operator running `carvetrace coverage-report --carve-data <real-chain> --format pdf` on a real chain gets a representative output ; that's the artifact a customer would review, not a committed test fixture.

## Operator actions (deferred from RICH_REPORTS spec)

These are explicitly out-of-scope for the bundled phases ; operator runs them when conditions warrant :

### 100k-event performance bench
The Phase 6 perf smoke covers 100 events in <5s. The prompt's full target is 100k events in <30s. Run when a real chain at that scale is available :
```bash
# 1. Seed a chain with 100k events (or pick an existing one).
# 2. Time the report generation.
time carvetrace coverage-report \
  --carve-data /var/carve/<producer> \
  --signing-key /etc/carvetrace/op.pem \
  --output /tmp/perf-bench.pdf \
  --sample-size 20 \
  --format pdf
# 3. Expected : <30s wall-clock ; PDF <5MB.
# 4. If exceeded, file an issue with the chain shape (event type distribution,
#    typical payload size) and the measured time.
```

### TSA cadence × 6 scenarios
The prompt's `cadence: daily` / `cadence: hourly` / `cadence: on_report_only` / `re_anchor_triggered` scenarios require a `TsaScheduler` mock + a real anchor store fixture. The `TsaCoverage` compute path is unit-pinned by `RichReportComputerTest` (Phase 3) ; the wire-up is contract-pinned by `TsaCoverageContractTest` (Phase 6.2). Full scenario coverage is operator-run when wiring a real TSA scheduler into a test deployment.

### Sample sharing / demo report set
Once an operator runs `coverage-report` on a real chain, the resulting `.pdf` / `.html` outputs make good sales-collateral / customer-facing demo artefacts. Operator action : sanitize a demo chain, run the 4 privacy modes against it, commit the outputs to a separate `docs/samples/` directory for prospect-facing reference.

## Known limitations (honest)

1. **HTTP `AiEvidenceAuditService` lacks rich layers (TD-010)** — only the CLI `coverage-report` produces rich reports. HTTP-downloaded coverage reports are proto-binary without `operational_summary` / `representative_sample` / `tsa_coverage`. The shared `Article12VerdictComputer` (Phase 5) is the first unification step ; full convergence is a v0.4.1 follow-up.

2. **`--privacy-mode auditor / regulator / public` records the mode but uses `IdentityPseudonymizer`** — the CLI today doesn't accept an audience-scope key. Mode is honestly recorded inside the report ; subject IDs are NOT actually re-pseudonymized. Workaround : invoke the decoder programmatically (SDK API) with `HmacPseudonymizer`. Fix : add `--audience-key` flag, drive `HmacPseudonymizer` selection.

3. **XML renderers ship "simple signed-XML", not XAdES-BES** — the `<attestation-envelope-b64>` block carries the producer-signed proto bytes verbatim ; verifier extracts and validates via the standard path. NO `<ds:Signature>` element, no certificate embedding, no SignedInfo canonicalisation. eIDAS contexts requiring XAdES profile claims need the v0.5 upgrade (needs Apache Santuario or BouncyCastle PKIX dep).

4. **No XML PARSER (deliberate)** — XML is render-only output for eIDAS consumption. The `<attestation-envelope-b64>` block IS the verifiable artefact ; a verifier extracts via XPath/regex and parses the proto directly. The HTML/PDF/Markdown/JSON parsers exist because `carvetrace verify` needs to extract the embedded attestation from those formats ; XML is downstream-only.

5. **UI Phase 7 is preview-only** — the rich-report flag dropdowns render in the `AI Decisions / Coverage report` page ; the "Generate" button still hits the existing HTTP endpoint which produces a proto-binary without rich layers. The page shows a copy-pasteable CLI command for the rich path. Full in-app generation arrives in Prompt 03 (Dashboard) once TD-010 is closed.

6. **`decision-audit-report` is the audit-trail SECTION, NOT full Annex IV** — narrative sections (system description, intended purpose, risk-management methodology) MUST be authored by the operator. A complete Annex IV file embeds the signed audit-trail report as one section. Documented in `docs/reports/decision-audit-report.md` §"Honest scope".

7. **`model_distribution` + `outcome_distribution` are sample-based** — computed from the DECODED REPRESENTATIVE SAMPLE (Phase 3 decode-only-sampled model), not the full chain. Acceptable approximation for operator overview ; an external auditor seeking statistical robustness needs to scope sample-size to chain length. Full-chain distribution accuracy is a v0.5 `--full-decode` flag.

8. **No CLI test for `--format pdf`** — OpenHTMLToPDF + PDFBox add >3s per render which would slow the CLI test suite. PDF byte-reproducibility is covered by `AiDecisionAuditRenderersTest` + `AiEvidenceCoverageRenderersTest` in `carvetrace-verify`. The dispatch path for PDF is the same `switch` branch as html/markdown/json — covered by the parameterized dispatch tests.

9. **Phase 6.2 fixture uses production writer** — refactored from JNI-direct (which would have reintroduced the TD-001 lineage's "fixture reimplemented the format and got out of sync with prod" trap). Tests now go through `RocksDbTsaAnchorStore.open()` from `carvetrace-sdk-spring-boot-starter` ; inheriting the writer/reader format guarantee that `TsaAnchorWriterReaderCrossCompatTest` pins.

## Cross-cutting wins

- **Latent dispatch bug fixed and pinned** : `decision-audit-report --format html|pdf|markdown|json` was broken in production since `986604a` (initial ANNEX_IV ship), survived REBRAND Phase 3 + RICH_REPORTS Phase 3 because the type-rename sed flipped the class literal but not the wrong-signature reflection lookup. Fixed in Phase 4a + pinned by `AiDecisionAuditReportFormatDispatchTest` (parameterized html/markdown/json/xml). The verify-phase mvn gap that let it survive is now closed (durable pre-push = `mvn clean install`, memory rule).

- **`coverage-report` verb semantically correct** : was aliased to `ReportCommand` (reconcile / `CanonicalReport`), now produces the v0.4 `AiEvidenceCoverageReport`. Reconcile moved to `reconcile-report`. Smart-error redirects v0.3 customers using reconcile-specific flags.

- **TsaCoverage truth restored (6.1 + 6.2)** : the section now shows real numbers OR is absent — never "0% coverage" on a chain that has scheduled anchors. Pinned by 4 contract tests in `TsaCoverageContractTest`.

- **Shared `Article12VerdictComputer`** : CLI + HTTP service consume one source of truth for the article-walk attribution rules. Extracted from `AiEvidenceAuditService` in Phase 5 ; first step toward closing TD-010.

## Cumulative TDs added by RICH_REPORTS

- **TD-007** — Java package names retain `article12` / `annex_iv` anchors after v0.4 rebrand (REBRAND fallout)
- **TD-008** — UI Settings → Frameworks section + status-card secondary badges (deferred v0.5)
- **TD-009** — Deprecated alias WARN messages not unit-tested
- **TD-010** — HTTP `AiEvidenceAuditService` lacks rich layers (CLI / HTTP divergence)

## Next entry point

**Prompt 03 (Dashboard)** — full UI integration that closes TD-010 + makes the Phase 7 placeholder a real generate path. See `carvetrace_v04_prompts_v2/03_dashboard/` (when the prompt is written).
