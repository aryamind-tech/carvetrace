# Privacy modes

The `coverage-report` and `decision-audit-report` CLI commands accept a
`--privacy-mode` flag controlling how aggressively the decoder layer
pseudonymizes identifiers and redacts free-text fields. The selected
mode is recorded INSIDE the signed report (`privacy_mode` proto field)
so the auditor or regulator can see what was decoded vs redacted.

## The 4 modes

| Mode | Audience | Decoder behaviour |
|---|---|---|
| **`internal`** (default) | Customer staff only | All payload fields decoded ; subject pseudonyms pass through unchanged ({@link IdentityPseudonymizer}). The customer's internal lookup table (held customer-side) can map on-chain pseudonyms back to underlying identities if needed. |
| **`auditor`** | External auditor under NDA | All payload fields decoded ; subject pseudonyms RE-pseudonymized with an audience-scoped HMAC key so the auditor cannot cross-link pseudonyms with other reports of the same customer (cross-report unlinkability). Sensitive free-text fields kept verbatim. |
| **`regulator`** | Authority inspection | Same re-pseudonymization as auditor (or a scope-specific one provided by the authority). The authority is expected to have a legal basis for re-identification when needed. |
| **`public`** | Demo / training / external sharing | Subject pseudonyms re-pseudonymized AND free-text fields (rationale, decision detail, reason codes) replaced with a `"[REDACTED: public mode]"` sentinel. Useful for sharing the report shape without exposing business-sensitive content. |

## Default rationale

The default is `internal` (not `auditor`). Operator decision Q2 in
RICH_REPORTS Phase 5 :

> Most reports are generated for self-review first. Operator has to
> explicitly set `--privacy-mode auditor` for sharing reports (they
> know they're sharing). The current `AiEvidenceAuditService` HTTP
> path doesn't take a privacy mode — it just dumps proto. So the
> existing pattern is "internal-ish" by virtue of not having privacy
> mode at all.

`internal` matches expectations when an operator runs a report for
themselves. Sharing modes (`auditor` / `regulator` / `public`) are
explicit opt-in — the operator types `--privacy-mode auditor` when they
know they're sharing.

## `publicInterestSignalsPreserved` (P1.C)

Under `--privacy-mode public`, the decoder layer normally redacts
free-text decision fields. But certain biometric Article 5 signals
MUST remain visible regardless of audience — without them an external
auditor cannot detect prohibited deployments (real-time biometric
identification in publicly accessible spaces, mass surveillance, etc.).

The `PrivacyAnnotation.publicInterestSignalsPreserved` set lists
fields that ARE preserved in `public` mode despite the redaction
posture. Today this covers :

- `BiometricMatchEvent.real_time_in_public` (Article 5 flag)
- `BiometricMatchEvent.modality` (face / fingerprint / iris / voice / gait)
- `BiometricMatchEvent.reference_database_id` (which DB was queried)

Rationale : these are not subject identifiers (no PII leakage), they
are deployment posture flags. Redacting them would let a prohibited
deployment slip past an external auditor reading a public-mode
report.

The `PrivacyAnnotation` lives in each `DecodedDecisionRecord` ; the
renderer surfaces these preserved signals in the rendered output. See
the Phase 1 decoder design for the per-field redaction rules.

## How modes flow through the report

1. CLI accepts `--privacy-mode <mode>`
2. The mode is mapped to `com.carvetrace.sdk.report.decoder.PrivacyMode`
3. Passed to `PayloadDecoderService.decode(event, mode, pseudonymizer)` for each sampled event
4. The decoder applies mode-specific redaction (subject pseudonym rewrite + free-text replacement under `public`)
5. The mode wire string is recorded in `AiEvidenceCoverageReport.privacy_mode` / `AiDecisionAuditReport.privacy_mode`
6. The renderer surfaces the mode in the report header as a coloured badge

## Anti-pattern : decoder runs with wrong pseudonymizer

The decoder receives BOTH the privacy mode AND a `Pseudonymizer`
instance. They MUST be consistent :

- `internal` → `IdentityPseudonymizer` (pass-through, no secret needed)
- `auditor` / `regulator` / `public` → an `HmacPseudonymizer` keyed
  by an audience-scoped secret (customer-controlled, producer-side)

The CLI commands today inject `IdentityPseudonymizer` regardless of the
flag. Mode `internal` works correctly ; modes `auditor` / `regulator`
/ `public` record the mode honestly in the report but do NOT actually
re-pseudonymize subject IDs because the injected pseudonymizer is the
identity one. **Tracked as a follow-up** : CLI flag for audience-scope
key (e.g. `--audience-key /etc/carvetrace/auditor.key`) that drives
`HmacPseudonymizer` selection. Until then, customers needing the
auditor / regulator / public modes invoke the decoder programmatically
(SDK API) where they can inject the right pseudonymizer.
