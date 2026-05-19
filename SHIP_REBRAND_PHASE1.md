# SHIP — CARVETRACE.V04.REBRAND Phase 1 (interim)

> Date : 2026-05-19
> Status : **REBRAND_PHASE1_FUNCTIONAL** ✅
> Scope : Proto-level rebrand + verifier schema_version allow-set + actionable
> upgrade-needed message. Phase 1 is the wire-format foundation ; Phase 2
> (Java type renames, CLI verbs, HTTP routes) is gated behind this ship.
>
> **This is the interim Phase 1 ship report.** The full `SHIP_REBRAND.md` lands
> at the end of Phase 9 (per `PROMPT_01_REBRAND.md` §9) once all phases are
> through.

---

## Verdict

**REBRAND_PHASE1_FUNCTIONAL.**

- **Tests** : 593 green (210 in `carvetrace-protocol` + 383 in `carvetrace-verify`).
  17 of those are Phase 1 additions ; the remaining 576 are the v0.3 baseline
  which continues to pass unchanged.
- **Wire-format compatibility proven empirically** : the protobuf3
  unknown-field preservation invariant that lets a v0.3 verifier check a
  v0.4-signed report's signature is now unit-tested with three explicit
  assertions (G2 patch), not just believed.
- **No commits to `master`** : all work on the `v0.4-competitive-closure`
  branch of `carvetrace-protocol` and `carvetrace-verify`.
- **No tag, no Maven deploy** : these wait until the v0.4 bundle is fully
  shipped (Phase 7 of the EXECUTION_PLAN).

---

## Six-gap operator decisions

| # | Gap | Decision | Outcome |
|---|---|---|---|
| **G1** | `Set<String>` per-verifier vs central `Map<String, ReportShape>` | Keep per-verifier `Set` ; central registry is over-engineering until a `ReportRouter` exists (likely v0.5) | ✅ As shipped |
| **G2** | Phase 1.4 test didn't assert unknown-field preservation in field-15-populated case | Patch now — load-bearing forward-compat MUST be unit-tested | ✅ 3 assertions added |
| **G3** | Cryptic `"expected one of [...] got X"` message | New `Reason.SCHEMA_VERSION_NEWER_THAN_VERIFIER` + `carvetrace.<slug>.v<digits>` heuristic. No `KNOWN_FUTURE_VERSIONS` table | ✅ Heuristic + 2 new tests per verifier |
| **G4** | No allow-set test for AnnexIv | Patch now — symmetric coverage | ✅ New `AnnexIvSchemaVersionAllowSetTest` (6 tests) |
| **G5** | Protocol jar +10.19% busts +5% budget | Accept. Budget amended : protocol **+15%**, verify + cli **+5%** kept | ✅ As shipped, budget amended |
| **G6** | `Article12Coverage` sub-message un-deprecated | Keep un-deprecated — `CanonicalReport.article_12_mapping` field 13 still references it ; deprecating would force `@SuppressWarnings` everywhere | ✅ As shipped |

---

## G2 patch — Forward-compat test strengthened

File : `carvetrace-protocol/src/test/.../RebrandWireEquivalenceTest.java::v04_framework_mapping_is_visible_to_v04_parsers_only`

Three new assertions :

```java
// (1) Field 15 lands in unknown_fields when parsed by the legacy message.
assertThat(legacyParsed.getUnknownFields().hasField(15)).isTrue();

// (2) Re-serialising through the legacy parser yields byte-identical bytes.
assertThat(legacyParsed.toByteArray()).isEqualTo(newBytes);

// (3) SHA-256 of the round-tripped bytes equals the v0.4 SHA-256 —
//     load-bearing invariant for v0.3 verifier on v0.4 report.
assertThat(sha256(legacyParsed.toByteArray())).isEqualTo(sha256(newBytes));
```

Why : v0.3 verifier parses v0.4 bytes as legacy message, recomputes canonical_hash by re-serialising for signing, compares against `Attestation.canonical_hash`. If round-trip drops field 15, hashes don't match → signature fails. Proto3 preserves unknown fields by default since 3.5 ; this test pins the guarantee. A future protobuf upgrade that changes the default fails this test immediately.

## G3 patch — Actionable upgrade-needed message

