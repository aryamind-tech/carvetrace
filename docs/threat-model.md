# CarveTrace — Threat Model (v1.0-rc1 draft)

**Status** : operator-curated reference document. Synthesizes the
internal `RECON_TAMPER_PROTECTIONS.md` audit and the v0.2.4-v0.2.9
shipping reports into a customer-facing statement of what CarveTrace
detects, what it does NOT detect, and what operational discipline the
customer takes on alongside the deployment.

**Audience** : prospects in Discovery calls (read §1-3 with them) ;
auditors reviewing a deployment for evidentiary value (read §4-6) ; the
internal sales + support team (read everything).

**Last revision** : 2026-05-16 — post the v0.2.7 anchor-publisher ship.
Re-issue this doc after every shipping in the tamper-protection series.

## 1. The detection guarantee in one sentence

> **CarveTrace gives a customer the ability to detect any
> post-production tampering of recorded events that does not also
> require the simultaneous compromise of an independent
> customer-controlled destination.**

Read carefully : "ability to detect" not "automatic prevention" ; the
detection comes from cryptographic invariants the customer can verify ;
and the "customer-controlled destination" qualifier is the
"two-out-of-two compromise needed" property introduced in v0.2.7.

## 2. What CarveTrace promises (verbatim phrasing)

Use these phrases in prospect conversations. They are deliberately
narrow.

* **"Tampering with a recorded event after the fact is detected within
  one self-verification cycle."** — Default cycle is 10 minutes ; configurable
  via `carvetrace.integrity.check-interval-ms`.
* **"Stripping a co-signer's signature from a multi-party event is
  detected on the same cycle, when your application supplies the
  trusted-key resolver."** — v0.2.6.
* **"Any modification of a database-level outbox row between
  persistence and publication is detected at the next publication
  attempt and is flagged TAMPERED."** — v0.2.8.
* **"For an attacker to erase an audit trail, they would need to
  compromise both your producer process AND your external anchor
  destination (S3 bucket, SIEM, webhook target) simultaneously. The
  cryptographic phrase is 'two-out-of-two compromise needed'."** — v0.2.7.

What you **MUST NOT** promise :

* "CarveTrace prevents tampering." — Wrong. It detects.
* "CarveTrace is immutable." — Wrong. The chain is local mutable
  storage ; the immutability comes from external anchor publishing
  (v0.2.7) + customer-side reconciliation.
* "CarveTrace makes you audit-proof." — Audit-proofing is a process,
  not a product. CarveTrace ships the cryptographic substrate ; the
  customer's compliance team owns the policy.

## 3. Threat model — 10 scenarios

The numbering is stable with the internal recon audit. Each row carries
the version that introduced the listed mitigation.

| # | Scenario | Detection | Introduced |
|---|---|---|---|
| 1 | Edit a single committed event's payload in RocksDB | **DETECTED** by `ChainIntegrityChecker` cascade walk | v0.2.4 |
| 2 | Delete the tail event from the chain | **DETECTED** — next anchor's `parent_hash` no longer matches the wiped event's hash | v0.2.4 |
| 3 | Reorder two committed events | **DETECTED** by parent_hash cascade verification | v0.2.4 |
| 4 | Replay an event (re-emit an old payload with new HLC) | **DETECTED** — dedup index rejects at write time | always |
| 5 | Rewrite the entire chain offline, re-sign with the producer's key | **DETECTED CONDITIONALLY** — comparison between local chain and external anchor archive surfaces the divergence ; requires customer-side reconciliation | v0.2.7 |
| 6 | Bit-flip a committed event without re-running the producer | **DETECTED** on the next self-verify pass that re-reads the affected block | v0.2.4 |
| 7 | Forge a brand-new `.ctp` witness proof without the producer's private key | **DETECTED** by the .ctp signature step in every verifier (Java / Python / WASM) | always |
| 8 | Tamper with a `.tsaa` anchor file on disk | **DETECTED** when `carvetrace.tsa.mode=chain` (no `.tsaa` files written) ; **DETECTED CONDITIONALLY** in file mode (parse-failures counter surfaces in v0.2.9) | v0.2.5 (chain) ; v0.2.9 (surfaced) |
| 9 | Tamper with an outbox row before publication | **DETECTED** — HMAC-SHA256 over the canonical preimage ; transitions to TAMPERED on mismatch | v0.2.8 |
| 10 | Strip a co-signer signature from a multi-party event | **DETECTED** by `MultiPartySignatureVerifier` integration in the live-chain self-verify | v0.2.6 |

