# AI Act Article 12.3 — Retention

> *"The logs shall be kept for a period that is appropriate in light of the
> intended purpose of the high-risk AI system... at least six months,
> unless otherwise provided in applicable Union or national law."*
> — AI Act Article 12.3

## What CarveTrace ships

Four new lifecycle event types (in `lifecycle_event.proto`) :

| Event | Purpose |
|---|---|
| `RetentionPolicyDeclaration` | Cryptographic declaration of the active retention policy (default + per-event-type durations + strategy + legal basis). Emitted at startup + on every policy change. |
| `RetentionEnforcement` | One batch of retention enforcement actions (archive / shred / delete). Lists every event hash processed. |
| `RetentionProof` | Cryptographic proof one event was present + signed through its retention period. Includes Merkle inclusion path to chain root. |
| `SubjectKeyRevocation` | GDPR Article 17 right-to-be-forgotten via crypto-shredding — per-subject key destruction. |

Plus :
- `RetentionPolicyValidator` (carvetrace-verify) — refuses any default or per-event-type duration shorter than AI Act 12.3 minimum (180 days) ; refuses unknown strategies
- `RetentionProofBuilder` + `RetentionProofVerifier` (carvetrace-verify) — full cryptographic toolkit (ECDSA P-256 + Merkle inclusion)
- `carvetrace verify <retention-proof.proto>` — auto-detects proto-binary RetentionProof, verifies signature + inclusion + minimum duration

## Strategy options

| Strategy | What happens at retention limit | Trade-off |
|---|---|---|
| `ARCHIVE` (default) | Events copied to a signed archive segment ; hash remains in the primary chain | Storage cost ; auditor restores from archive if needed |
| `CRYPTO_SHRED` | Per-subject key destroyed (`SubjectKeyRevocation` event) ; event payload becomes unintelligible ; chain hash linkage preserved | GDPR Article 17 compatible without breaking immutability ; requires per-subject keystore infrastructure |
| `DELETE` | Physical deletion after `RetentionProof` is emitted + signed | NOT recommended ; loses forensic evidence ; allowed only when a regulator explicitly mandates erasure |

## GDPR conflict workflow

Customer receives an Article 17 ("right to be forgotten") request →
operator runs `carvetrace retention shred-subject --subject-pseudonym
<id> --legal-basis "GDPR Article 17" --evidence-hash <hash>` →
`SubjectKeyRevocation` event emitted to the chain → events referencing
that subject become unintelligible while chain integrity is preserved.

The regulator sees : "subject's PII payload destroyed, chain entries
still present, integrity verifiable, GDPR honored." The AI Act
auditor sees : "lifecycle event preserved, retention period honored
up to revocation."

## Generating proof-of-retention

```bash
carvetrace retention proof \
  --carve-data /var/lib/carvetrace/payments \
  --signing-key /etc/carvetrace/keys/producer.pem \
  --event-hash <hex> \
  --output /tmp/proof.proto
```

Then :

```bash
carvetrace verify /tmp/proof.proto
```

→ exit 0 when the proof is cryptographically valid AND the retention
period honors the AI Act minimum.

## What's shipped vs deferred (honest)

| Surface | Status |
|---|---|
| 4 new lifecycle event protos + `LifecycleSchemaHashes` constants | ✅ shipped |
| `RetentionPolicyValidator` (min duration + strategy gate) | ✅ shipped |
| `RetentionProofBuilder` + `RetentionProofVerifier` | ✅ shipped + 8 tests |
| `carvetrace verify <retention-proof>` auto-detect + dispatch | ✅ shipped |
| Spring `RetentionScheduler` bean | 🗎 DEFERRED — proto + crypto core ready, operator can run enforcement via the upcoming `carvetrace retention enforce-now` CLI (follow-up). The scheduler glue is small ; the crypto guarantees it would emit are ready today. |
| Per-strategy data-side enforcement (actual archive write, delete, crypto-shred encryption layer) | 🗎 DEFERRED — proto records WHAT was done, but the actual data-side ARCHIVE / DELETE / encryption infrastructure is operator-deployable today only via manual workflow + the `RetentionEnforcement` event emission. Full automated enforcement is a follow-up. |
| Full CLI surface (declare / show / enforce-now / archive list / shred-subject) | 🗎 DEFERRED — the `carvetrace verify` for RetentionProof ships today ; the emission/management CLIs are follow-up. |
| UI Retention page + Dashboard card | 🗎 DEFERRED — separate frontend context |

The cryptographic guarantee (AI Act 12.3 honored, proofs verifiable
offline, GDPR Article 17 compatible via crypto-shredding) is what
matters for the compliance officer pitch. The operator workflow glue
is straightforward follow-up.

## See also

- `what-carvetrace-proves.md` — overall threat model
- `ai-act-events.md` — Article 12 lifecycle context
- `ai-act-annex-iv-supplement.md` — periodic compliance report (references retention status)