Files :
- `carvetrace-verify/.../article12/Article12CoverageReportVerifier.java`
- `carvetrace-verify/.../annex_iv/AnnexIvSupplementVerifier.java`

```java
private static final Pattern CARVETRACE_SCHEMA_PATTERN =
        Pattern.compile("^carvetrace\\.[a-z0-9-]+\\.v\\d+$");

// In verify(...) :
if (!SCHEMA_VERSIONS.contains(observed)) {
    if (CARVETRACE_SCHEMA_PATTERN.matcher(observed).matches()) {
        return new Result(false, Reason.SCHEMA_VERSION_NEWER_THAN_VERIFIER,
            "This report uses schema_version '" + observed +
            "' which is not recognised by this verifier (supports: " + SCHEMA_VERSIONS +
            "). The string looks like a CarveTrace future-version format ;" +
            " download the latest verifier from Maven Central" +
            " (groupId=ma.aryamind artifactId=carvetrace-verify).");
    }
    return new Result(false, Reason.SCHEMA_VERSION_UNKNOWN,
        "Unknown schema_version '" + observed + "' (expected one of: " +
        SCHEMA_VERSIONS + "). This may indicate a forged or corrupted report.");
}
```

Why no `KNOWN_FUTURE_VERSIONS` table : it would be empty in v0.4 (we don't know v0.5+ strings yet) and would rot as dead code. Regex heuristic does the same job with no maintenance.

## G4 patch — AnnexIv allow-set test

New file : `carvetrace-verify/src/test/.../annex_iv/AnnexIvSchemaVersionAllowSetTest.java`

Six tests symmetric to the Article12 side. See test inventory below.

## Collateral fix

`Article12CoverageRoundtripTest::wrong_schema_version_fails_verify` updated to expect `SCHEMA_VERSION_NEWER_THAN_VERIFIER` for its `"carvetrace.article-12-coverage.v999"` input (matches new heuristic). Intent unchanged ; classification more precise.

---

## Amended budget (per G5)

| Artefact | Original | Amended | Observed |
|---|---|---|---|
| `carvetrace-protocol-*.jar` | +5% | **+15%** | **+10.19%** (1,124,693 → 1,239,334 B) |
| `carvetrace-verify-*.jar` | +5% | **+5% (kept)** | +0.10% (579,863 → 580,430 B) |
| `carvetrace-verify-*-cli.jar` | +5% | **+5% (kept)** | +0.0017% (33,638,459 → 33,639,026 B) |

Rationale : protobuf3 generates ~10-15 kB bytecode per message (Builder + Parser + OrBuilder + nested). 3 new top-level messages + 4 sub-messages in `FrameworkMapping` = ~8 new classes. Useful code, not bloat.

---

## Caveats

### Caveat 1 (G1) — Per-verifier `Set<String>` is intentional

v0.4 uses per-verifier `Set<String>` allow-sets. A central `SchemaVersionRegistry` was considered but deferred ; over-engineering until a multi-shape `ReportRouter` exists. **Recommended trigger for v0.5 refactor** : when a UI / API endpoint accepts a single file upload and must figure out which of (`AiEvidenceCoverageReport`, `AiDecisionAuditReport`, `TamperReport`, `RetentionProof`, `SpotlightProof`, `.ctp`) it is, the dispatch table needs central residence. Likely lands with Phase 5 bundle export work.

### Caveat 2 (G6) — `Article12Coverage` sub-message stays un-deprecated

The proto message `Article12Coverage` (7-status per-article matrix at `carve_report.proto:219`) is NOT marked `option deprecated = true` in v0.4 because :

- It's the type of `CanonicalReport.article_12_mapping` (field 13).
- `CanonicalReport` is out of scope for the rebrand naming map (stays generic).
- Marking it deprecated would force `@SuppressWarnings` on every consumer.
- The two WRAPPER messages (`Article12CoverageReport`, `AnnexIvAuditTrailSupplement`) ARE deprecated — those were the brand surface.

If a future decision moves `CanonicalReport.article_12_mapping` to `FrameworkMapping.Article12Mapping`, the old sub-message becomes deprecatable. Today it stays.

---

## Files changed

### `carvetrace-protocol` (on `v0.4-competitive-closure`)

| File | Status | Lines |
|---|---|---|
| `src/main/proto/carve_report.proto` | M | +128 |
| `src/main/proto/annex_iv_supplement.proto` | M | +89 |
| `src/test/java/.../rebrand/RebrandWireEquivalenceTest.java` | NEW | ~355 |

### `carvetrace-verify` (on `v0.4-competitive-closure`)

| File | Status | Lines |
|---|---|---|
| `src/main/java/.../article12/Article12CoverageReportVerifier.java` | M | +75 / -8 |
| `src/main/java/.../annex_iv/AnnexIvSupplementVerifier.java` | M | +59 / -8 |
| `src/test/java/.../article12/SchemaVersionAllowSetTest.java` | NEW | ~210 |
| `src/test/java/.../annex_iv/AnnexIvSchemaVersionAllowSetTest.java` | NEW | ~186 |
| `src/test/java/.../article12/Article12CoverageRoundtripTest.java` | M | +9 / -2 (G3 reclassification) |

---

## Test inventory (Phase 1)

### `carvetrace-protocol.RebrandWireEquivalenceTest` (5)

| Method | Proves |
|---|---|
| `aiEvidenceCoverageReport_with_no_framework_mapping_is_byte_identical_to_article12CoverageReport` | COVERAGE new↔legacy byte-identity when field 15 unset |
| `article12CoverageReport_bytes_parse_cleanly_as_aiEvidenceCoverageReport` | COVERAGE reverse direction |
| `v04_framework_mapping_is_visible_to_v04_parsers_only` | **G2-strengthened** unknown-field 15 + byte-identical re-serialise + SHA-256 |
| `aiDecisionAuditReport_with_no_framework_mapping_is_byte_identical_to_annexIvSupplement` | AUDIT round-trip |
| `annexIvSupplement_bytes_parse_cleanly_as_aiDecisionAuditReport` | AUDIT reverse |

### `carvetrace-verify.article12.SchemaVersionAllowSetTest` (6)

1. `v03_legacy_schema_version_verifies_under_v04_verifier`
2. `v04_schema_version_verifies_under_v04_verifier`
3. `unknown_schema_version_is_refused` (non-CarveTrace prefix → SCHEMA_VERSION_UNKNOWN)
4. `future_carvetrace_schema_version_returns_newer_than_verifier` (**G3 new**)
5. `non_carvetrace_schema_version_returns_unknown_not_newer` (**G3 new**)
6. `schema_versions_allow_set_carries_exactly_both_strings`

### `carvetrace-verify.annex_iv.AnnexIvSchemaVersionAllowSetTest` (6, G4 new file)

Same six tests mirrored for the AUDIT shape.

---

## Honest gaps NOT fixed in Phase 1 (documented for Phase 2+ awareness)

1. **No `AiEvidenceCoverageBuilder` / `AiDecisionAuditBuilder`** — Phase 2 work. Existing `Article12CoverageBuilder` + `AnnexIvSupplementBuilder` still emit legacy schema_version strings via the deprecated `SCHEMA_VERSION` alias. v0.4 producers don't exist as Java classes yet ; the v0.4 verifier accepting both strings just future-proofs ahead of the builder rename.
2. **No central `SchemaVersionRegistry`** — see Caveat 1.
3. **No real v0.3 fixture loaded from `carvetrace-samples`** — that repo doesn't carry a persisted v0.3 signed report yet. The verify tests construct equivalent reports in-memory. When a real artefact lands, the tests can be extended with `loadFromDisk(...)` ; wire-equivalence test is the load-bearing guarantee regardless.

---

## Operator-gate checks (all green)

| Check | Result |
|---|---|
| `mvn -pl carvetrace-protocol test` | **210/210** (0 failures, 0 skipped) |
| `mvn -pl carvetrace-verify test` | **383/383** (0 failures, 0 skipped) |
| `mvn -pl carvetrace-cli compile` (downstream sanity) | ✅ |
| `mvn -pl carvetrace-sdk-spring-boot-starter compile` | ✅ |
| `carvetrace-verify-python` import | ✅ |
| `carvetrace-verify-wasm` `cargo build --release` | ✅ (10 pre-existing warnings, none from rebrand) |

---

**VERDICT : REBRAND_PHASE1_FUNCTIONAL — wire foundation ready, awaiting Phase 2 (Java rename + CLI verbs + HTTP routes).**