Every row in this table corresponds to a Micrometer metric the operator
can alert on. See `docs/integrity-checking.md`, `docs/outbox-integrity-guide.md`,
`docs/tsa-anchoring-guide.md`, and `docs/anchor-publisher-guide.md` for
the metric names and PromQL examples.

## 4. The "two-out-of-two compromise" property (v0.2.7)

Scenario 5 — chain rewrite under a compromised producer key — is the
hardest one. The producer holds the signing key ; an attacker who
controls the producer host can produce a fresh, internally-consistent
chain signed under that same key. The local self-verify pass will
accept the forgery because it IS valid : it carries the right signatures
under the right key.

v0.2.7 closes this scenario at the **threat-model level** by adding an
out-of-band evidentiary surface :

1. The producer's TSA anchor scheduler writes every anchor to the chain
   AND publishes the anchor metadata to one or more customer-controlled
   destinations (S3 bucket, Splunk index, webhook endpoint, local JSONL
   file).
2. An attacker who rewrites the chain offline cannot also retroactively
   delete the anchors already published to the customer's destination
   — unless they also compromise the destination's write surface.
3. Detection of the rewrite happens at customer-side **reconciliation**
   between the producer's local chain and the published anchor archive
   : the offline-rewritten chain has different anchors (different
   `seq`, different `anchored_chain_hash`) from the archive's record.

The detection guarantee is therefore conditional on **the customer
running the reconciliation**. CarveTrace publishes ; CarveTrace does
NOT poll the customer's destination. Reconciliation is operational
discipline, not a runtime feature.

For Discovery calls : describe this as "we ship the cryptographic
substrate ; you choose where to publish and you choose how often to
reconcile". A prospect's compliance team typically already has a
reconciliation cadence for other evidentiary systems ; the answer is
"add CarveTrace to that schedule".

## 5. What CarveTrace does NOT promise

Be explicit. Adversarial Discovery questions deserve adversarial
answers.

### Cryptographic limits

* CarveTrace assumes **SHA-256 is collision-resistant**. If a SHA-256
  collision is discovered, the chain cascade detection breaks. There
  is no algorithm-agility surface in v0.2.x ; a future major version
  would introduce one.
* CarveTrace assumes **ECDSA P-256 signatures are unforgeable** under
  the standard signature-existential-forgery model. Compromise of the
  private key is scenario 5 ; the v0.2.7 publisher is the answer.
* The RFC 3161 TSA assumption : the TSA's signing key is not
  compromised. CarveTrace bundles trust roots for DigiCert, Sectigo,
  GlobalSign by default ; the customer can replace these via the
  `TsaTrustStore` API. If a bundled TSA's root key is compromised, the
  fix is to remove that root from the customer's trust store. There is
  no automatic CRL polling — the operator updates the trust roots out
  of band.

### What CarveTrace requires of the customer

CarveTrace is not a self-contained "drop-in" audit solution. It works
when the customer takes on a specific set of responsibilities :

1. **Private key custody.** The producer's ECDSA P-256 private key is
   the root of trust. CarveTrace supports PKCS#11 HSM custody (v0.1.2)
   ; for production deployments the customer should use an HSM.
   Software-key custody is acceptable for dev / staging.
2. **Outbox HMAC secret custody.** v0.2.8 reads the secret from an env
   var. The customer keeps the secret out of the database, away from
   the application user, and rotates it on a documented cadence (see
   `docs/outbox-integrity-guide.md`).
3. **TSA anchor scheduler health.** v0.2.9 ships the
   `/actuator/health/tsa` indicator ; the customer wires this into their
   own alerting pipeline. A producer running for hours without a TSA
   anchor has a growing audit gap.
4. **External anchor destination operation.** The customer operates the
   destination (S3 bucket policy, syslog server retention, SIEM ingest)
   and verifies they are receiving anchors. CarveTrace publishes ; the
   customer ensures the destination is intact.
5. **Reconciliation cadence.** Periodic comparison between the local
   chain and the external anchor archive. v0.2.7 ships the publication
   side ; the operator-side reconciliation tool is a v0.2.10 follow-up.
   For now : a script that lists anchors in the destination and walks
   the chain via `carvetrace integrity check`.
6. **Spring Boot Actuator wiring.** Many of v0.2.x's signals surface
   through Actuator health indicators or Micrometer metrics. Customers
   running without Actuator lose this observability surface ; the
   underlying detection still works but is silent until the customer
   queries the producer directly.

## 6. Cryptographic substrate at a glance

| Component | Algorithm / Library | Source of trust |
|---|---|---|
| Event hash cascade | SHA-256 | JDK / standard |
| Producer event signature | ECDSA P-256 (SHA256withECDSA) | Producer key custody |
| `.ctp` proof signature | ECDSA P-256 | Producer key custody |
| Multi-party event co-signatures | ECDSA P-256 per signer | Per-signer key custody |
| RFC 3161 timestamp | SHA-256 + TSA's signing certificate | Bundled DigiCert / Sectigo / GlobalSign + customer overrides |
| Outbox row integrity | HMAC-SHA256 | Customer-held env-var secret |
| Webhook publisher signature | HMAC-SHA256 | Customer-held env-var secret per webhook target |
| TSA anchor file (v0.2.3 file-mode) | Filesystem POSIX permissions | Producer host file system |

## 7. Where the evidence ends up

After v0.2.7 the operator running the full stack has evidence in three
distinct surfaces :

1. **The producer's local chain** (RocksDB). Primary truth.
   `ChainIntegrityChecker` self-verifies it on a cadence.
2. **The `.ctp` witness proofs** generated by `CarvePackager` and
   distributed to auditors. Each `.ctp` cryptographically commits to a
   slice of the chain + the producer's overall signature.
3. **The external anchor archive** at customer-controlled destinations
   (S3, Splunk, webhook target, local JSONL). Publishes every in-chain
   TSA anchor's metadata. The reconciliation surface for scenario 5.

A prospect's question "what if you go bankrupt" : the customer holds
all three surfaces. None of them require contacting Aryamind, CarveTrace,
or any third party to verify. The `carvetrace verify` CLI is Apache 2.0
licensed and runnable offline.

## 8. Per-scenario operational response

A condensed runbook for the 10 scenarios when the corresponding
metric / event fires.

| Scenario | Signal | First action |
|---|---|---|
| 1, 2, 3, 6 | `ChainIntegrityDivergenceEvent` Spring event ; `carvetrace_chain_integrity_check_total{outcome="fail"}` Counter | Freeze writes (`carvetrace.integrity.fail-fast-on-divergence=true` does this) ; pull the chain to a forensic copy ; engage incident response. |
| 5 | Customer-side reconciliation finds divergent anchors | Treat as confirmed compromise. Rotate the producer key ; investigate how the attacker got the key ; consider re-issuing every artefact under the new key + a key-compromise lifecycle event. |
| 8 | `carvetrace_tsa_anchor_file_parse_failures_total` > 0 | Inspect the affected file ; if tampering is confirmed, treat as scenario 5 (the .tsaa was the only out-of-band signal). Run `mode: chain` going forward. |
| 9 | `OutboxIntegrityViolationEvent` ; status TAMPERED | Do NOT delete the row ; pull the row, the preceding rows, and the application logs around `createdAt` ; investigate root cause (DB hijack vs application bug vs HMAC secret leak). |
| 10 | `ChainIntegrityDivergenceEvent` carrying `multiPartyFailureReason` | Confirm whether the affected co-signer's key was rotated or revoked legitimately ; if not, treat as compromise of the co-signer key custody. |

For each row the corresponding shipping report carries more detail —
this is the index ; deep-dive is at the per-feature guide level.

## 9. Discovery-call talking points

Pre-screened phrases for Discovery conversations. Each maps to a
prospect concern.

### "How is this different from a signed audit log?"

A signed audit log proves "the holder of this key wrote these bytes".
CarveTrace proves "these bytes were written before this externally-
witnessed time, AND any later modification breaks the cryptographic
chain". The differentiator is **the external time witness (RFC 3161
TSA) plus the publication of those anchors to your infrastructure** —
so even the holder of the signing key cannot retroactively rewrite
history.

### "What if the producer is compromised?"

That's scenario 5. CarveTrace detects this through **reconciliation
between the local chain and the anchors you've already received in
your S3 bucket / Splunk index / file mount**. The cryptographic
phrasing is "two-out-of-two compromise needed" : an attacker would
have to compromise the producer AND your destination simultaneously to
erase the trail.

### "Can you guarantee no data loss?"

No, and we don't. CarveTrace is a detection system, not a prevention
system. Data loss (eg. RocksDB corruption, disk failure) is a
backup-and-restore problem, not an evidence problem. CarveTrace's
guarantee is "if data was once recorded, any subsequent tampering is
detectable". Loss without tampering is a different concern handled by
standard backup discipline.

### "Audit comes in 6 months. Can we use this for the audit?"

The `.ctp` witness proof artefacts CarveTrace exports are self-
contained — they verify offline, with the `carvetrace verify` CLI which
is Apache 2.0 licensed. Your auditor receives the `.ctp`, your public
key, and runs `carvetrace verify <file> --public-key <pem>`. Verifies
in seconds. No CarveTrace cloud call required.

### "What about GDPR / right to be forgotten?"

The chain records event hashes, not payloads-as-content. If a customer
exercises right-to-be-forgotten, you delete the underlying data from
your business systems ; the chain retains the hash + the producer
signature but the cleartext payload is gone. The audit trail proves
"this event existed at this time" without retaining the content. For
payloads that must NEVER touch the chain, use `writeRefEvent` with a
ContentRef to external storage — the chain holds only the reference +
hash.

### "What if Aryamind goes out of business?"

You hold all three evidentiary surfaces (chain, .ctp proofs, external
anchor archive). The verifier is open source. No call-home, no licence
server. Your audit trail's verifiability does not depend on Aryamind
being operational.

## 10. Versioning

This document is re-issued after every shipping in the tamper-
protection series. The shipping reports
(`SHIP_SELFVERIFY_WIRE.md`, `SHIP_MULTIPARTY_VERIFY_WIRE.md`,
`SHIP_OUTBOX_INTEGRITY.md`, `SHIP_TSA_SCHEDULER_HARDEN.md`,
`SHIP_TSA_ANCHOR_IN_CHAIN.md`, `SHIP_ANCHOR_PUBLISHER.md`,
`SHIP_SERIES_DEFERRALS_COMPLETE.md`) are the authoritative per-feature
detail and supersede any older phrasing in earlier copies of this
file.

The current revision reflects the state at the end of the v0.2.7
shipping cut.

---

*This is a draft for operator iteration. The operator's voice and
specific customer-segment phrasing should land in §9 and the framing
sentences of §1-2. The cryptographic substrate (§4, §6, §8) is fixed
by what the shipped code actually does and should not be soft-pedaled
in customer conversations.*
