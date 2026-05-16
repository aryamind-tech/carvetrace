# CarveTrace Technical Specification v3.1 — Evidence Engine for Regulated Event Logging

**Status :** v3.1 cover + delta from v3.0. **Full rewrite of v3.0 body PARTIAL** —
see Status section below for deferral scope.

**Predecessor :** `carvetrace/docs/carvetrace_technical_spec_v3.0.md` (2456 lines).

**Author :** Aryamind SARL.
**Date :** 2026-05-14.
**Pivot rationale :** Carvetrace was framed as a distributed event store. CarveTrace re-frames
the same primitives as a **cryptographic evidence engine** that retrofits onto regulated
customers' existing event-logging stacks — Kafka, JDBC, S3, files — without forcing them
to adopt a new storage platform.

---

## 1. What changed from v3.0

### 1.1 Naming
- **Carvetrace → CarveTrace** in all customer-facing surfaces, brand, repos, package names
- **`.ctp` → `.ctp`** (CarveTrace Package) — backward-compatible read in `carvetrace-verify`
- **`CarvetracePackager` → `CarvePackager`**, **`CarvetraceMigrator` → `CarveMigrator`**,
  **`CarvetraceRetention` → `CarveRetention`**, **`CarvetraceSession` → `CarveSession`**
- **`@CarvetraceProducer` → `@CarveProducer`**, **`@CarvetraceConsumer` → `@CarveConsumer`**,
  **`@CarvetraceOversight` → `@CarveOversight`** (NEW, step 22)
- **Java packages :** `io.carvetrace.*` → `io.carvetrace.*`
- **Maven groupId :** `ma.aryamind.carvetrace` → `ma.aryamind.carvetrace`

### 1.2 Architecture pivot — Three operational modes

CarveTrace v0.1 ships with three explicit operational modes :

1. **Live embedded mode** — application annotates its own producer/consumer methods
   (`@CarveProducer`, `@CarveConsumer`); the SDK signs and chains in-process. Best for
   greenfield apps and apps where the dev team owns the producer code.

2. **Bridge mode** — long-running consumer reads events from an existing (untrusted)
   pipeline (Kafka topic, JDBC CDC stream) and re-publishes them to a chained, signed
   CarveTrace chain. Best for retrofitting evidence-grade logging onto existing systems
   where the producer code cannot be modified.

3. **Batch mode** — one-shot enumeration of legacy data (CSV, JDBC `SELECT`, S3 listing)
   into a `.ctp` archive ready for evidence-grade audit. Best for onboarding historical
   data ahead of switching live traffic to mode 1 or mode 2.

The v3.0 distributed-clustering features (multi-node coordination, etcd, replication SYNC,
mTLS cluster, Phi-accrual, etc.) are **archived** in v3.1 — they remain in `carvetrace-store`
under proprietary license for customers who specifically need them, but are not part of
the CarveTrace product surface.

### 1.3 Adapter modules — 5 separate Maven artefacts (Decision 2)

Each customer pulls only what they need :
- `carvetrace-sdk-adapter-kafka`
- `carvetrace-sdk-adapter-jdbc` (largest new build per recon)
- `carvetrace-sdk-adapter-s3`
- `carvetrace-sdk-adapter-file` (CSV absorbed)
- `carvetrace-sdk-adapter-rocksdb`

All Apache 2.0. Customers integrate via the `EventSource` / `EventSink` SPI in
`carvetrace-sdk-java-core`.

### 1.4 EU AI Act Article 12 / RGPD Article 32 native support

New schemas in `carvetrace-protocol/proto/ai_event.proto` :
- `AiInferenceEvent` (Article 12.2(a)) — model + decision + confidence + HLC
- `HumanOversightEvent` (Article 12.2(d)) — reviewer signature + action + rationale
- `AiSessionEvent` (Article 12.2(a) batch) — session_started + session_ended pair
- `RetentionEvent` (Article 12.3) — policy + archive_proof_hash + applied_hlc

New SDK surfaces :
- `@PII` annotation + `Pseudonymizer` SPI + `HmacPseudonymizer` reference impl
  (RGPD Article 32 + AI Act 12.2(c))
- `CarveSession` API (step 24, runtime deferred to follow-up)
- `CarveRetention` runtime + CLI `carvetrace retention apply` (step 25, runtime deferred)
- `@CarveOversight` annotation (step 22, runtime deferred)

### 1.5 Cross-impl harness invariants

The 28-fixture cross-implementation harness (Java, Python, WASM verifiers all producing
byte-identical preimage and verifying equally) **remains the canonical conformance gate**.
Field-number stability rules from v3.0 §6.4 carry over unchanged. The CarveTrace pivot
does NOT modify any preimage encoding rule, so v3.0 fixtures pass v3.1 verifiers byte-for-byte.

### 1.6 Position 1 `intended_after` policy

`intended_after` cross-producer references are preserved as **best-effort** (v3.0 Position 1).
Distributed coordination paths that gave shared visibility under clustering are archived;
customers in mode 1 / mode 2 / mode 3 receive the same byte-identical chain semantics
but with the operational caveat that cross-producer references on different deployments
require out-of-band hash exchange.

---

## 2. Carry-over chapters from v3.0 (unchanged in v3.1)

The following v3.0 chapters carry into v3.1 **without semantic changes** — the Carvetrace →
CarveTrace renames are mechanical and the underlying spec is identical :

- §3.3 Canonical preimage encoding
- §4 ECDSA P-256 signing
- §5 HLC (Hybrid Logical Clock) semantics
- §6 OWP/CTP file format (the `OWP1` / `CTP1` magic distinguishes versions; readers accept both)
- §7 Schema evolution rules
- §8 Multi-party signing
- §9 Lifecycle events
- §10 RFC 3161 external time anchors

Verifiers MUST accept both `OWP1` and `CTP1` magic bytes ; producers SHOULD emit `CTP1` on
new chains ; existing `OWP1` archives remain readable indefinitely (read-only compatibility).

---

## 3. Status — what's PARTIAL in this v3.1 doc

This is a **v3.1 cover letter + delta** — the full body rewrite of every chapter from
v3.0 (2456 lines) into v3.1 idiom is partial. Specifically :

| Chapter | Status |
|---|---|
| Cover letter + section 1.x changes | COMPLETE (above) |
| Carry-over chapter list (section 2) | COMPLETE |
| §3.3 preimage chapter rewrite (rename only, no semantic change) | DEFERRED |
| §4 signing chapter rewrite | DEFERRED |
| §5 HLC chapter rewrite | DEFERRED |
| §6 file format chapter rewrite (OWP→CTP magic + back-compat) | DEFERRED |
| §7-10 schema/multi-party/lifecycle/anchor chapter rewrite | DEFERRED |
| New chapter 11 — three operational modes | DEFERRED |
| New chapter 12 — adapter SPI + 5 reference adapters | DEFERRED |
| New chapter 13 — Article 12 schemas + `@PII` runtime | DEFERRED |

Reason for deferral : the full body rewrite is ~30-40h of careful spec authoring (each
chapter requires verifier + protocol cross-checks). This cover letter + section 1 delta
is sufficient for v3.1 to be referenced from CarveTrace customer-facing material; the
full body rewrite is a focused follow-up session.

The v3.0 spec at `carvetrace/docs/carvetrace_technical_spec_v3.0.md` remains the authoritative source
for the unchanged chapters. v3.1 readers should treat v3.0 §3-10 as in-force, with the
mechanical Carvetrace → CarveTrace renames applied.
# CarveTrace — Technical Specification

**Document version:** v3.0  
**Date:** 2026-05-11  
**Acronym:** Open Notarization for Distributed Events  
**Status:** Canonical specification for the v0.1.0 launch wave. Supersedes v2.3.
Post-v3.0 architectural additions (design-decision–design-decision, D-CC, D-WASM) are absorbed into this
document in place; the chronological decision history is in Appendix D.  
**License:** CC-BY-4.0 (prose) + Apache 2.0 (code samples)  
**Authoritative URL:** `https://aryamind.ma/carvetrace/spec/v3.0` (post-launch); pre-launch, this
file in the `carvetrace` meta-repo is canonical.

---

## §1 Introduction

### §1.1 What is CarveTrace

CarveTrace is a system for producing, storing, and verifying cryptographically anchored event
histories. Every event is signed by its producer, chained to its predecessor by hash, and
verifiable by any party who holds the producer's public key — without trusting Aryamind,
without trusting the producer's infrastructure, and without running any CarveTrace service
themselves.

The system ships in three deployment tiers: an open-source verifier (Tier 3), a
proof-generation service that augments existing event infrastructure (Tier 1, the
**Witness wedge**), and a verifiable event store for greenfield deployments (Tier 2, the
**Store wedge**). The full per-tier framing is in `STRATEGY_DECISIONS.md` §S13.

### §1.2 CarveTrace acronym: Open Notarization for Distributed Events

CarveTrace is "**O**pen **N**otarization for **D**istributed **E**vents." The product is a
verifiable notary for distributed event histories. The verification path is open
(Apache 2.0, Maven Central, browser-installable) so customers do not need a commercial
relationship with the vendor to confirm proofs. This file uses "CarveTrace" alone after the first
appearance.

### §1.3 Trust model: verify independently, no vendor trust required

The load-bearing commitment behind every license, distribution, and protocol decision in
this document:

> Any party with the producer's public key can confirm that an `.ctp` proof file is authentic
> and untampered, without trusting Aryamind, without trusting the producer's runtime, and
> without running any CarveTrace infrastructure.

This commitment is what makes CarveTrace sellable to customers in regulated industries (financial
services, healthcare, public sector) where the customer's auditor and the customer's
regulator both need to verify proofs themselves. If verification required trusting a
commercial vendor, the trust commitment collapses — the auditor's clean opinion would
implicitly endorse the vendor's claim that its infrastructure is secure, which is the very
thing they are auditing.

To meet this commitment in practice:

- The protocol (`carvetrace-protocol`), the verifier library (`carvetrace-verify`), the WebAssembly
  verifier (`carvetrace-verify-wasm`), and the basic Java SDK that produces signature-compatible
  events (`carvetrace-sdk-java-core` with its `EventSigner` reference primitive) are all licensed
  Apache 2.0 and published to Maven Central / GitHub Releases / a static site.
- Verification is **infrastructure-free**: a `.ctp` file plus the producer's public key plus
  the verifier library is sufficient. There is no required network call, no required
  service, no required vendor relationship.
- The wire formats (preimage encoding §3.3, CTP file format §4) are byte-precisely
  documented in this spec so that an implementer in any language can produce a compliant
  verifier without reading Java source.

### §1.4 Document scope and audience

This document specifies:

- The CarveTrace protocol — event structure, cryptographic chain construction, canonical
  encoding, signature scheme, hybrid logical clock semantics, producer identity, lifecycle
  events.
- The CTP (`.ctp`) proof file format.
- The two payload modes (inline + by-reference).
- The per-module technical contracts: SDK Core, Verify, Witness, Store.
- The public API stability commitments and versioning policy.
- The distribution channels and the explicit non-distribution rules.
- Backward / forward compatibility commitments across spec versions.

This document does NOT cover:

- Marketing copy or sales pitches (see per-module READMEs and `docs/architecture.md`).
- Legal terms and contractual templates (see `docs/STRATEGY_DECISIONS.md` §S15 for intent;
  see the proprietary commercial license template in each commercial repo's `LICENSE` for
  the terms; attorney-reviewed templates land separately).
- Customer onboarding, deployment runbooks, and operations documentation
  (`carvetrace-store/docs/`, `carvetrace-witness/docs/` customer onboarding playbook).
- Internal engineering plans, week-by-week implementation schedules, or audit tracking
  (those live in `docs/audits/`, `docs/SPEC_DECISIONS.md`, and per-prompt outputs).

The audience is technical: developers integrating CarveTrace into their applications, architects
evaluating CarveTrace for adoption, third-party implementers building compatible producers or
verifiers in other languages, and customer security reviewers.

### §1.5 Versioning and stability commitments

This is a **major spec revision** from v2.3 to v3.0. The wire formats and cryptographic
primitives are unchanged — verifiers conformant with v3.0 accept all `.ctp` files produced
by any v2.3 or v2.4 writer (per the spec compatibility commitment, `STRATEGY_DECISIONS.md`
§S18). The bump to v3.0 reflects the breadth of documentation changes (corrected module
taxonomy, locked license model, distribution rules, dual payload mode incorporation,
canonical-encoding clarification), not any behaviour change.

Post-v3.0 architectural additions absorbed into this document — multi-segment Merkle
, aggregation runtime, embedded query index, node-to-node mTLS,
annotation runtime, three-way verifier conformance (D-CC, D-WASM), multi-party
signing, external time anchoring, enumeration-based non-existence proofs
, PKCS#11 hardware-backed signing, evidence summary presentation,
resilience patterns, and `carvetrace-cli` distribution channels — are wire-format
compatible with the v3.0 baseline and are documented inline in §3–§10 as appropriate.
The chronological decision history (with prompt-level evidence pointers) is in
Appendix D and `docs/SPEC_DECISIONS.md`.

Per-module API stability commitments are summarised in §11. The full versioning policy is at
`docs/VERSIONING.md`.

---

## §2 Modular Architecture

### §2.1 Module taxonomy

CarveTrace ships as **thirteen sibling repositories**, organised by technical role:

- **Protocol layer** — `carvetrace-protocol` (cryptographic event format, canonical encoding,
  hybrid logical clock, key fingerprint, schema/tag/lifecycle/compromise event types).
- **Verification layer** — `carvetrace-verify` (Java verifier library + CLI), `carvetrace-verify-wasm`
  (browser-side Rust → WASM verifier), `carvetrace-verify-python` (Python cross-implementation
  test artefact).
- **SDK layer** — `carvetrace-sdk-java-core` (Apache 2.0 core artefact `carvetrace-sdk-java-core` with the
  `EventSigner` reference signing primitive), `carvetrace-sdk-java-pro` (proprietary commercial
  extensions; placeholder at v0.1.0).
- **Generation layer** — `carvetrace-witness` (proof-generation service consuming Kafka and other
  event sources), `carvetrace-store` (greenfield verifiable event store).
- **Operator and integration tooling** — `carvetrace-cli` (operator CLI), `carvetrace-adapters` (Witness
  input adapters; Kafka shipped, others post-MVP).
- **Cross-organisation and execution** — `carvetrace-connect` (cross-org protocol; post-MVP
  placeholder), `carvetrace-contracts` (verifiable execution; post-MVP placeholder).
- **Meta** — `carvetrace` (this repo: docs, ADRs, audits, specifications).

The canonical per-module table — license, distribution channel, MVP status — is in
`STRATEGY_DECISIONS.md` §6. This document does not duplicate that table; the spec describes
**technical contracts**, the strategy doc governs **licensing and distribution**.

### §2.2 License gradient

CarveTrace adopts a **two-layer license gradient** (`STRATEGY_DECISIONS.md` §S5):

- **Open verification layer (Apache 2.0).** Everything required to implement, embed, or
  audit a compatible verifier — including the protocol definition, the verifier libraries,
  the WASM verifier, the cross-impl Python verifier, and the basic Java SDK.
- **Commercial generation layer (proprietary).** The proof-generation service, the
  verifiable event store, the operator CLI, the input adapters, the cross-org protocol, the
  verifiable execution module, and the production-grade SDK extensions.

The two layers communicate through the open protocol and the open `.ctp` file format.
Customers can swap any commercial component for an in-house implementation without breaking
the verification path. This is intentional: open verification removes the lock-in objection
that kills enterprise infrastructure deals.

### §2.3 Module dependency rules (license boundary direction)

The license boundary is **one-way**:

- Apache 2.0 modules MAY depend only on other Apache 2.0 modules.
- Proprietary modules MAY depend on Apache 2.0 modules.
- Apache 2.0 modules MUST NOT depend on proprietary modules.

This rule is verified by audit: as of 2026-05-08, `carvetrace-sdk-java-core` (Apache 2.0) has zero
compile-time dependencies on `io.carvetrace.store.*` or any other proprietary module. The audit
(prompt PO.03 / decision design-decision) is reproducible by `git grep -h "^import io.carvetrace.store" src/`
in the `carvetrace-sdk-java-core` repo, which returns no results.

### §2.4 GroupId convention `ma.aryamind.carvetrace`

Open-layer artefacts publish to Maven Central under the `ma.aryamind.carvetrace` groupId. The
namespace is verified by Sonatype against a DNS TXT record on `aryamind.ma`. Affected
artefacts:

- `ma.aryamind.carvetrace:carvetrace-protocol`
- `ma.aryamind.carvetrace:carvetrace-verify`
- `ma.aryamind.carvetrace:carvetrace-sdk-java-core`

Proprietary modules retain pre-migration `io.carvetrace:*` groupIds for their private-channel
artefacts (`io.carvetrace:store-server`, `io.carvetrace:carvetrace-cli`, `io.carvetrace:carvetrace-sdk-java-pro`,
`io.carvetrace:witness-server`, `io.carvetrace.adapters:adapters-*`). They are NOT published to Maven
Central; the divergence is intentional (`STRATEGY_DECISIONS.md` §S2 + §S10).

---

## §3 CarveTrace Protocol

### §3.1 Event structure

Every CarveTrace event is an instance of the `CarveEvent` record:

| Field                      | Type     | Size       | Purpose                                                     |
|----------------------------|----------|------------|-------------------------------------------------------------|
| `hash`                     | bytes    | 32         | SHA-256 of the canonical preimage (see §3.3). Identity.     |
| `parent_hash`              | bytes    | 32         | `hash` of the predecessor; 32 zero bytes for genesis.       |
| `hlc`                      | int64    | 8          | Hybrid logical clock at write time (§3.5).                  |
| `schema_hash`              | bytes    | 32         | SHA-256 of the canonical proto bytes of the event's schema. |
| `producer_key_fingerprint` | bytes    | 32         | SHA-256 of the producer's DER-encoded public key (§3.6).    |
| `payload`                  | bytes    | variable   | Application bytes (inline) or canonical `ContentRef` (§5).  |
| `producer_signature`       | bytes    | variable   | DER-encoded ECDSA-P256 signature over the preimage (§3.4).  |
| `intended_after`           | bytes[]  | N × 32     | Optional causal references to predecessor event hashes.     |
| `multi_party_mode`         | enum     | 1          | Optional. 0=NONE, 1=REQUIRED_ALL, 2=THRESHOLD. Absent on the wire when NONE — design-decision byte-identity preserved. |
| `additional_signers`       | bytes[]  | N × 32     | Optional. Co-signer fingerprints. Empty when `multi_party_mode = NONE`. |
| `signatures`               | bytes[]  | variable   | Optional. Parallel-indexed signature list for multi-party events. For single-party events this is `[producer_signature]` and the wire format remains the single-signature layout. |
| `threshold_required`       | uint32   | 4          | Optional. Required signature count when `multi_party_mode = THRESHOLD`. |

The `hash` field is derived from the others; storage formats (chain on disk, gRPC wire,
`.ctp` payload) carry it explicitly so verifiers can both check the derivation and use it as
a key.

The four optional multi-party fields (introduced per the design decision — see Appendix D) are absent from the wire
form for single-party events (`multi_party_mode = NONE`) — design-decision byte-identity preserved
end-to-end. See §3.3 for the preimage extension and §3.4 for the per-mode verification
semantics.

### §3.2 Cryptographic chain construction

Each event's `parent_hash` MUST equal the `hash` of the immediately preceding event in the
producer's chain. The first event in a chain is a **genesis event**: its `parent_hash` is 32
zero bytes (the genesis sentinel) and it has no predecessor.

Modifying any field of any event in the chain changes that event's preimage, which changes
its `hash`, which breaks the `parent_hash` link of every subsequent event. This is invariant
**I2 (no chain break after ack)** and **I5 (no undetected tampering)**. The Java
implementation is in `io.carvetrace.protocol.chain.HashComputer` and `io.carvetrace.verify.chain.ChainVerifier`.

A producer's chain is a flat append-only sequence. There is no fork; a producer that issues
a second event with the same `parent_hash` produces a chain inconsistency that any verifier
detects on next traversal. Per-segment Merkle trees (§4) summarise contiguous ranges of the
chain so that producing or verifying a proof over a long chain remains O(log N).

### §3.3 Canonical encoding (normative)

The canonical preimage is the byte sequence that BOTH the SHA-256 hash AND the ECDSA
signature cover. Implementers in any language MUST produce byte-identical preimages from
identical input fields.

#### Algorithm

```
preimage = parent_hash                                  (32 raw bytes)
        ‖ hlc                                           (8 bytes,  big-endian signed int64)
        ‖ schema_hash                                   (32 raw bytes)
        ‖ producer_key_fingerprint                      (32 raw bytes)
        ‖ intended_after_total_bytes                    (4 bytes,  big-endian signed int32, value = N × 32)
        ‖ intended_after[0..N-1]                        (N × 32 raw bytes, concatenated)
        ‖ payload_length                                (4 bytes,  big-endian signed int32)
        ‖ payload                                       (payload_length raw bytes)

event_hash = SHA-256(preimage)
```

The first four fields are fixed-size and concatenate without length prefixes. Only
`intended_after` and `payload` carry length prefixes. The `intended_after_total_bytes` field
is the byte length of the concatenated hashes (i.e., `N × 32`), NOT the count `N`.

#### Field constraints

- `parent_hash`, `schema_hash`, and every entry of `intended_after` are exactly 32 bytes.
- `producer_key_fingerprint` is exactly 32 bytes — the SHA-256 of the producer's
  DER-encoded `SubjectPublicKeyInfo` (per `KeyFingerprint.fingerprint(PublicKey)` in
  `carvetrace-protocol`). It is NOT the raw public key.
- `hlc` is encoded as a Java big-endian signed 64-bit integer
  (`DataOutputStream.writeLong`). Negative values are legal and use two's-complement
  encoding; for example, `−1` encodes as `ff ff ff ff ff ff ff ff`.
- Both length fields use big-endian signed 32-bit integers
  (`DataOutputStream.writeInt`). Implementations MUST reject inputs where
  `len(intended_after) × 32 > Integer.MAX_VALUE` (the Java reference does). In practice
  this never bites; documented for completeness.
- `payload_length` is the byte length of `payload`; for inline events (§5.1), the
  application bytes; for by-reference events (§5.2), the canonical protobuf encoding of
  `ContentRef`.

#### Implementation notes

- **Endianness.** All multi-byte integers are big-endian. Java's `DataOutputStream` writes
  big-endian by default. Python `struct.pack(">q", …)` and `struct.pack(">i", …)` match. Go
  `binary.BigEndian.PutUint64` / `PutUint32` match (with appropriate signed conversion for
  negative HLC values).
- **Signed-vs-unsigned.** The two length fields and HLC use **signed** Java types. In
  practice the lengths are non-negative; the HLC may legitimately be negative. Implementations
  should serialise using big-endian two's-complement to match Java semantics.
- **No padding, no separators, no length-prefix-of-the-whole.** The preimage is exactly the
  concatenation above with no additional bytes.

#### Multi-party preimage extension

For events that opt into multi-party signing (`multi_party_mode != NONE`), the preimage
inserts a multi-party block immediately after `producer_key_fingerprint`:

```
preimage = parent_hash                                  (32 raw bytes)
        ‖ hlc                                           (8 bytes)
        ‖ schema_hash                                   (32 raw bytes)
        ‖ producer_key_fingerprint                      (32 raw bytes — primary signer)
        ‖ multi_party_indicator                         (1 byte: 0x01 = REQUIRED_ALL, 0x02 = THRESHOLD)
        ‖ additional_signers_count                      (4 bytes, big-endian signed int32)
        ‖ additional_signers[0..N-1]                    (N × 32 raw bytes)
        ‖ if 0x02: threshold_required                   (4 bytes, big-endian signed int32)
        ‖ intended_after_total_bytes                    (4 bytes)
        ‖ intended_after[0..N-1]                        (N × 32 raw bytes)
        ‖ payload_length                                (4 bytes)
        ‖ payload                                       (payload_length raw bytes)
```

When `multi_party_mode = NONE` (the default for single-party events) the
multi-party block is **omitted entirely** — not encoded as a single zero byte — and the
preimage is byte-identical to the single-party §3.3 layout above. **design-decision byte-identity
preserved end-to-end:** every existing single-signed event's preimage, hash, and stored
bytes are unchanged when design-decision multi-party is absent.

The full architectural rationale is in `SPEC_DECISIONS.md` design-decision. The Java reference is
`io.carvetrace.protocol.chain.HashComputer.preimageMultiParty`; the Python reference is
`carvetrace_verify.canonical.preimage.preimage_multi_party`. Cross-implementation conformance
vectors (C, D, E) live at `carvetrace-verify-python/tests/fixtures/multi-party-vectors.json`.

#### Non-normative reference (Python)

The following Python function reproduces the algorithm. It is **non-normative**: it exists
to anchor cross-language implementers and runs against the golden vectors below for
conformance testing. The normative source is the algorithm above; in any byte-level
disagreement, the algorithm above wins.

```python
import hashlib, struct

def preimage(parent_hash: bytes, hlc: int, schema_hash: bytes,
             producer_key_fingerprint: bytes, payload: bytes,
             intended_after: list[bytes]) -> bytes:
    out = bytearray()
    out += parent_hash                                    # 32 raw bytes
    out += struct.pack(">q", hlc)                         # 8 bytes big-endian signed long
    out += schema_hash                                    # 32 raw bytes
    out += producer_key_fingerprint                       # 32 raw bytes
    out += struct.pack(">i", len(intended_after) * 32)    # 4 bytes big-endian signed int
    for h in intended_after:
        out += h                                          # 32 raw bytes each
    out += struct.pack(">i", len(payload))                # 4 bytes big-endian signed int
    out += payload
    return bytes(out)

def event_hash(*args) -> bytes:
    return hashlib.sha256(preimage(*args)).digest()
```

#### Golden test vectors

The conformance corpus. Any implementation that produces the listed preimage hex AND the
listed SHA-256 hash for the listed inputs is conformant. Any byte-level divergence is a spec
violation, NOT an implementation bug.

A machine-readable JSON copy of these vectors lives at
`carvetrace-verify-python/tests/fixtures/canonical-vectors.json` and is the input for automated
cross-implementation tests in 09.06.

##### Vector A — genesis parent, no intended_after, inline payload

**Inputs:**

```
parent_hash              = 0000000000000000000000000000000000000000000000000000000000000000
hlc                      = 1234567890123          (signed int64; 0x0000011f71fb04cb)
schema_hash              = 0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20
producer_key_fingerprint = 404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f
intended_after           = []   (count = 0, total_bytes = 0)
payload                  = "hello world" UTF-8 = 68656c6c6f20776f726c64   (11 bytes)
```

**Preimage (123 bytes, hex):**

```
00000000000000000000000000000000
00000000000000000000000000000000
0000011f71fb04cb0102030405060708
090a0b0c0d0e0f101112131415161718
191a1b1c1d1e1f204041424344454647
48494a4b4c4d4e4f5051525354555657
58595a5b5c5d5e5f000000000000000b
68656c6c6f20776f726c64
```

(linebreaks for display only; the byte sequence is contiguous)

**SHA-256(preimage) = event hash:**

```
21d1f9a9158537e13317990f95942f710ee272cd71faf88e0a6d7e08b063b573
```

##### Vector B — non-genesis parent, two intended_after entries, longer payload

**Inputs:**

```
parent_hash              = 0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20
hlc                      = -1                    (signed int64; two's-complement = 0xffffffffffffffff)
schema_hash              = a0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebf
producer_key_fingerprint = c0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedf
intended_after           = [
  e0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff,
  1111111111111111111111111111111111111111111111111111111111111111
]                                                  (count = 2, total_bytes = 64)
payload                  = "The quick brown fox jumps over the lazy dog" UTF-8   (43 bytes)
```

**Preimage (219 bytes, hex):**

```
0102030405060708090a0b0c0d0e0f10
1112131415161718191a1b1c1d1e1f20
ffffffffffffffffa0a1a2a3a4a5a6a7
a8a9aaabacadaeafb0b1b2b3b4b5b6b7
b8b9babbbcbdbebfc0c1c2c3c4c5c6c7
c8c9cacbcccdcecfd0d1d2d3d4d5d6d7
d8d9dadbdcdddedf00000040e0e1e2e3
e4e5e6e7e8e9eaebecedeeeff0f1f2f3
f4f5f6f7f8f9fafbfcfdfeff11111111
11111111111111111111111111111111
1111111111111111111111110000002b
54686520717569636b2062726f776e20
666f78206a756d7073206f7665722074
6865206c617a7920646f67
```

**SHA-256(preimage) = event hash:**

```
b3676a2e9d7eb57c668e646f6ab37f598df74ccac154cf8d8350f8039ce0e97c
```

### §3.4 Signature scheme: ECDSA-P256

Producers sign events using ECDSA over the NIST P-256 curve, with SHA-256 as the digest
function. The Java algorithm name is `SHA256withECDSA` (JCA standard), so the bytes passed
to `Signature.update(...)` are the **preimage** itself, not the post-SHA hash. Result is
DER-encoded.

The signature scope covers exactly the canonical preimage bytes from §3.3. A verifier that
recomputes the preimage from the event fields and verifies the signature against the
producer's public key is sufficient to authenticate every event in a chain.

The reference signer is `io.carvetrace.sdk.EventSigner` in `carvetrace-sdk-java-core` (§6.1). Producers
in any language MUST produce DER-encoded ECDSA-P256 signatures byte-compatible with this
reference; the conformance test is "the Java verifier accepts your signature."

#### Multi-party verification semantics

For events with `multi_party_mode != NONE`, the verifier dispatches per the indicator byte:

- `NONE` (0x00) — validate the single `producer_signature` against `producer_key_fingerprint`
  (the single-party behaviour).
- `REQUIRED_ALL` (0x01) — validate ALL signatures in the `signatures` list. Index 0 against
  `producer_key_fingerprint`, index `i+1` against `additional_signers[i]`. List length MUST
  equal `1 + len(additional_signers)`.
- `THRESHOLD` (0x02) — validate that at least `threshold_required` signatures are present,
  each from a fingerprint in `{producer_key_fingerprint} ∪ additional_signers`, each valid
  against its claimed fingerprint, and each signer appearing at most once in the signatures
  list.

Any signature failure → event invalid. **No partial-validity verdict** — the CTP §7
deterministic PASS/FAIL contract is preserved at the multi-party layer too. The Java
reference verifier is `io.carvetrace.verify.chain.MultiPartySignatureVerifier`. See
`SPEC_DECISIONS.md` design-decision for the full rationale and attribution semantics.

#### Worked round-trip

Given preimage `P` from Vector A above and a freshly-generated ECDSA P-256 keypair `(pub,
priv)`:

1. Producer: `signature = ECDSA-Sign-DER(priv, P)`.
2. Verifier: receives `(P, signature, pub)`. Computes `ECDSA-Verify-DER(pub, P, signature)`.
   Returns `true` if the signature is valid for `P` under `pub`.

The signature is non-deterministic (ECDSA's per-signature `k`); two signs over the same
preimage produce different signature bytes but both verify.

### §3.5 Hybrid Logical Clock semantics

The `hlc` field is a 64-bit signed integer encoding a Hybrid Logical Clock value
(Kulkarni et al., 2014 — physical wall-clock blended with logical counter). Producers MUST
generate HLC values monotonically per-producer: each event's HLC strictly exceeds the
preceding event's HLC on the same chain.

HLCs are NOT authoritative wall-clock time — they encode an upper bound on causal time
that is "close to" wall-clock but does not require global clock synchronisation.
Verifiers MUST NOT use HLC to enforce ordering across producers; cross-producer ordering
is established by `intended_after` references (§3.7) or out-of-band by the customer.

The Java implementation is `io.carvetrace.protocol.time.HybridLogicalClock`. Negative HLC values
are legal but unusual.

### §3.6 Producer identity and key management

A producer is identified by an ECDSA P-256 keypair. The public key is encoded as a Java
DER-encoded `SubjectPublicKeyInfo` (X.509 standard); the **producer key fingerprint** is the
SHA-256 of those DER bytes:

```
producer_key_fingerprint = SHA-256(DER(SubjectPublicKeyInfo(public_key)))
```

The fingerprint is exactly 32 bytes and appears in every event's preimage. It binds events
to the producer's identity without including the full public key in every event (a 65-byte
saving per event for uncompressed P-256 keys).

A verifier that receives an `.ctp` file gets `producer.public_key_pem` in
`CarveTraceWitnessProof.producer` (§4) and recomputes the fingerprint. The fingerprint included in
each event MUST match.

Key rotation is captured as an in-chain lifecycle event (§3.7); the chain itself records the
rotation boundary so historical events remain verifiable with the previous key while new
events use the rotated key.

#### Hardware-backed key custody

The protocol does not constrain WHERE the producer's private key lives — software, TPM, HSM,
cloud KMS — as long as the signing operation produces a valid DER-encoded ECDSA signature
under the matching public key. design-decision adds an OPTIONAL PKCS#11 backing
to the reference signer so deployments with HSM custody requirements (payments, regulatory
archives, multi-party custody) can keep the private scalar inside a tamper-resistant
boundary at all times. The Java reference implementation exposes this via
`io.carvetrace.sdk.pkcs11.Pkcs11EventSigner` (§6.5); cross-implementation verifiers see no
difference because the on-the-wire signature bytes are byte-identical to the software path.

### §3.7 Lifecycle events (schema migrations, key revocation, producer registration)

The protocol defines first-class event types for the producer's operational concerns. Each
type is defined in `carvetrace-protocol` as a proto schema with its own canonical schema_hash:

| Event family | Subject                | Notable types                                                                  |
|--------------|------------------------|--------------------------------------------------------------------------------|
| Schema       | Schema evolution       | `SchemaEventCodec` registers new schema bytes and binds a schema_hash.        |
| Tag          | Named checkpoints      | `TagEventCodec` writes `tag.created` (semantic regulatory checkpoints).        |
| Compromise   | Key compromise         | `KeyCompromiseEventCodec` writes `key.compromised` declarations.                |
| Lifecycle    | Producer state         | Suspend, decommission, key rotation, producer registration / migration. **SegmentRotation** marks each segment seal and is leaf 0 of the new segment (design-decision, Q-LE-3). **ExternalTimeAnchor** records an RFC 3161 trusted-timestamp token committing to a chain head. **AggregationPartial** records each in-flight aggregation-window checkpoint emitted by `AggregationProducerProcessor` (design-decision; production wire-up design-decision/design-decision). |
| Compound     | Atomic multi-output    | `CompoundEventCodec` packs multiple sub-events under one chain-bound preimage. |

The `schema_hash` for each lifecycle event type is computed once at producer startup as
`SHA-256(canonical proto bytes of the message definition)` for that event type — i.e. the
serialized `DescriptorProto` for the message. Implementations register these constants in
`io.carvetrace.protocol.lifecycle.LifecycleSchemaHashes` (Java) or its cross-language equivalents.
The constant for `SegmentRotation` is referenced as `LifecycleSchemaHashes.SEGMENT_ROTATION`.

These types are documented per-package in `carvetrace-protocol`'s Javadoc. The detailed migration
protocol (predecessors, successors, out-of-band transfer) lives in §9.4 because migration is
a Store concern; the protocol-level event types ship in `carvetrace-protocol` and are reusable in
any deployment that needs them.

#### Compound events (T22)

A compound event packs `N` sub-events under a single chain-bound preimage. The compound's
`payload` is the canonical encoding of `CompoundPayload { sub_events[], merkle_root }`.
Consumers that want to reference a single sub-event use a synthesised `SubEventReference`
hash:

```
sub_event_ref = SHA-256(compound_hash || ":" || big-endian uint32(sub_index))
```

This synthesised hash slots into `intended_after` like any other 32-byte hash. The
consumer-side runtime that interprets `SubEventReference` and resolves it back to a sub-event
ships in `carvetrace-sdk-java-pro` (post-MVP placeholder per §13.9); the codec for both directions
ships in `carvetrace-sdk-java-core` and `carvetrace-protocol`.

#### Why the chain hash is the canonical tamper detector for compound events

The compound's `merkle_root` field inside `CompoundPayload` is an OPTIMISATION for consumers
iterating sub-events without re-hashing the whole compound. It is **NOT** the canonical
tamper detector. The canonical tamper detector is the `CarveEvent` chain hash, computed by
the §3.3 algorithm over `(parent_hash, hlc, schema_hash, producer_key_fingerprint, payload,
intended_after)`. Tampering with either the sub-event leaves OR the `merkle_root` field
inside `CompoundPayload` changes the payload bytes, which changes the chain hash, which
breaks every subsequent chain link (Invariant I5). A naïve consumer that validates ONLY the
in-payload `merkle_root` (without recomputing the chain hash via `ChainVerifier`) can miss
a coordinated tampering of leaves + root. **`ChainVerifier` is the source of truth.**

### §3.8 External time anchoring

The protocol supports an OPTIONAL externally-attested time-bound primitive: an
`ExternalTimeAnchor` lifecycle event records an RFC 3161 trusted-timestamp token committing
to a specific chain head. Anchoring is opt-in at the deployment layer (see §8.4 for the
Witness configuration surface, §9.5 for the Store one); chains that don't enable it are
byte-identical to chains without anchoring.

**Event shape.** The `ExternalTimeAnchor` proto carries four fields:

```protobuf
message ExternalTimeAnchor {
  bytes  anchored_chain_hash = 1;  // 32 bytes — SHA-256 chain head at anchor time
  bytes  rfc3161_token       = 2;  // DER-encoded TimeStampToken (RFC 3161 §2.4.2)
  string tsa_identity        = 3;  // human-readable TSA identifier (operator diagnostics)
  int64  anchored_hlc        = 4;  // HLC at anchor time
}
```

The schema_hash is the SHA-256 of the proto's `DescriptorProto` bytes (the same algorithm
used for every other lifecycle type) and is exposed as
`LifecycleSchemaHashes.EXTERNAL_TIME_ANCHOR`. Anchor events are ordinary chain leaves —
hash-chained, signed by the producer (or by Witness for Witness-emitted anchors), and
segment-rotation aware.

**Cadence and emission.** A configured Witness or Store node ticks at the cadence
specified in `time_anchoring.cadence` (default `PT1H`, ISO 8601), sampling the producer's
current chain head, requesting an RFC 3161 token from each of `time_anchoring.redundancy`
TSAs, and appending one anchor event per token to the chain. TSA failures are
logged-and-skipped; chain writes are NEVER blocked on TSA availability.

**Verification.** A verifier MUST, for each anchor event:

1. Validate the RFC 3161 token's signature against a trusted TSA root (design-decision trust model).
2. Compare the token's `messageImprint` digest to `anchored_chain_hash` byte-for-byte.
3. Confirm the token's `genTime` falls within `[hlc(parent), hlc(next)]` interpreted as
   wall-clock (HLC physical part) under a configurable skew window (default ±5 minutes).

A failed anchor produces an event-level FAIL with attribution
`external_time_anchor_invalid` (per the §7.4 verification axis below). Per-event semantics
mirror per-event signature failure: the failing event is invalid; the rest of the
chain is verified independently. One bad anchor never invalidates the chain itself.

**Trust model.** Verifiers consult, in order: bundled well-known TSA roots in
`carvetrace-verify` resources; operator-supplied custom roots loaded via configuration; JVM
system trust store fallback (with a warning on the verification report). CRL/OCSP
revocation checking is deferred to v0.2.0; verifiers MUST validate the cert's
notBefore/notAfter against the token's genTime.

**CLI surface.** The `carvetrace anchor` subcommand exposes operator-facing controls:
`trigger` (on-demand anchor request), `status` (list recent anchors with verification
status), and `verify` (validate anchor payload bytes against the configured trust roots).

---

## §4 CTP File Format

### §4.1 File structure

The CarveTrace Witness Proof file format (`.ctp`) is the wire format for a portable, verifiable
proof of a contiguous range of events. The byte-level layout is:

```
[ "CTP1" magic  (4 bytes ASCII)  ]
[ CBOR header  (variable length) ]
[ Protobuf payload (variable)    ]
```

The CBOR header carries metadata (envelope version, generation timestamp, magic verification)
that is cheap to read without parsing the protobuf body. The protobuf body is an
`CarveTraceWitnessProof` message whose schema is frozen in
`carvetrace-verify/src/main/proto/carvetrace_witness_proof.proto` and authoritatively documented in
`carvetrace-verify/CTP_SPECIFICATION.md` v1.1.1.

The `CarveTraceWitnessProof` envelope (excerpt; full schema in CTP_SPECIFICATION.md):

```proto
message CarveTraceWitnessProof {
  uint32             version           = 1;
  int64              generated_at_hlc  = 2;
  ProofSubject       subject           = 3;
  ChainProof         chain_proof       = 4;
  ProducerIdentity   producer          = 5;
  VerificationResult verification      = 6;
  SchemaRegistry     schemas           = 7;
  ContractProof     contract           = 8;   // optional
  bytes              proof_signature   = 9;   // ECDSA over fields 1-8
}
```

The `proof_signature` (field 9) is computed over the canonical bytes of fields 1-8 and is
verified using the Witness instance's public key. The signature scope is **inside** the
protobuf body, NOT a separate frame after the body — important for cross-language
implementers.

CTP_SPECIFICATION.md is authoritative if the inline excerpts in this spec diverge.
Currently at **v1.1.1** (2026-05-10): v1.0.0 base + v1.0.1 §5.1 prose correction (F-1) +
v1.0.2 §5.2 multi-segment leaf-prefix path encoding + v1.1.0 §3.5 multi-party
event semantics + v1.1.1 §7 anchor verification step. See CTP §Appendix C.

### §4.2 Segment rotation rules

A Witness instance rolls a new `.ctp` file based on configured rotation policy:

- **Time-based** — every N minutes/hours since the last rotation.
- **Size-based** — when the current file exceeds N bytes.
- **Manual** — operator-initiated via CLI (`carvetrace witness --close`).

Each `.ctp` file is **self-contained**: it carries the producer identity, the schema
registry snapshot, the Merkle anchors, and the proof signature for its own range.
Verification of a `.ctp` file does not require any other `.ctp` file or any external
service.

#### Native Mode multi-segment Merkle

CarveTrace Store rotates **producer segments** independently of `.ctp` file rotation. A producer
segment is a 128-MiB-by-default Chronicle Queue file containing a contiguous run of events;
rotation fires on the soft-cap byte threshold or at a configurable UTC hour-of-day. When a
proof's HLC range crosses one or more segment boundaries, the resulting `.ctp` carries
**multi-segment Merkle anchors**:

- `anchors = [genesis, segment_root_0, ..., segment_root_{N-1}]` — one root per segment
  the proof touches.
- `merkle_paths[k]` for `k < N-1` carries a within-segment inclusion proof for the
  **boundary event** of segment `k` (the last leaf of that segment's tree). Encoded per
  design-decision / CTP §5.2 v1.0.2 as `[32-byte leaf hash][33-byte sibling step]*`.
- `merkle_paths[N-1]` is empty — the last segment is full-audit on its slice (root
  computed inline over the proof's leaves in that segment).

Single-segment proofs (range entirely within one segment) keep the legacy encoding:
`anchors = [genesis, segment_root]`, `merkle_paths = [empty]`. **design-decision byte-identity
commitment**: every pre-design-decision fixture continues to verify byte-identical under v1.0.2
verifiers.

#### External Mode is single-segment in v0.1.0

External Mode (`carvetrace-witness` over Kafka / S3 / etc.) produces single-segment `.ctp` files
only. Its anchors are **chain hashes** spanning the proof range, not segment roots.
Multi-segment Merkle is Native Mode only in v0.1.0; bringing it to External Mode requires
per-segment tree maintenance over the streaming event source and is post-MVP, customer-
driven (revisit when a paying Witness customer's sustained event rate produces single-
segment files large enough to be operationally awkward — estimated >500K events per file).

#### Rotation seam atomicity

When a regular event's append triggers segment rotation, the rotation must complete
(lifecycle event emitted, new segment installed, chain head advanced) **before** the
regular event's preimage is computed. This is enforced by a throw-unwind-retry pattern:
the producer's `appendWithLeaf` raises `SegmentRotationOccurredException` after rotation,
which unwinds the writer's outer loop and forces a fresh preimage against the post-rotation
chain head. Without this invariant, the regular event lands with a `parent_hash` that
skips the just-emitted lifecycle event, producing a chain-break on verification.

### §4.3 Verification levels (chain-only vs full content)

A verifier MAY operate at one of three depths:

- **Chain integrity only** — recompute Merkle anchors from the carried paths; confirm the
  chain hashes link correctly. Detects tampering or reordering of recorded events. Does NOT
  confirm producer attribution.
- **Chain + signatures** — additionally verify `producer_signature` on each event (or
  equivalently verify `proof_signature` on the `CarveTraceWitnessProof`). Confirms that the
  producer with the given public key authored each event.
- **Chain + signatures + content** — additionally fetch by-reference content (§5.2) and
  verify `content_hash` matches the resolved bytes. Confirms substituted content has not
  replaced the original.

The verifier's `VerificationResult` proto carries a per-axis verdict (`integrity`,
`ordering`, `authenticity`, `completeness`). The CLI default is "chain + signatures";
`--full` opts into content verification.

### §4.4 Backward compatibility commitments

The CTP file format is frozen at major version 1 in `CTP_SPECIFICATION.md` and committed
. Patch revisions (v1.0.1, v1.0.2) refine prose and document new encoding shapes
without breaking existing wire bytes. Per the spec compatibility commitment
(`STRATEGY_DECISIONS.md` §S18):

- Verifiers conformant with this spec (v3.0) accept all `.ctp` files produced by any
  v2.3, v2.4, or v3.0 writer.
- design-decision byte-identity commitment: pre-design-decision single-segment fixtures (`merkle_paths = [empty]`,
  the canonical CTP §8.1 Vector A encoding) continue to verify byte-identical under v1.0.2
  verifiers. The leaf-prefix encoding is additive — non-empty paths gain new
  semantics, empty paths retain their legacy SKIP behaviour.
- Future minor spec revisions (v3.x.y) may add fields to the `CarveTraceWitnessProof` proto using
  protobuf's compatibility rules; existing verifiers continue to read such files.
- A future major spec revision (v4.0) MAY introduce a backward-incompatible wire format,
  but the strong preference is to keep the wire format backward-compatible across major
  spec revisions to protect long-term verifiability of archived proofs.

---

## §5 Payload Modes

The `payload` field of an `CarveEvent` carries either inline application bytes or a canonical
encoding of a `ContentRef`. Mode is recovered from the event's `schema_hash`: events
declaring the well-known `ContentRefSchema.SCHEMA_HASH` are by-reference, all others are
inline. Because `schema_hash` is in the preimage and the preimage is signed, an attacker
cannot flip an event between modes without invalidating the producer's signature.

Both modes ship in v0.1.0. The dual-mode design was added in spec v2.4 (PM.01, decisions
design-decision–design-decision) and folded into v3.0 as a first-class section. The chain hash binding is identical
to single-mode: the canonical preimage in §3.3 is unchanged. Only the meaning of the payload
bytes differs.

### §5.1 Inline payload (default)

The default mode. The event's `payload` field carries the producer's application bytes
directly. Consumers read the bytes and interpret them per the event's `schema_hash`.

This is the right mode for:

- Small structured events (trade records, claim events, access logs at the metadata level).
- Workloads where the events themselves are the audit trail.
- Systems where CarveTrace Store is the system of record for the event content.

### §5.2 By-reference payload (PM.01, shipped in v0.1.0)

For workloads where the content is large or already lives elsewhere (S3, customer DB,
document store), the producer records an event whose `payload` field carries the canonical
protobuf encoding of `ContentRef`:

```proto
message ContentRef {
  string uri               = 1;   // s3://, https://, file://, etc.
  bytes  content_hash      = 2;   // SHA-256 of the referenced bytes
  uint64 content_size      = 3;   // size in bytes of the referenced object
  string content_type      = 4;   // MIME type (e.g., "application/pdf")
}
```

The chain hash binding is identical to inline events (§3.3). The producer signs the
`CarveEvent` whose `payload` is the canonical `ContentRef` bytes. A verifier that wants to
confirm content (level "Chain + signatures + content" per §4.3) resolves the URI through a
`ContentResolver`, hashes the resolved bytes, and confirms `content_hash` matches.

Resolving the URI is a verifier-side concern, not a witness-side concern — Witness
preserves both modes unchanged. The Java reference resolver scaffolding lives in
`carvetrace-verify`; the `s3://` resolver lives in a separate optional module; HTTPS and
filesystem resolvers ship in the core verifier.

### §5.3 Choosing between modes

| Workload | Recommended mode | Why |
|---|---|---|
| Small structured events | Inline | Simplest; chain bytes ARE the audit trail. |
| Large content events ("a 100MB PDF was filed") | By-reference | Avoids replicating large content into the CarveTrace chain; the chain records the cryptographic claim. |
| Customer-storage-of-record | By-reference | The customer already has S3 / a DB / a document store; events record provenance, content stays put. |
| Privacy sovereignty (GDPR, residency) | By-reference | Customer controls where bytes live; CarveTrace records hash + URI. |

Mixing modes within one chain is permitted: a producer MAY emit some inline events and some
by-reference events on the same chain. Verifiers detect the mode per-event by checking the
event's `schema_hash` against `ContentRefSchema.SCHEMA_HASH`.

---

## §6 CarveTrace SDK Java Core (Apache 2.0)

The Apache 2.0 Java SDK. The minimal public surface a Java application needs to produce or
consume CarveTrace events. Maven Central artefact `ma.aryamind.carvetrace:carvetrace-sdk-java-core`. Repository
`carvetrace-sdk-java-core`.

The `carvetrace-sdk-java-core` artefact exists alongside a proprietary `carvetrace-sdk-java-pro` module
holding production-grade extensions (causal context, reorder buffer, fluent producer
wrapper, aggregation runtime). The split was performed in; the per-symbol
categorisation is at `carvetrace-sdk-java-core/SDK_SPLIT_DECISION.md`. v0.1.0 ships the core artefact
shipped; the pro artefact is a placeholder repository with 27 carry-over tests but no
production-ready extensions yet (post-MVP per §13).

### §6.1 EventSigner — basic ECDSA-P256 signing primitive (open reference)

`io.carvetrace.sdk.EventSigner` is the **reference signing primitive** every alternate-language
producer must produce byte-compatible signatures against. The class lives in Apache 2.0 core
specifically so third-party Python, Go, or Rust producers can build against an open reference
without licensing friction.

The API is intentionally narrow:

```java
public final class EventSigner {
    public EventSigner(PrivateKey signingKey);

    /**
     * Sign the canonical preimage (per §3.3). Returns a DER-encoded ECDSA-P256 signature.
     */
    public byte[] sign(byte[] hashPreimage);
}
```

The signer takes the **preimage bytes**, not a pre-computed hash. The underlying JCA
algorithm is `SHA256withECDSA`, so passing the preimage means the signer does the SHA-256
internally — this is intentional, so a verifier that recomputes the preimage gets exactly
the bytes the signer signed.

Equivalently, you may sign `SHA-256(preimage)` directly using a "prehashed" signature API
(e.g., Python's `cryptography` library `ec.ECDSA(utils.Prehashed(hashes.SHA256()))`,
Go's `ecdsa.SignASN1` after explicit `sha256.Sum256`) — the on-wire DER bytes are
identical. The signer interface choice is a language convention, not a wire-format choice.

Status: shipped in v0.1.0. Originally categorised as proprietary (in `io.carvetrace.store.crypto`)
and moved to Apache 2.0 in.2 (2026-05-08) to remove the licensing friction
that blocked third-party language SDK development.

#### Pkcs11EventSigner

For deployments that need the producer's private key to never leave a tamper-resistant
boundary (HSM, cloud HSM, SoftHSM2 in development), the open SDK ships
`io.carvetrace.sdk.pkcs11.Pkcs11EventSigner` alongside the software signer. See §6.5 for the full
surface; the key invariant: signature bytes are byte-identical to the software path so
verifiers (Java, Python, Rust, WASM) need no design-decision-specific code.

#### MultiPartyEventSigner

For events that need multiple signers (board approvals, dual-control workflows, M-of-N
threshold signing), the open SDK provides `io.carvetrace.sdk.multiparty.MultiPartyEventSigner`
and `io.carvetrace.sdk.multiparty.MultiPartySignedEvent`:

```java
public interface MultiPartyEventSigner {
    // Sign a preimage as one of N signers. The caller coordinates with other signers;
    // this method only produces this signer's signature.
    byte[] signAsSigner(byte[] preimage);

    // The 32-byte SHA-256 fingerprint of this signer's public key.
    byte[] signerFingerprint();
}

public final class MultiPartySignedEvent {
    public enum Mode { REQUIRED_ALL, THRESHOLD }

    // Aggregate signatures from multiple signers into the canonical, parallel-indexed
    // signatures list, validating fingerprints match the declared signer set and
    // signatures are present in the right cardinality.
    public static MultiPartySignedEvent aggregate(
        Mode mode,
        byte[] primaryFingerprint,
        java.util.List<byte[]> additionalSigners,
        int thresholdRequired,                     // 0 for REQUIRED_ALL
        java.util.Map<byte[], byte[]> signatureBySignerFingerprint
    );

    public java.util.List<byte[]> orderedSignatures();
    public byte multiPartyIndicator();
}
```

The single-party `EventSigner` API is unchanged — single-party callers see no API churn.
Multi-party callers explicitly opt in via the new types because they need the aggregation
semantics. Cryptographic verification (does the signature actually decrypt under the
signer's public key?) is the verifier's job — see
`io.carvetrace.verify.chain.MultiPartySignatureVerifier` per §3.4 design-decision.

### §6.2 Event builders and the annotation runtime

The `CarveEvent` record's compact constructor is in `carvetrace-protocol`, but `carvetrace-sdk-java-core`
provides convenience builders that wrap typical producer flows: build a chain head, emit a
schema-evolved event, emit a tag, emit a compound event. These are thin adapters; everything
they do can be reproduced by directly calling `carvetrace-protocol` types.

The annotation surface (`@CarveProducer`, `@CarveConsumer`, `@CarveTraceAggregationProducer`) ships
in `carvetrace-sdk-java-core` (Apache 2.0, `io.carvetrace.sdk.annotations`). The runtime that interprets
the annotations ships in `carvetrace-sdk-java-pro` (design-decision for aggregation; design-decision for the broader
producer + consumer runtime — see Appendix D). The annotations are NOT mere declarative
markers — they drive a real runtime (resolves M1 contradiction in pre-09.11 §6.2 prose).

**`@CarveProducer` (design-decision).** `CarveTraceRuntime.invokeProducer(producerId, shardId,
schemaHash, payload)` is the entry point. The runtime's internal `ProducerInvoker` reads the
current chain head from the configured `ChainHeadStore`, builds the canonical preimage per
§3.3 with the developer's payload, computes the hash, signs with `EventSigner`, atomically
CAS-swaps the head, then hands the encoded event to a pluggable `EventSink` (CarveTrace Store via
gRPC, local Chronicle Queue, or test fixture). `ProducerInvoker` is DISTINCT from
`AggregationProducerProcessor` — single-event-per-call, no joins, no idempotency
token derivation. Concurrent producers race on the head CAS; the invoker retries up to 256
times with `Thread.yield()` between attempts. Phase 8 of 09.11 ships a byte-identity test
that proves the runtime is a thin wrapper over `HashComputer`, never a parallel
implementation.

**Multi-party `@CarveProducer`.** Methods that require multiple signers
declare additional signer aliases via `coSigners` (REQUIRED_ALL) or `thresholdSigners`
+ `thresholdRequired` (THRESHOLD M-of-N):

```java
@CarveProducer(
    log = "approvals",
    coSigners = {"reviewer-key", "supervisor-key"}
)
public CarveEvent approve(...) { ... }

@CarveProducer(
    log = "governance",
    thresholdSigners = {"member-1", "member-2", "member-3", "member-4", "member-5"},
    thresholdRequired = 3
)
public CarveEvent boardDecision(...) { ... }
```

The runtime resolves each alias via a `MultiPartySignerRegistry` (typically wired as a
Spring bean or registered explicitly with `CarveTraceRuntime`) and routes the call through
`io.carvetrace.sdk.pro.multiparty.MultiPartyProducerInvoker` instead of the single-party
`ProducerInvoker`. The aggregator is **synchronous and in-process** for v0.1.0 — every
signature is collected inline before the call returns. Async / distributed signing
workflows are out of scope (deferred). When a declared signer alias is not registered the
runtime throws `MultiPartyTimeoutException` so misconfigurations fail fast at first
invocation rather than silently dropping signatures.

**`@CarveConsumer` (design-decision).** `ConsumerDispatcher` (extended from 09.08)
routes events from the source log to the developer's method according to the declared
`Ordering` mode:

* `Ordering.CHAIN` (default) — direct delivery in arrival order; bypasses the reorder
  buffer.
* `Ordering.CAUSAL` — events with unmet `intended_after` predecessors park in
  `ReorderBuffer`, then release in causal order. Default
  `AnomalyEmittingEvictionPolicy` emits `anomaly.predecessor_missing` on TTL expiry.
* `Ordering.AGGREGATION` — handled by `AggregationProducerProcessor`, not the dispatcher.

The dispatcher additionally wires `ConsumerCheckpointer` — each successful
delivery records a checkpoint so consumer position survives restart — and an error reporter
that emits `consumer.error` lifecycle events when the developer's method throws (Phase 7 of
09.11; payload schema in `carvetrace-protocol`).

**`@CarveTraceAggregationProducer`.** Runtime auto-injects `intended_after` from
the consumed input hashes, derives the deterministic idempotency token via
`IdempotencyTokenDeriver` (design-decision: SHA-256 over lex-sorted concatenation), and writes the
output event through the producer's dedup-aware pathway. `DeduplicationIndex` ships
in two implementations: `StoreBackedDeduplicationIndex` (RocksDB cf_dedup, when connected to
CarveTrace Store) and `EmbeddedDeduplicationIndex` (standalone embedded RocksDB, SDK-only).

**`aggregation.partial` lifecycle emission (design-decision + design-decision + design-decision — F-18 closure).**
`AggregationProducerProcessor` emits one `aggregation.partial` lifecycle event per
checkpoint via the `PartialAggregationEmitter` SPI (default
`DefaultPartialAggregationEmitter` over `CarveTraceRuntime.emitLifecycle(...)`, the same seam
design-decision.1c shipped for the F-16 closure). Two ordering rules are normative:

* **design-decision — checkpoint-then-emit.** The processor calls `emitPartial(state, receivedHash)`
  ONLY AFTER `PartialAggregationStore.put(state)` returns successfully. The checkpoint is
  the authoritative durable state; the lifecycle emission is observation. An emit failure
  MUST NOT abort the aggregation step — `DefaultPartialAggregationEmitter` logs the
  failure at `WARNING` and returns normally so the processor continues accepting inputs.
  This matches the F-17 `external.time-anchor` failure-mode contract and the F-16
  `consumer.error` halt-asymmetry (design-decision.2c).

* **design-decision — restart-replay byte-determinism.** A restart that re-loads the partial from
  RocksDB and re-emits via `AggregationProducerProcessor.recover()` produces a
  byte-identical `AggregationPartial` proto payload to the original emission. The
  determinism is anchored on four fields: `aggregation_id` from
  `PartialState.correlationKey()`; `received_hash` from the just-arrived event's hash on
  the live path or from the lex-sorted last folded input hash
  (`PartialState.foldedInputHashes()`) on the recover path; `waiting_for` derived from the
  declared input order minus already-folded inputs; and `partial_state` from the internal
  `CarveEventCodec`-based on-disk encoding (design-decision — same codec, two transport layers). The
  guarantee is on the proto payload bytes, NOT on the surrounding `CarveEvent` envelope's
  HLC; verifier downstream-duplicate detection compares the payload, not the envelope HLC,
  matching design-decision's recovery-via-replay model.

The `Builder.partialEmitter(...)` method defaults to `PartialAggregationEmitter.noop()` for
backward compat with pre-09.07.1.3 call sites that don't wire a lifecycle chain. Production
deployments pass `DefaultPartialAggregationEmitter(declaredInputs, runtime::emitLifecycle)`.

**Persistence interfaces in `carvetrace-sdk-java-core`.** `ChainHeadStore` and
`ConsumerCheckpointer` interfaces live in core (Apache 2.0) — the cycle-break that mirrors
09.08's `DeduplicationIndex` placement. Two implementations of each ship at v0.1.0:
Store-backed (`carvetrace-store`, adapts the existing `cf_heads` and a new `cf_consumer_state` CF)
and embedded (`carvetrace-sdk-java-pro`, RocksDB `OptimisticTransactionDB` per producer/consumer).
Both `ChainHeadStore` implementations persist the full `ChainHead` triple (hash + producerSeq
+ hlc) so `ProducerInvoker`'s `prev.producerSeq() + 1` advance is monotonic across writes
(design-decision amendment via.1 — see Appendix D — closing the 09.11 deviation 5 best-effort-zero
gap). The `cf_heads` CF carries variable-length values: 32 bytes for entries written via the
legacy `CasStore.compareAndSwap(String, EventHash, EventHash)` path used by the native-server
`ProducerContext`, and 48 bytes for entries written via `CasStore.compareAndSwapTriple` used
by `StoreBackedChainHeadStore`. Readers tolerate both layouts; legacy entries surface
`producerSeq=0`/`hlc=0` to the triple reader.

**Discovery.** `ReflectiveAnnotationScanner` walks classes at runtime via
`java.lang.reflect`. Spring Boot 3.x apps install the
`io.carvetrace:carvetrace-sdk-java-pro-spring-boot-starter` sibling repository (design-decision revised — see
Appendix D); the starter ships an `CarveTraceAutoConfiguration` plus an `CarveTraceBeanPostProcessor`
that auto-discovers every annotated bean and registers it through
`CarveTraceAnnotationRegistrar`. Non-Spring apps wire the registrar directly. GraalVM
native-image applications can pre-generate a manifest at compile time via the optional
annotation processor module.

### §6.3 Canonical serialisation

`io.carvetrace.protocol.codec.CarveEventCodec` (in `carvetrace-protocol`, transitively pulled in by the
SDK core) provides the wire-format serialisation for `CarveEvent`. It is NOT JSON, NOT CBOR
at the event level, NOT generic protobuf — it is a protobuf-encoded `CarveEventProto`
message, designed to round-trip exactly the canonical preimage bytes from §3.3 (so a
serialised event can be parsed and have its preimage recomputed without loss).

By-reference events (§5.2) carry their `ContentRef` as the canonical protobuf encoding of
`ContentRefMessage`; that encoded message is itself the `payload` bytes that go into the
preimage.

### §6.4 Signature verification of own events

The SDK core also ships the verifier-side primitive needed to verify a producer's own
events (test fixtures, self-audit endpoints). `io.carvetrace.verify.crypto.SignatureVerifier`
lives in `carvetrace-verify` (Apache 2.0, transitive dependency); given a public key, a preimage,
and a signature, it returns `true` iff the signature is valid for the preimage under the key.

The same `SignatureVerifier` is used by the standalone `carvetrace-verify` library (§7) and by
CarveTrace Store internally (per the post-design-decision internal/public split).

### §6.5 Hardware-backed signing — Pkcs11EventSigner

For deployments that require the producer's private scalar to never leave a tamper-resistant
boundary, the SDK core ships `io.carvetrace.sdk.pkcs11.Pkcs11EventSigner` alongside the software
`EventSigner`. The public surface is intentionally narrow:

```java
public final class Pkcs11EventSigner {
    public static Pkcs11EventSigner forSlot(
        Path libraryPath, int slotId, char[] pin, String keyAlias);
    public static Pkcs11EventSigner forConfig(Pkcs11Config config, char[] pin);

    public byte[] sign(byte[] hashPreimage);
    public PublicKey publicKey();
    public PrivateKey privateKey();   // SunPKCS11 handle — material stays inside the HSM
    public String keyAlias();
    public static String algorithm(); // == EventSigner.algorithm() == "SHA256withECDSA"
}

public record Pkcs11Config(Path libraryPath, int slotId, String keyAlias, String tokenLabel) {}
```

The factory opens (or reuses, via a process-wide cache) a Java `SunPKCS11` JCA provider
configured for the given `(libraryPath, slotId)` tuple, calls `KeyStore.load(null, pin)` on
a `KeyStore` of type `"PKCS11"`, and resolves the private-key handle via
`KeyStore.getKey(keyAlias, null)`. The PIN `char[]` is wiped after `KeyStore.load` returns;
callers SHOULD also wipe their copy. `sign(byte[])` then routes through
`Signature.getInstance("SHA256withECDSA", provider)` exactly as the software signer does, so
the on-the-wire signature bytes are byte-identical and any verifier that holds the
matching public key — Java, Python, Rust, WASM — verifies the signature with no
design-decision-specific code.

**Wire compatibility (D-CC + design-decision).** This is the load-bearing invariant: the verifier
cannot tell whether a signature was minted by the software or hardware path. The
cross-implementation harness (§7.7) is therefore unchanged for design-decision; conformance proofs
generated by `Pkcs11EventSigner` pass against the Python verifier and the WASM verifier
without modification.

**Key generation.** A companion `Pkcs11KeyGenerator.generate(...)` helper drives the
HSM's on-board ECDSA P-256 key generation via JCA `KeyPairGenerator.getInstance("EC",
provider)` so the private scalar is created inside the token and never crosses the JNI
boundary. The returned JCA `PublicKey` feeds into `KeyFingerprint.fingerprint(...)` exactly
as for software keys.

**Configuration.** Customers integrate hardware-backed signing through configuration,
not through code. The Spring Boot starter, the Witness server, the Store server, and the
operator CLI all accept the same shape:

```yaml
identity:
  signing:
    type: pkcs11        # or "software" (default)
    pkcs11:
      library: /usr/lib/libCryptoki2_64.so
      slot: 0
      pin_env: HSM_PIN  # env var holding the user PIN — never inline in YAML
      key_alias: carvetrace-producer-key
```

The PIN is sourced exclusively from an environment variable named in the YAML so secrets
never live in config files. Operators wire the env var via Kubernetes Secrets, systemd
`EnvironmentFile`, or Docker secrets per their orchestrator.

**Cloud HSM compatibility.** Validated targets at v0.1.0:

- AWS CloudHSM (PKCS#11 library `libCloudHsmPkcs11.so`)
- Google Cloud HSM (PKCS#11 library plugin)
- Azure Dedicated HSM (PKCS#11 via vendor library)
- SoftHSM2 (development / testing)

On-premises HSMs (Thales / Entrust nShield, Utimaco, Yubico HSM, Marvell LiquidSecurity)
work via vendor PKCS#11 libraries. They are architecturally supported but not validated in
v0.1.0 testing.

**API stability.** The public `EventSigner` API (§6.1) is unchanged. Application
code that calls `eventSigner.sign(preimage)` works identically whether the underlying signer
is the software constructor or `Pkcs11EventSigner.forSlot(...)`. The only customer-facing
surface for HSM-backing is YAML configuration and the `carvetrace key gen --pkcs11` /
`carvetrace key info --pkcs11` CLI subcommands.

**Out of scope at v0.1.0 (deferred to v0.2.0):** native macOS/iOS Secure Enclave backing,
TPM 2.0 native backing (non-PKCS#11), YubiKey native (non-PKCS#11), and distributed /
threshold HSM signing. PKCS#11 covers the largest-installed-base path; the deferred backings
add per-platform native code that is out of scope for the launch wave.

Status: shipped under the v0.1 design decision.

---

## §7 CarveTrace Verify

Open-source verification for CarveTrace proofs. Library, CLI, and (post-launch) browser-based
verifier — all Apache 2.0, all infrastructure-free, all the trust anchor for the CarveTrace
ecosystem.

### §7.1 Open-source verification library (Apache 2.0)

Maven Central artefact `ma.aryamind.carvetrace:carvetrace-verify`. Repository `carvetrace-verify`. The library
provides the verification primitives:

- `io.carvetrace.verify.chain.ChainVerifier` — re-derives the canonical preimage from event
  fields and confirms the chain hash links match.
- `io.carvetrace.verify.crypto.SignatureVerifier` — ECDSA-P256 signature verification.
- `io.carvetrace.verify.MerkleTree` — Merkle root reconstruction from sibling paths (Ethereum
  ordering convention; per `CTP_SPECIFICATION.md` §5.2).
- `io.carvetrace.verify.CtpVerifier` — top-level orchestrator that takes a `.ctp` file and a
  trust anchor (the producer's public key) and produces a verdict.

No server dependencies, no infrastructure, no network calls. The library is sized for
embedding in any application — auditors' tools, downstream consumers, regulatory recipients.

### §7.2 CLI tool

The `carvetrace-verify` repo also ships a CLI: a shaded Java jar that reads `.ctp` files from the
command line and prints a verdict. Coordinates: `target/carvetrace-verify-0.1.0-SNAPSHOT-cli.jar`
(local build); `carvetrace-verify-0.1.0-cli.jar` on GitHub Releases post-validation-gate.

```bash
$ java -jar carvetrace-verify-0.1.0-cli.jar --proof your-file.ctp
VERIFIED
  producer_key_fingerprint: a3f9c2d... (matches public key)
  events: 47
  range: 2026-01-15T08:21:33Z ... 2026-01-15T09:14:02Z
  integrity: PASS
  ordering: PASS
  authenticity: PASS
  completeness: PASS
```

The exit code is `0` for VERIFIED, non-zero for any failure. A `--json` flag emits machine-
readable verdict JSON for integration into CI or alerting.

### §7.3 WASM verifier (browser-based)

`carvetrace-verify-wasm` (Apache 2.0, separate repo, Cargo not Maven) is a Rust crate compiled to
WebAssembly via `wasm-pack`. Hosted at `verify.carvetrace.com` (apex `carvetrace.com` registered
2026-05-16 ; `verify.` subdomain CNAME + Cloudflare Pages deploy pending operator configuration).

The WASM verifier is a drag-and-drop static page: drop a `.ctp` file onto the page, see a
PASS/FAIL verdict in your browser. No upload, no server, no analytics, no tracking — verifiable
by inspecting your browser's network devtools while you drop a file (per the design decision anti-pattern
rules).

The Rust crate vendors `proto/carvetrace_witness_proof.proto` (a copy of the Java side); to prevent
drift, the build step regenerates Rust types via `prost-build` on every `cargo build`. A
future CI job will diff the two `.proto` files and fail on mismatch.

The cross-compatibility test (`carvetrace-verify-wasm/tests/cross_compat.rs`) asserts byte-for-byte
identical PASS/FAIL outcomes against three fixtures:

- `vector_a.ctp` — single-leaf full-audit, MUST verify.
- `vector_b_signature_tampered.ctp` — signature byte flipped, MUST fail with attribution
  `CarveTraceWitnessProof.proof_signature`.
- `vector_b_payload_tampered.ctp` — payload byte flipped without re-framing, MUST fail at
  `header.h` per CTP §7 step 5.

**Verifier roles (v0.1.0 onwards).** The three verifier implementations are NOT
interchangeable substitutes — they have distinct, complementary roles:

- **Java verifier (`carvetrace-verify`) — AUTHORITATIVE.** Maven Central artefact + shaded CLI
  jar + GraalVM native-image binary. Full feature surface: every spec section in §4–§9 has a
  Java implementation. Operators verifying production `.ctp` files for legal, audit, or
  forensic purposes use the Java verifier. Full RFC 3161 TimeStampToken cryptographic
  verification (TSA signature + CMS cert chain) is implemented here.
- **Python verifier (`carvetrace-verify-python`) — REFERENCE.** Validation-gate test artefact
  (per §7.6); not a customer-facing product. Hand-rolled CBOR + protobuf decoders force a
  careful reading of the spec; the very fact that two independent implementations agree
  byte-for-byte on the corpus is the core conformance evidence. Full feature surface
  (matches Java).
- **WASM verifier (`carvetrace-verify-wasm`) — DEMO.** Marketing-site drag-and-drop
  demonstration at `verify.carvetrace.com`. Mission: let any prospect or auditor confirm,
  in their browser with no install and no upload, that an `.ctp` is cryptographically
  intact on the documented corpus. Scope is intentionally narrower than Java / Python:
  single-segment + multi-segment Native Mode verification, plus the design-decision multi-party
  canonical preimage (D-WASM-1) and design-decision ExternalTimeAnchor codec layer (D-WASM-2)
  byte-for-byte. **Full RFC 3161 cryptographic verification (TSA signature + CMS cert
  chain) is OUT OF SCOPE for the demo verifier by design** — operators verifying real
  TSA-issued tokens use the Java or Python verifier. The WASM verifier surfaces
  `EXTERNAL_TIME_ANCHOR_INVALID` with a documented reason for real-looking tokens,
  directing the operator to a full verifier.

The cross-impl conformance contract enforces three-way byte-identical PASS/FAIL agreement
on the shared 28-fixture single-segment + multi-segment corpus and on the additional 3
multi-party + 2 anchor cross-impl vectors at
`carvetrace-verify-python/tests/fixtures/multi-party-vectors.json` and `anchor-vectors.json`;
all three implementations agree on the documented `preimage_hex`, `expected_hash`, codec
field values, and placeholder-token `EXTERNAL_TIME_ANCHOR_MALFORMED` verdict (executed on
the WASM side via the Rust integration tests
`carvetrace-verify-wasm/tests/multi_party_vectors.rs` + `anchor_vectors.rs`). Where the WASM
demo's narrower scope produces an `EXTERNAL_TIME_ANCHOR_INVALID` verdict that Java /
Python would resolve to a TSA-signed `VERIFIED`, that divergence is by design and is
documented in the verdict's reason string.

The verifier-roles split, not a deferred-feature debt, governs the WASM demo's narrower
crypto surface. Future customer signal (a prospect demanding full RFC 3161 verification
in-browser without round-tripping to a Java or Python verifier) MAY motivate a v0.1.x
extension that adopts a wasm32-friendly RFC 3161 / CMS Rust crate; absent that signal,
no extension is planned.

### §7.4 Verification result format

The `VerificationResult` proto inside `CarveTraceWitnessProof.verification` carries a per-axis
verdict:

```proto
message VerificationResult {
  VerificationStatus integrity     = 1;
  VerificationStatus ordering      = 2;
  VerificationStatus authenticity  = 3;
  VerificationStatus completeness  = 4;
  string             summary       = 5;
}

enum VerificationStatus { VERIFIED = 0; PARTIAL = 1; FAILED = 2; }
```

`integrity` covers chain-hash and Merkle-root recomputation. `ordering` covers HLC
monotonicity and `intended_after` consistency. `authenticity` covers signature
verification. `completeness` covers content resolution if the verifier was asked to verify
content (§4.3 level 3).

A verifier MAY return `PARTIAL` for axes it could not fully verify (e.g., content
verification when the resolver couldn't reach S3); `FAILED` for any axis it disproved.

**External time-anchor axis.** When the verified chain contains
`ExternalTimeAnchor` lifecycle events, a verifier MUST surface a per-anchor verdict
alongside the chain-level result. The Java reference implementation uses a per-event
attribution string of the form `external_time_anchor_invalid` plus a structured
`AnchorVerificationResult.AttributionCode` (e.g.
`EXTERNAL_TIME_ANCHOR_HASH_MISMATCH`, `EXTERNAL_TIME_ANCHOR_CERT_EXPIRED`,
`EXTERNAL_TIME_ANCHOR_HLC_INCONSISTENT`). A failed anchor invalidates only itself — the
chain-level `integrity` / `authenticity` axes are computed independently and remain `VERIFIED`
for chains whose only failure is a bad anchor. This preserves the CTP §7
deterministic-output guarantee: the binary chain PASS/FAIL is unchanged, and the anchor
result is an additional per-event signal in the same report shape used for per-event
signature verification.

**Evidence-summary output channel.** The structured `VerificationReport`
remains the developer-facing output. the v0.1 design decision adds a parallel
**evidence-summary** projection of the same verification data, intended for non-developer
audiences (forensic accountants, attorneys, auditors, claim investigators). The summary
carries the full design-decision content surface (header with file SHA-256 + verdict, chain of
custody with producer fingerprint + HLC range, per-axis cryptographic checks, event
manifest, trust-model statement, verifier metadata footer) and renders to either HTML
(`io.carvetrace.verify.evidence.EvidenceSummaryRenderer`) or PDF
(`EvidenceSummaryPdfRenderer`, OpenHTMLToPDF backend, pure-Java per the design decision). The
`carvetrace-verify` CLI exposes this via `--summary html|pdf|both`; the `verify.carvetrace.com`
browser verifier renders the same HTML inline post-verification. See §7.9 for
the layered presentation architecture.

### §7.5 Witness Analysis interpretation

Several optional analysis extensions enrich a `.ctp` with derived insights — corroboration
across redundant producers, commitment-timing analysis for contract events, causal-link
assessments. These extensions live INSIDE the signed scope of `CarveTraceWitnessProof` (per the design decision):

- `ChainProof.causal_links` — repeated `CausalLink`, field 5.
- `ChainProof.corroboration` — `CorroborationAnalysis`, field 6 (added per the design decision).
- `ContractProof.commitment_timing_analysis` — `CommitmentTimingAnalysis`, field 8 inside
  `ContractProof`.

All three sit inside `CarveTraceWitnessProof` fields 1–8 and are therefore covered by the §5.3
ECDSA signature scope of CTP_SPECIFICATION.md — they cannot be forged independently.

The Java-side aggregator `io.carvetrace.verify.analysis.AnalysisSummary` (record) projects all
three into a single Java view that the CLI surfaces in `--verbose` text and `--json` output.

The **generation** of these analyses (the actual analysers that produce the protos) lives
in CarveTrace Witness — see §8.1.

### §7.6 Cross-implementation: Python reference verifier

`carvetrace-verify-python` is a **validation-gate test artefact**, NOT a customer-facing product.
It exists to keep the spec implementable: if a Python implementation cannot reproduce the
Java verifier's PASS/FAIL outcomes against the shared corpus, the spec is too ambiguous.

At v0.1.0, the Python verifier ships only the dual-mode primitives (`ContentRef` codec,
well-known schema_hash, magic constants — per the design decision). The full verifier (parsing, chain
verification, signature verification) lands in.

Customer-facing Python and Go SDKs are post-MVP per §13.5.

### §7.7 Cross-implementation conformance (three-way harness)

CarveTrace ships three independent verifier implementations: the Java verifier (§7.1, §7.2),
the Python reference verifier (§7.6), and the Rust→WASM verifier (§7.3). All three MUST
produce **byte-for-byte identical PASS/FAIL outcomes** on identical `.ctp` inputs. This
is the spec's deterministic-output guarantee made executable: divergence between
implementations on any fixture indicates a spec ambiguity that two implementers resolved
differently — treated as a critical bug in this specification or in `CTP_SPECIFICATION.md`,
not as a "fix one verifier" patch.

**Shared fixture corpus.** A single corpus of 28 fixtures (9 valid + 19 tampered) lives
in `carvetrace-verify-python/tests/corpus/{valid,tampered}/` (per D-CC2). Each fixture has a
canonical expected outcome in `corpus/expected.json` keyed by basename, recording the
verdict (`PASS` / `FAIL`), the first-failure step ID (Python-side 16-step granularity,
mapped onto the Java/WASM 6-axis granularity at comparison time per
`tools/run_cross_impl.py`'s `PY_STEP_TO_JAVA_AXIS` table), and the failure attribution
string. The corpus IS the executable form of this spec's verification semantics —
adding a new tampering pattern means adding a fixture, which forces all three verifiers
to handle it identically.

**Three-way agreement (D-CC1).** Three CI jobs assert conformance independently:

1. Java verifier — `carvetrace-verify-python/.github/workflows/cross-impl-harness.yml` runs
   `tools/run_cross_impl.py` (Java CLI vs Python verifier on the same fixtures).
2. Python verifier — same workflow as (1); the harness exercises both sides.
3. WASM verifier — `carvetrace-verify-wasm/.github/workflows/wasm-conformance.yml` runs
   `tests/conformance/conformance.js` (WASM Node.js bundle vs `expected.json` on the
   same fixtures).

If any of the three jobs reds, the corresponding implementation has diverged from the
expected outcome on at least one fixture; the divergence is investigated and resolved
by patching the spec OR the implementation, never by editing `expected.json`.

**Node.js target for WASM (D-CC3).** The WASM verifier runs in CI via `wasm-pack build
--target nodejs`, not a headless browser harness. The compiled `.wasm` artefact is
byte-identical between the `--target web` build deployed to `verify.carvetrace.com` and
the `--target nodejs` build used in CI; only the JavaScript trampolines differ.
Browser-end smoke is a manual release-time check.

**Verifier output shape.** All three implementations emit the same canonical
PASS/FAIL + per-axis-check record (per §7.4). The WASM verifier's `verify_ctp(bytes)`
returns the JS-shaped equivalent of the Java verifier's `VerificationReport`; the
Python verifier's `verify(bytes)` returns a `VerificationTrace` whose `verdict` and
`first_failure` fields project onto the same canonical shape. Attribution strings
are normalised at comparison time (lowercase, common-prefix stripping per
`run_cross_impl.py`) to absorb superficial differences (`alg` vs `header.alg`) while
catching genuine divergence.

**Customer-facing trust framing.** The byte-identical guarantee is restated in
customer-facing language at the top of `carvetrace-verify/README.md` per D-CC4. Independent
verification means independent verifier implementations all provably equivalent — a
stronger trust commitment than "the source is open" alone, because it forecloses the
implementation-correctness escape hatch.

See `SPEC_DECISIONS.md` D-CC1 through D-CC4 for the architectural framing.

### §7.8 Non-existence proofs

A "proof of non-existence" asserts that NO event in a chain range matches a caller-supplied
predicate — the kind of evidence regulated customers need to back claims like "we never
emitted a PII event for this user" or "no contract trigger fired in this audit period." The
v0.1.0 implementation is **enumeration-based**: the verifier walks the events the caller
supplies, filters to the requested HLC range, and confirms none match the predicate.

**Honest framing.** This is NOT a cryptographic non-membership proof. The guarantee is no
stronger than "the chain the verifier consulted is complete over the range" — i.e. the
events the caller supplied to the prover ARE the producer's actual chain. Cryptographic
non-membership (sparse Merkle tree commitments over the event-type namespace, RSA or
bilinear-pairing accumulators with witnesses) is **out of scope for v0.1.0** and deferred to
v0.2.0. The v0.1.0 surface is correct under the standard model that applies to every
other claim in this spec built on `ProofSubject.event_count` (the `.ctp` envelope tells you
how many events fall in the range; the prover trusts that count).

**Predicate language.** Five primitives plus And/Or composition. Each primitive
operates on a single field of the in-memory `CarveEvent` record; no primitive performs
external resolution (no schema-namespace lookup, no payload-codec dispatch, no content
resolver). The Java surface lives in `io.carvetrace.verify.nonexistence.NonExistencePredicate`:

- `SchemaHashMatches(byte[])` — matches when `event.schemaHash` equals the 32-byte target
  byte-for-byte. The CLI accepts both `eventType=<hex>` and `schemaHash=<hex>` as aliases
  (design-decision: at the on-event level the type is a hash, not a string).
- `IntendedAfterContains(byte[])` — matches when any entry in `event.intendedAfter` equals
  the supplied 32-byte event hash (causal-link query).
- `SignedBy(byte[])` — matches when the supplied 32-byte producer fingerprint equals the
  event's primary `producerKeyFingerprint` OR appears in `additionalSigners` (design-decision multi-
  party events).
- `PayloadContainsPattern(byte[])` — matches when `event.payload` contains the supplied
  byte sequence as a contiguous subsequence. No regex, no UTF-8 decoding, no JSON parsing —
  the verifier does not have a payload-codec map. Customers needing pattern matching inside
  structured payloads encode the pattern in the same wire form as the payload (e.g. for
  protobuf payloads, encode the search field with the same tag and pass the bytes).
- `And(List<NonExistencePredicate>)` / `Or(List<NonExistencePredicate>)` — boolean
  composition. No NOT primitive — the proof's PASS/FAIL semantics already encodes negation;
  double negation would be confusing.

**Prover API.** `io.carvetrace.verify.nonexistence.NonExistenceProver.prove(Path ctpFile,
Iterable<CarveEvent> events, long startHlc, long endHlc, NonExistencePredicate predicate)`
returns a `NonExistenceProof` record. The caller supplies the events explicitly because the
`.ctp` envelope itself does not carry per-event payloads (it carries Merkle anchors only,
per §4) — the events live in the producer's own event log or in any source the caller
trusts.

**Verification semantics.** A non-existence proof is VALID iff:

1. The supplied `.ctp` file verifies normally under §7's pipeline (chain integrity,
   signatures, anchor — call `CtpVerifier.verify` separately first).
2. The HLC range `[startHlc, endHlc]` is **fully covered** by the `.ctp`'s subject window
   (`subject.from_hlc <= startHlc` AND `endHlc <= subject.to_hlc`). Out-of-range queries
   throw `IllegalArgumentException` rather than returning a false-positive PASS — this
   prevents the silent-zero-events trap that is the most insidious failure mode of
   enumeration-based non-existence.
3. No event whose HLC falls within `[startHlc, endHlc]` matches the predicate.

PASS / FAIL is inverted from the conventional sense: `nonExistenceHolds() == true` (PASS)
means no matching event was found; `predicateMatched == true` (FAIL) means a matching event
WAS found and `matchingEventHash` carries the offending event's 32-byte hash so the caller
can investigate.

**CLI surface.** `carvetrace non-existence verify` (in the proprietary `carvetrace-cli`):

```bash
carvetrace non-existence verify \
    --proof claim_period.ctp \
    --events events_dir/ \
    --range 100..200 \
    --predicate "schemaHash=abc...123 AND signedBy=def...456"
```

`--events` is a directory of binary `CarveEvent` records (one event per file, decoded by
`CarveEventCodec.decodeAuto`, loaded in filename-sorted order). The predicate DSL is a tiny
`key=<hex>` atoms-joined-by-`AND`/`OR` grammar; AND binds tighter than OR; no parentheses,
no NOT. The full grammar is in the command's `--help` and in `SPEC_DECISIONS.md` design-decision.
Output: `PASS (no matching event in N examined)` or `FAIL matching event 0x<hash>`. Exit
codes 0 / 1 / 2 (input error).

See `SPEC_DECISIONS.md` design-decision through design-decision for the architectural framing and the
explicitly-out-of-scope items (cryptographic non-membership, cross-file enumeration, regex
predicates).

### §7.9 Evidence summary presentation

**Numbering note.** §7.6, §7.7, §7.8 were already taken by Python reference verifier,
cross-implementation conformance harness, and non-existence proofs respectively. The
evidence-summary section is added at §7.9 to avoid renumbering existing cross-references.
A future major-version edit may renumber §7 monotonically.

The verification-result format described in §7.4 (`VerificationReport`) is the canonical
developer-facing output of the verifier. the v0.1 design decision adds a parallel
**evidence-summary** projection for non-developer audiences — forensic accountants,
attorneys, claim investigators, internal-audit teams — for whom raw cryptographic
verdicts and field-attribution strings are insufficient artefacts. This is the layered
presentation architecture introduced in design-decision: the same verification data, two output
shapes; the developer surface stays unchanged.

**Content surface.** Six sections, ordered for a forensic-grade chain-of-custody
narrative:

1. **Header** — file analyzed (filename + SHA-256 of file bytes), generation timestamp
   (ISO-8601 UTC), verifier identity, prominent verdict banner (VERIFIED / FAILED with
   detail line).
2. **Chain of custody** — producer key fingerprint (full hex + 8-char short prefix),
   producer identifier, log identifier, events covered, HLC range with UTC bounds.
3. **Cryptographic verification** — per-axis PASS / FAIL / SKIP table; on FAIL, the
   first-failure attribution surface (check name + attribution unit) is rendered in a
   bordered box.
4. **Event manifest** — one row per anchor: index, anchor SHA-256 (grouped 4-byte
   notation), inclusion-path summary ("genesis anchor" / "full-audit (no inclusion proof
   required)" / "<N>-byte inclusion path").
5. **Verification trust model** — a fixed-text statement explaining that the summary is
   reproducible by anyone with the source `.ctp` file via the open `carvetrace-verify` CLI or
   the browser verifier. Includes both repository and verifier-site URLs.
6. **Verifier metadata footer** — verifier version, cryptographic suite identifier
   (ECDSA-P256-SHA256), `CTP_SPEC` patch version, this technical-spec patch version.

**Visual discipline.** The summary is evidence-grade, not product-UI. Serif body
typography (Georgia / Times New Roman), conservative palette (status-only colour;
verdict banners use only border + text colour, no fill), 4-byte-grouped hex
notation for hashes (`0123abcd 4567ef89 ...`), tabular data in real `<table>` elements,
no decorative gradients / shadows / rounded corners, page-breaks at section boundaries
for predictable PDF pagination. The summary intentionally LOOKS like a forensic document
because that's what it is — buyers will evaluate `.ctp` artefacts based on the
presentation layer's tone.

**Renderers.** `EvidenceSummaryRenderer` produces XHTML with inline CSS — no external
assets, no JavaScript, no internet dependency. `EvidenceSummaryPdfRenderer` feeds
the same XHTML through `com.openhtmltopdf:openhtmltopdf-pdfbox` so the two outputs are
content-identical — one source of truth for both formats.

**Surfaces.**

- **CLI** — `carvetrace-verify --summary html|pdf|both --summary-out <path>` opt-in; default
  behaviour (`--summary=none`) is byte-for-byte unchanged from pre-09.17 callers. The
  summary is emitted alongside, not in place of, the existing text/JSON output.
- **Browser** — `verify.carvetrace.com` renders the same HTML inline post-
  verification, with a "Download PDF" button wired to `window.print()` (the `@media
  print` stylesheet hides the drop-zone and action bar so only the evidence panel
  reaches the PDF). A "Copy Summary URL" button is rendered disabled in v0.1.0 with a
  tooltip explaining the v0.2.0 deferral (server-side permalink store is operational
  scope outside the static-site verifier).
- **Multi-file bundling** — `carvetrace evidence-package` (design-decision, proprietary `carvetrace-cli`)
  produces a flat ZIP archive with `manifest.json`, `chain_of_custody.txt`,
  `evidence_summary.{html,pdf}` (combined across all bundled proofs),
  `verify_instructions.md`, original `proofs/<basename>.ctp` files unchanged, optional
  `public_keys/<fingerprint>.pem` extracted producer keys, and an optional
  `manifest.sig` ECDSA-P256 signature of the manifest (design-decision — software key via
  `--custodian-signing-key`, or hardware key via `--pkcs11-*` wired through design-decision's
  `Pkcs11EventSigner`). The ZIP layout is deliberately not a custom container so any
  operator can extract `proofs/*.ctp` and re-verify with the open verifier.

**License boundary.** The single-file evidence summary (`EvidenceSummary` record
+ HTML/PDF renderers + the `--summary` CLI flag + the browser site upgrade) lives in the
**open** layer (Apache 2.0) because anyone should be able to produce that output from a
`.ctp` file. Multi-file bundling with chain-of-custody metadata, custodian signing, and
HSM-backed signing keys lives in the **proprietary** `carvetrace-cli` because it is operational
work that benefits commercial customers (forensic accounting firms, internal audit teams).

Status: shipped under the v0.1 design decision.

---

## §8 CarveTrace Witness (proprietary, commercial)

### §8.1 Architecture

CarveTrace Witness is a proof-generation service. It reads events from external sources (Kafka
today; CDC, S3 polling, webhooks post-MVP) and produces `.ctp` proof files in customer-
owned storage. Repository `carvetrace-witness`. Coordinates `io.carvetrace:witness-server` (private
channel only — never Maven Central).

The repository is multi-module per the design decision:

- `witness-core` — adapter-agnostic. Defines `EventSource` (input SPI), `ProofWriter`
  (output SPI), `ProofPipeline` that ties them together. Includes `FilesystemProofWriter`
  as the default no-dependencies output.
- `witness-sink-s3` — S3 / S3-compatible output destination. AWS SDK dependency, isolated.
- `witness-server` — deployable service. Wires `EventSource` + `ProofWriter` via the
  configured YAML; uses `ServiceLoader` for runtime SPI discovery.
- `witness-cli` — picocli wrapper for manual invocation.

**Per-adapter Docker images.** Per design-decision + design-decision, CarveTrace Witness ships as `aryamind/carvetrace-witness:
{version}-{adapter-flavor}` images. v0.1.0 ships only the `kafka` flavour. Adapter selection
is build-time; output destination is runtime-selected via the YAML config. **No public
Docker Hub** (`STRATEGY_DECISIONS.md` §S10) — images deliver via private container
registry or signed `docker save` tarballs.

#### Witness Analysis generation

Witness instances generate the analysis extensions described in §7.5. The analyzers live in
`carvetrace-store/internal/witness/analysis` (now under the post-design-decision internal package since the
analyzer is a Witness implementation detail, not a customer API):

- `CausalLinkAssessor` — derives `CausalLink` entries from `intended_after` graphs.
- `CorroborationComputer` — computes `CorroborationAnalysis` field 6 in `ChainProof` for
  redundant-producer setups.
- `CommitmentTimingAnalyzer` — computes `CommitmentTimingAnalysis` for contract events.

Each analyzer's output is folded back into the `CarveTraceWitnessProof` protobuf body BEFORE the
proof signature is computed, so the analyses are inside the signed scope and cannot be
forged independently. The Java-side aggregator `AnalysisSummary` (§7.5) projects the
generated fields into a verifier-side view.

### §8.2 Configuration schema

The complete reference for every field accepted by the Witness server is at
`carvetrace-witness/docs/configuration.md`. The high-level structure:

- **Identity** — node ID, signing key path, key passphrase env var (passphrase-protected
  signing keys are post-MVP per finding PO.01).
- **Input** — adapter-specific config (Kafka bootstrap servers, topic name, consumer group
  id, etc.).
- **Output** — destination type (filesystem | s3 | …) plus type-specific config.
- **Rotation** — time / size / manual rotation policy.

Three reference YAML configs ship in `carvetrace-witness/docs/`:

- `local-dev.yaml` — filesystem output, demo Kafka.
- `production-eu.yaml` — S3 output, production Kafka.
- `sales-demo.yaml` — the 60-second demo configuration.

### §8.3 Use case: existing-Kafka audit trail wedge

Witness is designed for prospects with existing Kafka who need cryptographic verifiability
without replacing event infrastructure. Application code remains unchanged; Witness sits
next to Kafka and reads only.

The pilot motion (`STRATEGY_DECISIONS.md` §S12, the "Witness wedge"): a customer brings one
Kafka topic, Witness produces signed `.ctp` files in the customer's S3 bucket, the customer's
auditor verifies them with the open-source `carvetrace-verify` CLI. Pilot pricing €15-30K for a
1-week, 1-Kafka-topic engagement; conversion €30-100K/year.

### §8.4 Operational guarantees and SLAs

Operational guarantees are documented in customer engagement letters per pilot. The general
posture:

- **Throughput**: bounded by source Kafka throughput; Witness is designed not to be the
  bottleneck for typical Kafka deployments (10K-100K events/sec).
- **Durability**: `.ctp` files are atomically written to the configured output sink (fsync
  before rename). For S3, durability is the underlying S3 bucket's durability.
- **Latency**: per-event signing latency is negligible (~1ms ECDSA); rotation latency
  bounds the freshness of newly-produced `.ctp` files (typical: minutes).
- **Availability**: per-instance availability commitments are pilot-specific; the recommended
  topology is one Witness instance per Kafka topic with a hot standby.

---

## §9 CarveTrace Store (proprietary, commercial)

### §9.1 Architecture

CarveTrace Store is the Native Mode deployment: applications integrate via the CarveTrace SDK and write
events directly to Store. Events are chain-hashed, signed, replicated, and queryable.
Repository `carvetrace-store`; coordinates `io.carvetrace:store-server` (private channel only).

#### Two-plane architecture

Store has two distinct planes with different authorities and failure consequences (per the
v2.3 §T2 framing, retained):

- **Data plane** — Chronicle Queue, CAS, hash chain, SYNC replication, fsync, DEGRADED
  tracking, read cache. Authority: the producer. Writes go to local disk; no external
  authority on the write path.
- **Control plane** — etcd (producer registration, placement, lease), Phi Accrual (failure
  detection), Fenced Handover Protocol (migration), Primary self-check (fencing). Authority:
  etcd. It coordinates infrastructure state — never data.

The fundamental rule: **the data plane never waits for the control plane on the write path**.
If etcd is down, existing producers write and replicate normally; only new joins and ring
changes are affected.

#### State machines

Each producer has an independent state machine: ACTIVE / DEGRADED / WRITE_BLOCKED /
MIGRATING / SUSPENDED / DECOMMISSIONED. Each node has its own state machine: PRIMARY /
BACKUP / MIGRATING_SOURCE / MIGRATING_TARGET / READ_ONLY_TTL. Producer state machines and
node state machines are independent — a node in MIGRATING_SOURCE can simultaneously host
producers in ACTIVE, DEGRADED, and SUSPENDED states.

#### Write path

The producer-owned write path: Chronicle Queue (memory-mapped, lock-free, sub-microsecond)
for the append-only segment store; local CAS (RocksDB-backed) for index state. The active
segment is mmap-backed; closed segments are sealed and indexed by their final hash.

`@CarveProducer` SDK contract (annotation in `carvetrace-sdk-java-core`; runtime in
`carvetrace-sdk-java-pro` — post-MVP placeholder) writes through the producer's local segment
manager and the CAS for the chain head. Every write triggers SYNC replication to the active
backup set per §T6.X (active-set composition).

DEGRADED tracking is explicit: when a backup is unreachable but within grace period (default
10s), writes continue but are flagged DEGRADED. After grace expires, writes block with
`WriteUnavailableException` until the backup reconnects or the operator promotes a
replacement. There is **no silent data loss** — every event's durability state is observable.

#### Replication: SYNC intra-region with active set

Multi-backup active replication (T6.X): the primary's "active set" is the set of backups
currently included in the durability commitment. Adding or removing a backup is a CAS
operation in etcd, gated by the predecessor pin (`BackupPromoter.expectedPredecessor`). All
backups in the active set MUST acknowledge a write before the primary returns ack.

Operational guards (T6.Y, all PUBLIC API per the post-design-decision classification):
`DiskSpaceGuard` (writes blocked at 99% disk), `NodeHealthState` (per-node FAIL/OK),
`PrimarySelfCheck` (writes refused if not the etcd-recognised primary). These are explicit
public types so customers can wire dashboards and alerts to them.

#### Public API surface

Per design-decision / design-decision (PO.03), the public API is `io.carvetrace.store.*` excluding `io.carvetrace.store.internal.*`.
42 PUBLIC API types; 52 INTERNAL implementation types. The full classification is in
`carvetrace-store/docs/api-classification-FINAL.md`.

Three narrow interfaces keep public method signatures clean of internal types:

- `io.carvetrace.store.segment.SegmentDirectory` — read-only view returned from
  `ProducerContext.segments()`.
- `io.carvetrace.store.replication.MultiBackupStatus` — read-only view returned from
  `CarveTraceNodeServer.multiBackup()`.
- `io.carvetrace.store.codec.CarveEventProtoCodec` — wire-encoding utility for `CarveEvent`,
  callable from public types without crossing into internal packages.

#### Embedded query API (design-decision / 09.09)

Native Mode ships an embedded query index at v0.1.0: `io.carvetrace.store.query.QueryBuilder`
(fluent filter builder) returns `io.carvetrace.store.query.QueryResult` (immutable list of
primary-event hashes plus a `QueryFilter` discriminator). Three filter primitives ship at
v0.1.0, each backed by a RocksDB column family:

- `eventType(String)` + `fromHlc/toHlc(long)` — backed by `cf_type_time`.
- `schemaHash(byte[32])` + `fromHlc/toHlc(long)` — backed by `cf_schema`.
- `fromSeq/toSeq(long)` — backed by `cf_seq`.

The index is a per-producer RocksDB sidecar in `<data-dir>/<producer>/index/`. Index
entries are themselves CarveTrace events on a reserved `index/{producer_id}` chain, so
the index is reproducible from chain replay when RocksDB state is missing or
corrupted. Index writes are synchronous with primary chain appends (design-decision LOCKED).
Implementation under `io.carvetrace.store.internal.index.*` (`IndexManager`, `RocksDbIndex`)
per the design decision.

The builder API is **additive-extensible**: future v0.2.0+ filter methods (e.g.
`producerKeyFingerprint`, `correlationId`, `payloadHash`) will land as new builder methods
+ new column families, never as breaking changes to existing callers. v0.1.0 enforces
mutually-exclusive filter primitives — a single `QueryBuilder` execute combines exactly
one of `{eventType+time, schemaHash+time, seq range}`. `carvetrace query` CLI exposes the same
filters offline against a producer's RocksDB index (single-process invariant; producer
must be offline).

#### Node-to-node mTLS (design-decision / 09.10)

Cluster gRPC traffic is mutually authenticated via self-signed ECDSA P-256 X.509 certs
. Each node persists its cert + private key under `{dataDir}/keys/` and a chain-
backed node-trust log under `{dataDir}/node-trust/log.dat`. The trust log is an
CarveTrace chain — every event (`NodeTrustEstablished`, `NodeCertRotated`, `NodeTrustRevoked`)
is hash-linked and signed, so tampering with any entry breaks the chain.

`TrustEstablishmentPolicy` is a **PUBLIC strategy interface**. v0.1.0 ships one
default implementation, `TrustOnFirstConnectPolicy` (TOFC, internal), gated by the
operator-controlled `clusterJoinAllowed` flag on `TlsConfig`. Customers with internal
PKI plug in their own implementations (e.g. `InternalCAPolicy`,
`PreSharedFingerprintsPolicy`) via `TlsConfig.Builder.trustPolicy(...)` without
re-architecting the trust-store substrate. The framework owns the chain-write side-effect
when a policy returns `TRUST_AND_RECORD`; implementations only decide.

Cert expiry is auto-revoke per the design decision: peer certs presented past `notAfter` are refused at
the handshake AND emit `node.trust-revoked(reason="expired")` for previously-trusted certs
so customers running clusters past 1-year cert validity don't get unexplained connection
failures. Explicit revocation (`carvetrace trust revoke-node ... --confirm`) writes
`reason="compromise"`. Cert rotation (`carvetrace rotate-node-key`) writes `node.cert-rotated`
with operator-controlled retire TTL (default 7 days). The chain IS the revocation list —
no CRL, no OCSP.

`CarveTraceNodeServer.start()` no longer throws on `tlsEnabled=true`. When enabled, it
loads or generates the cert, opens the trust log, builds Netty `SslContext` via
`MtlsHandshake`, and configures the gRPC server with mTLS + ALPN/HTTP2. When disabled,
plaintext gRPC is used with a stderr warning. CLI commands `carvetrace rotate-node-key`,
`carvetrace trust list-nodes`, `carvetrace trust revoke-node`, `carvetrace cluster join` operate offline
against a node's data directory.

Customer code MUST NOT import from `io.carvetrace.store.internal.*`. The internal classes are
public Java types (the `internal` is a *naming convention*, not a Java-language restriction)
but the spec forbids importing them; they may change in any release without notice. A future
prompt may wire `ArchUnit` / `jdeps` enforcement to fail builds on such imports.

### §9.2 Causal ordering enforcement

`intended_after` is the protocol-level primitive for causal ordering: an event's
`intended_after` field lists the predecessor event hashes the consumer must process before
this event. The Java reorder buffer (`io.carvetrace.sdk.pro.consumer.ReorderBuffer` interface +
`CaffeineReorderBuffer` default impl per the design decision) holds events until their `intended_after`
predecessors arrive, releases them in causal order, and routes TTL-expired events through
the configured `BufferEvictionPolicy` — default `AnomalyEmittingEvictionPolicy` emits an
`anomaly.predecessor_missing` event AND delivers the original event (design-decision anti-pattern:
silent drop on TTL is data loss). 30-second TTL default per §9.6.

The reorder buffer ships in `carvetrace-sdk-java-pro` (design-decision — see Appendix D). All three ordering modes
ship at v0.1.0 per v2.3 §T10:

1. **Chain order** (`Ordering.CHAIN`, default) — events delivered in the producer's chain
   order. The framework guarantees that within one producer, the consumer sees events in
   `parent_hash`-linked order. Bypasses the reorder buffer.
2. **Causal order** (`Ordering.CAUSAL`) — events delivered respecting `intended_after`
   predecessors, possibly across producers. Routed through `ReorderBuffer`.
3. **Aggregation order** (`Ordering.AGGREGATION`) — events grouped by
   `@CarveTraceAggregationProducer` key and delivered exactly-once per group. Shares the
   multi-input join machinery from design-decision.

### §9.3 Lineage and aggregation guarantees

What ships at v0.1.0:

- The protocol substrate: `intended_after` on every event, `CompoundEvent` for atomic
  multi-output per §3.7, schema-bound lineage via `schema_hash`, lifecycle events for
  schema migration / key rotation / producer registration / aggregation partials per the design decision.
- The annotation contract: `@CarveTraceAggregationProducer` and `@CarveConsumer` ship in
  `carvetrace-sdk-java-core` (Apache 2.0).
- The `Ordering` enum (`CHAIN`, `CAUSAL`, `AGGREGATION`) ships in `carvetrace-sdk-java-core` per
  design-decision.
- `ReorderBuffer` runtime that interprets `intended_after` for consumers — interface plus
  `CaffeineReorderBuffer` default impl in `carvetrace-sdk-java-pro`.
- `AggregationProducerProcessor` runtime that interprets `@CarveTraceAggregationProducer` in
  `carvetrace-sdk-java-pro`, with auto-injected `intended_after` and deterministic idempotency
  tokens via `IdempotencyTokenDeriver` (design-decision / design-decision).
- Exactly-once aggregation guarantee via `DeduplicationIndex` — interface in
  `carvetrace-sdk-java-core`, two implementations in v0.1.0:
  `StoreBackedDeduplicationIndex` (RocksDB cf_dedup, when connected to CarveTrace Store) and
  `EmbeddedDeduplicationIndex` (standalone embedded RocksDB, SDK-only deployments).

What's deferred to post-MVP (§13):

- T13 CRDT gossip layer for cross-region aggregation coordination.
- Cross-chain aggregation (CarveTrace Connect territory — §13.1).
- External Mode multi-segment proofs in CarveTrace Witness.

### §9.4 Migration: provable, continuous, self-documenting

Producer migration moves the authoritative chain from one Store node (or cluster) to
another without breaking the chain or losing events. Three migration types:

- **Single-shard transfer** — `producer P` moves from node A to node B. Source freezes
  writes, drains in-flight, transfers the chain, target verifies, control flips.
- **Producer split** — `producer P` becomes `P1` + `P2`, each owning a subset of writes.
  Each successor records `producer.split-from(P)` in its lifecycle chain.
- **Genesis-from-legacy** — a new producer continues from a non-CarveTrace predecessor by
  recording `producer.genesis-from-legacy(predecessor_hash)`.

The successor chain is never broken: the predecessor's chain is sealed and immutable;
verifiers traversing the chain follow `--follow-predecessors` to see the full lineage. The
fenced handover protocol (T6.X.4 reconfiguration) uses a CAS-in-etcd serialisation to
prevent split-brain during the flip.

Java implementation:

- `io.carvetrace.store.migration.MigrationFreeze` (PUBLIC) — passed to
  `CarveTraceNodeServiceImpl.freezeAndDrain()` to initiate freeze.
- `io.carvetrace.store.migration.MigrationFreezeException`, `MigrationState` (PUBLIC).
- `io.carvetrace.store.internal.migration.MigrationOrchestrator`, `MigrationStateMachine`
  (INTERNAL — constructed only by `CarveTraceMigrationServiceImpl`).
- gRPC `Migrate` and `Transfer` RPCs in `migration.proto`.

Operator interface: `carvetrace migrate --producer=P --to=node-B` via the `carvetrace-cli`.

### §9.5 Use case: greenfield ordering/lineage wedge

Store is for prospects building greenfield infrastructure who want a verifiable event store
as their primary event infrastructure. Applications integrate via the CarveTrace SDK; events are
chain-hashed, signed, replicated.

The pilot motion (`STRATEGY_DECISIONS.md` §S12, the "Store wedge"): a customer brings one
greenfield producer requirement, CarveTrace delivers a 3-node Store cluster integrated with their
producer code via SDK. Pilot pricing €50-100K; conversion €100K+/year.

Witness CLI subcommand (`carvetrace witness --log=L --from=hlc1 --to=hlc2 --output=proof.ctp`)
produces verifiable `.ctp` files for arbitrary time ranges from the Store chain — this is
the "Store + Witness CLI" Tier 2 deployment.

### §9.6 Operational guarantees and SLAs

Reference deployment (per v2.3 §T34, retained):

- **3-node cluster** per producer group (1 primary + 2 backups; or 1 + 1 for simple HA).
  All backups in the active set must ack for REGIONAL durability per invariant I-3N-1.
- **Per-node spec**: 8 vCPU, 32 GB RAM, 2 TB NVMe SSD.
- **etcd cluster**: 3 nodes (raft quorum), 4 vCPU / 8 GB RAM / 100 GB SSD per node, separate
  availability zones.
- **Single region** at v0.1.0. Multi-region replication is post-MVP per §13.3.

Operational defaults (per `docs/operations.md`):

| Parameter | Default | When to change |
|---|---|---|
| Fsync mode | `FSYNC_PER_BATCH` | `FSYNC_PER_WRITE` for financial writes where zero loss is non-negotiable |
| Grace period | 10 seconds | Increase to 30s in environments with occasional network jitter |
| Snapshot frequency | Daily at 02:00 local | More frequent for very high write volume producers |
| Retention minimum | P30D | P365D for regulated industries with annual audit requirements |
| Reorder buffer TTL | 30 seconds (post-MVP runtime) | Increase for workflows with known slow upstream producers |
| Read cache size | 2048 MB per node | Increase for audit-heavy replay workloads |
| Phi Accrual threshold | 8.0 | Lower = faster detection, higher false-positive rate |
| Auto-shard threshold | 500 writes/sec per producer | Lower for producers where ordering matters more than throughput |

Day-One technical checklist (operational items omitted per scope decisions):

- Generate node keypairs (`carvetrace start` does this on first run).
- Configure etcd cluster (3-node raft, separate availability zones).
- Register first producer (`carvetrace lifecycle register`).
- Verify cluster health before first write (`carvetrace status` reports active set + Phi values).

Customer-facing operational documentation (deployment, monitoring, runbook, observability)
lives in `carvetrace-store/docs/`.

---

## §10 Distribution model

### §10.1 Open layer: Maven Central + public GitHub + GitHub Releases

Open-layer artefacts publish to three channels (`STRATEGY_DECISIONS.md` §S8):

- **Maven Central** as `ma.aryamind.carvetrace:*` — `carvetrace-protocol`, `carvetrace-verify`,
  `carvetrace-sdk-java-core`. Available post-validation-gate (§S11).
- **GitHub Releases** for any standalone binary — `carvetrace-verify-{version}-cli.jar` shaded
  into a single file, published to the `carvetrace-verify` repo's Releases page.
- **Static site hosting** at `verify.carvetrace.com` (Cloudflare Pages) for the WASM verifier.

All open-layer artefacts are GPG-signed (§10.4).

### §10.2 Commercial layer: private direct delivery only

Commercial-layer artefacts ship via **private direct delivery** to paying customers under
contract (`STRATEGY_DECISIONS.md` §S9):

- Private container registry (per-customer or per-tenancy), OR
- Signed `docker save` tar archives delivered out-of-band.

Both produce the same image content; the channel difference is operational. Both carry a
detached GPG signature using the same release key (§10.4).

The public GitHub repos for commercial modules exist for SCM linkage from the commercial
license agreement, NOT as a self-service download channel.

#### §10.2.1 Operator tooling (carvetrace-cli) delivery

The proprietary `carvetrace-cli` jar reaches operators through three distribution channels per
design-decision (closes M2):

1. **Embedded in container images.** `carvetrace-cli` ships at `/opt/carvetrace/bin/carvetrace-cli.jar`
   inside the `witness-server` and `store-server` container images. Operators invoke via
   `kubectl exec` or `docker exec`. This is the canonical path for cluster operators who
   already have shell access.

2. **Standalone signed jar in delivery package.** Customer delivery packages include
   `cli/carvetrace-cli-{version}.jar` plus its detached PGP signature
   `cli/carvetrace-cli-{version}.jar.asc`. Suitable for audit workstations, multi-region or
   multi-cluster operators, jump / bastion hosts, and air-gapped environments where shell
   access to the running container is intentionally restricted.

3. **Customer-internal Maven repository.** Customers operating their own Maven
   infrastructure (Nexus, Artifactory, GitHub Packages with authentication) MAY publish
   `carvetrace-cli` internally from artefacts shipped in the delivery package. Aryamind does not
   manage this; it is customer infrastructure.

Customers SHOULD verify standalone jars (Channel 2) via GPG signature before use. The
signing key fingerprint is the Aryamind release key recorded in §10.4 and additionally
documented in `SIGNING_KEY.txt` at the root of each delivery package. Per design-decision, GPG
verification is treated as a documented prerequisite for `carvetrace-cli` rather than an aside:
customers running anti-fraud evidence infrastructure should verify their tooling integrity
on every install.

design-decision records the recommended channel per customer profile (single-cluster Witness ⇒
Channel 1; multi-cluster, audit workstation, forensic laptop, air-gapped ⇒ Channel 2;
established internal Maven ⇒ Channel 3). Channels 1 and 2 are the canonical v0.1.0
delivery paths; Channel 3 is documented for completeness.

### §10.3 Explicit non-distribution

Three rules locked in `STRATEGY_DECISIONS.md` §S10:

- **No public Docker Hub at any tier.** Neither open nor commercial CarveTrace modules are
  published to `hub.docker.com`. The WASM verifier site is the public verifier delivery
  channel; the standalone Java verifier publishes to Maven Central + GitHub Releases.
- **No Maven Central for commercial modules.** The proprietary `io.carvetrace:store-server`,
  `io.carvetrace:carvetrace-cli`, `io.carvetrace:carvetrace-sdk-java-pro`,
  `io.carvetrace:carvetrace-sdk-java-pro-spring-boot-starter`, `io.carvetrace:witness-server`, and
  `io.carvetrace.adapters:adapters-*` artefacts are NOT published to Maven Central. The
  `io.carvetrace:carvetrace-cli` artefact specifically reaches operators via the channels documented
  in §10.2.1 (container-embedded, standalone signed jar, or customer-internal Maven) — the
  same "no Maven Central for proprietary artefacts" rule that governs `store-server`,
  `witness-server`, and `carvetrace-sdk-java-pro` applies uniformly.
- **No public-tier free download of commercial modules.** The commercial repos exist on
  GitHub for SCM, audit, and reference under NDA — never as a binary delivery channel.

### §10.4 GPG signing key fingerprint

The Aryamind release key fingerprint is **`4E31F70388F04EA8`**. The full public key is
published in `carvetrace-protocol/docs/release-gpg-key.md`. Customers verify downloaded artefacts:

```bash
$ gpg --verify carvetrace-verify-0.1.0-cli.jar.asc carvetrace-verify-0.1.0-cli.jar
gpg: Signature made <DATE>
gpg: using EDDSA key 4E31F70388F04EA8
gpg: Good signature from "Aryamind Releases <releases@carvetrace.com>"
```

The same key signs Maven Central artefacts (Sonatype enforces GPG signing) and the detached
signatures shipping with private container registry images / signed tarballs.

---

## §11 Versioning and stability

### §11.1 Semantic versioning policy

CarveTrace follows Semantic Versioning 2.0. The full policy is at `docs/VERSIONING.md`. Headlines:

- **MAJOR** — incompatible API changes.
- **MINOR** — new functionality, backward-compatible.
- **PATCH** — backward-compatible bug fixes.

Every CarveTrace module is currently in pre-1.0 (`0.x.y`). Per semver, pre-1.0 allows breaking
changes between minor versions, but CarveTrace minimises breaking changes even in pre-1.0:
breaking changes are flagged in release notes, deprecated in a prior minor version where
possible, and customers in production pilots receive advance written notice via direct
delivery channels before any breaking change ships.

### §11.2 Public API stability commitments per module

| Module | Public API definition |
|---|---|
| `carvetrace-protocol` | Every public type in `io.carvetrace.protocol.*`. |
| `carvetrace-verify` | Every public type in `io.carvetrace.verify.*`. |
| `carvetrace-sdk-java-core` | Every public type in `io.carvetrace.sdk.*` excluding `io.carvetrace.sdk.pro.*`. |
| `carvetrace-store` | Every public type in `io.carvetrace.store.*` excluding `io.carvetrace.store.internal.*` (per the design decision / `api-classification-FINAL.md`). |
| `carvetrace-witness` | The YAML configuration schema + the `.ctp` output file format. |

The `1.0.0` release commits to:

- Public API stability — no breaking changes within a major version.
- Long-term support window — duration decided per-module before `1.0.0` ships.
- Minimum 6 months notice before any major version bump.

### §11.3 Spec compatibility (v3.0+ verifiers must accept v3.0+ .ctp files)

Per `STRATEGY_DECISIONS.md` §S18:

- Verifiers conformant with v3.0 accept all `.ctp` files produced by any v2.3, v2.4, or
  v3.0 writer (the wire format is unchanged across these revisions).
- Future minor spec revisions (v3.x.y) MAY add fields to the `CarveTraceWitnessProof` proto using
  protobuf compatibility rules; existing verifiers continue to read such files.
- A future major spec revision (v4.0) MAY introduce a backward-incompatible wire format,
  but the strong preference is to keep the wire format backward-compatible across major
  revisions to protect long-term verifiability of archived proofs.

`.ctp` files produced before the v1 spec freeze (any pre-launch experiments) carry no
compatibility commitment and are NOT customer-shippable.

---

## §12 Compatibility and interop

### §12.1 Cross-version compatibility

The `version` field in `CarveTraceWitnessProof` (uint32) carries the major spec version a `.ctp`
was produced under. Verifiers read this field and:

- Accept files where the version is ≤ the verifier's known major.
- Reject files where the version exceeds the verifier's known major (the verifier doesn't
  know the wire format extensions added in a later major).

For minor-version-added fields, protobuf's unknown-field handling means existing verifiers
read such files but ignore the new fields. The `summary` field in `VerificationResult` MAY
indicate "ignored unknown fields" for transparency.

### §12.2 Cross-language compatibility

A Python or Go implementation that conforms to §3.3 (canonical encoding) and §3.4
(signature scheme) produces byte-identical preimages and signatures the Java reference
accepts. The conformance harness is the corpus at
`carvetrace-verify-python/tests/fixtures/canonical-vectors.json` (the JSON form of the §3.3 golden
vectors).

The 09.06 cross-impl prompt is the validation gate: the Python verifier MUST agree with the
Java verifier byte-for-byte on every fixture. Divergences are spec gaps, not implementation
bugs — "fix the spec, not the implementation" per the design decision + the prompt's own anti-pattern rule.

### §12.3 Reference implementations

| Language | Status | Repository |
|---|---|---|
| Java (production) | Shipped at v0.1.0 | `carvetrace-protocol` + `carvetrace-verify` + `carvetrace-sdk-java-core` |
| Rust (verifier) | Shipped at v0.1.0 (pending validation gate) | `carvetrace-verify-wasm` |
| Python (test artefact) | Skeleton at v0.1.0; full verifier in 09.06 | `carvetrace-verify-python` |
| Go SDK | Post-MVP, customer-driven | (not yet repo'd) |

The Java implementations are normative for the protocol. The Rust and Python implementations
are conformance-gated; divergences are spec gaps.

---

## §13 Out of MVP scope

The following features are explicitly **deferred** from v0.1.0. Each entry has a specific
trigger that would prompt revisiting; "customer-driven" is the catch-all for items where no
specific trigger applies. Shipped features that previously occupied slots in this section
have been removed; the per-section history is preserved in
`docs/SPEC_DECISIONS.md` (design-decision aggregation, design-decision query index, design-decision mTLS, design-decision annotation
runtime) and in Appendix D of this spec.

| Feature | Why deferred | Trigger to revisit | Reference |
|---|---|---|---|
| §13.1 CarveTrace Connect (bilateral verifiable history exchange) | See expanded narrative below. **Committed to v0.2.0** (target launch Q3 2026). Connect is a platform extension of the same tamper-evident event integrity infrastructure (S1) applied to cross-organisation scenarios per the wedge-then-platform logic (S20). | v0.2.0 commitment is locked; no per-customer trigger required. Design document at `docs/carvetrace-connect-design.md` is drafted during the v0.1.0 launch month. | `carvetrace-connect/` placeholder repo; v2.3 §T27 design retained; STRATEGY_DECISIONS S20. |
| §13.2 CarveTrace Contracts (cryptographic evidence for algorithmic decisions) | See expanded narrative below. v0.2.0+ commitment with customer-driven timing. Reframed from prior "deterministic verifiable execution" framing under fraud-evidence wedge logic; commercial positioning becomes "evidence for algorithmic decisions" rather than smart-contract-adjacent execution. | First paying customer with algorithmic-accountability requirement (AI/ML model output, pricing engine decision, algorithmic trading execution, automated decision audit). | `carvetrace-contracts/` placeholder repo. |
| §13.3 Multi-region replication | v0.1.0 is single-region. The cross-region observable-bounded-async design exists in v2.3 §T6 but isn't shipped. | First paying Store customer with multi-region active-active or active-passive requirement. | v2.3 §T6 design; future post-MVP design doc. |
| §13.4 Postgres CDC adapter (and other Witness inputs) | Kafka is the only adapter at v0.1.0. Postgres CDC, S3 polling, webhooks are designed but not shipped. | Customer-driven, per-adapter (e.g., first paying Witness customer running Postgres). | `carvetrace-adapters/adapters-postgres-cdc` (placeholder). |
| §13.5 Python/Go SDKs as products | Python verifier is a validation-gate test artefact, NOT a customer SDK. | First paying customer with non-Java producer requirement. | `carvetrace-verify-python` (test only). |
| §13.6 Verifiable read replicas + native S3 tiering | v2.3 §T20 detailed protocol (~120 lines). Architecture is designed but not shipped. | First paying Store customer with a multi-TB chain that needs cold-tier S3 + read replicas. | v2.3 §T20 design; future post-MVP design doc. |
| §13.8 AutoPartition mode (former §T21) | v2.3 §T21 dynamic consumer scaling. | Customer-driven (first customer with consumer scale-out requirement that the manual-partition contract doesn't satisfy). | v2.3 §T21 design. |
| §13.11 Public Transparency Mode | v2.3 §T16. No paying customer driving the use case; removed entirely from v3.0 body. If a customer ever asks, returns as a separate "CarveTrace Transparency" module in a future spec revision. | Specific external-publication requirement from a paying customer. | v2.3 §T16 design (deprecated). |
| §13.12 Privacy / selective disclosure primitives | See expanded narrative below. Year-2 deferral for cryptographic-engineering-depth reasons; v0.1.0 by-reference payloads (§5.2) cover basic privacy use cases. | Customer signal will drive prioritisation within year-2; whistleblower-protection / discovery-without-PII / regulatory-verification-without-PII customer pulls. | `docs/carvetrace_technical_spec_v3.0.md` §5.2 (by-reference payloads); SPEC_DECISIONS design-decision-design-decision. |
| §13.13 Anomaly detection module (`carvetrace-analyze`) | See expanded narrative below. Analytics work distinct from cryptographic primitives; speculative detectors before customer signal would anchor expectations on patterns that may not match real fraud profiles. | Year-2 evaluation post-customer-driven detector requirements. | n/a (placeholder concept; no repo yet). |

**§13.7, §13.9, §13.10 are removed.** Query index (design-decision / 09.09), aggregation
runtime (design-decision / 09.08), and node-to-node mTLS (design-decision / 09.10) all shipped at v0.1.0 and no
longer belong in the deferred-features section. Their implementation history is in
Appendix D and `docs/SPEC_DECISIONS.md`.

### §13.1 — CarveTrace Connect: bilateral verifiable history exchange

> **§13.1 — CarveTrace Connect: bilateral verifiable history exchange.**
> CarveTrace Connect is the protocol for two organizations to exchange
> cryptographic proofs of business events that both parties
> signed, neither party can later alter, and any third party
> (auditor, regulator, court) can verify without trusting either
> organization. Connect is committed to v0.2.0 with a target
> launch of Q3 2026. Design document at
> `docs/carvetrace-connect-design.md` (drafted during v0.1.0 launch
> month, referenced by sales conversations with prospects who
> need cross-organization fraud evidence — trade finance,
> reinsurance, B2B disputes, vendor invoice fraud). Connect is
> NOT a separate product; it is a platform extension of the same
> tamper-evident event integrity infrastructure (S1) applied to
> cross-organization scenarios per the wedge-then-platform
> logic (S20).

### §13.2 — CarveTrace Contracts: cryptographic evidence for algorithmic decisions

> **§13.2 — CarveTrace Contracts: cryptographic evidence for
> algorithmic decisions.** Contracts addresses algorithmic
> accountability — the increasingly regulated requirement that
> AI/ML model outputs, pricing engine decisions, algorithmic
> trading executions, and automated decisions be
> cryptographically provable. v0.2.0+ commitment, customer-driven
> timing. Reframed from prior "deterministic verifiable
> execution" framing under fraud-evidence wedge logic; the
> commercial positioning becomes "evidence for algorithmic
> decisions" rather than smart-contract-adjacent execution.

### §13.12 — Privacy / selective disclosure primitives

> **§13.12 — Privacy / selective disclosure primitives.**
> Zero-knowledge proofs, redactable signatures, and selective
> Merkle disclosure for use cases where parties need verifiable
> evidence without full content exposure (whistleblower
> protection, defendant-without-discovery contexts, regulatory
> verification without PII). Deferred to year-2 because:
> (a) the cryptographic engineering requires domain expertise
> that doesn't compress with current implementation velocity;
> (b) the commercial market is real but specialized (most
> v0.1.0 fraud-evidence customers don't need this);
> (c) the simpler by-reference payload mechanism (§5.2) covers
> basic privacy use cases at v0.1.0. Customer signal will drive
> prioritization within year-2.

### §13.13 — Anomaly detection module (`carvetrace-analyze`)

> **§13.13 — Anomaly detection module (`carvetrace-analyze`).**
> Pattern-based detection of fraud-indicative chain anomalies
> (rate changes, schema mismatches, causality graph
> inconsistencies). Deferred because anomaly detection is
> analytics work distinct from cryptographic primitives, and
> shipping speculative detectors before customer signal would
> anchor expectations on patterns that may not match real fraud
> profiles. Year-2 evaluation post-customer-driven detector
> requirements.

---

## §14 Appendices

### Appendix A — Module-to-Repository mapping

The canonical per-module table — license, distribution channel, MVP status — is in
`STRATEGY_DECISIONS.md` §6. This appendix carries only the technical mapping needed to read
the spec self-contained:

| Module | Repository | Coordinates |
|---|---|---|
| carvetrace-protocol | `aryamind-tech/carvetrace-protocol` | `ma.aryamind.carvetrace:carvetrace-protocol` |
| carvetrace-verify | `aryamind-tech/carvetrace-verify` | `ma.aryamind.carvetrace:carvetrace-verify` |
| carvetrace-verify-wasm | `aryamind-tech/carvetrace-verify-wasm` | (Cargo crate; not Maven) |
| carvetrace-sdk-java-core | `aryamind-tech/carvetrace-sdk-java-core` | `ma.aryamind.carvetrace:carvetrace-sdk-java-core` |
| carvetrace-verify-python | `aryamind-tech/carvetrace-verify-python` | (Python; PyPI publication post-MVP) |
| carvetrace-witness | `aryamind-tech/carvetrace-witness` | `io.carvetrace:witness-server` (private channel) |
| carvetrace-store | `aryamind-tech/carvetrace-store` | `io.carvetrace:store-server` (private channel) |
| carvetrace-cli | `aryamind-tech/carvetrace-cli` | `io.carvetrace:carvetrace-cli` (private channel) |
| carvetrace-adapters | `aryamind-tech/carvetrace-adapters` | `io.carvetrace.adapters:adapters-*` (private channel) |
| carvetrace-sdk-java-pro | `aryamind-tech/carvetrace-sdk-java-pro` | `io.carvetrace:carvetrace-sdk-java-pro` (private channel) |
| carvetrace-sdk-java-pro-spring-boot-starter | `aryamind-tech/carvetrace-sdk-java-pro-spring-boot-starter` | `io.carvetrace:carvetrace-sdk-java-pro-spring-boot-starter` (private channel) |
| carvetrace-connect | `aryamind-tech/carvetrace-connect` | (placeholder; post-MVP) |
| carvetrace-contracts | `aryamind-tech/carvetrace-contracts` | (placeholder; post-MVP) |
| carvetrace (meta) | `aryamind-tech/carvetrace` | (docs only) |

### Appendix B — Decision log references

Every section of v3.0 representing a decision change from v2.3 cross-references the entry
in `docs/SPEC_DECISIONS.md` that drove the change. The full SPEC_DECISIONS.md log spans
design-decision–design-decision+; the entries directly relevant to v3.0 prose:

| Entry | Decision | v3.0 section |
|---|---|---|
| design-decision | carvetrace-core → carvetrace-protocol rename + carvetrace-store extraction | §2.1, §3, throughout |
| design-decision | HashComputer goes to carvetrace-protocol, not carvetrace-verify | §3, §6.1 |
| design-decision | Server-side classes in carvetrace-core go to carvetrace-store, not carvetrace-protocol | §9.1 |
| design-decision | SDK / CLI carry-over BUSL dependency on store-server (resolved post-07.06) | §6.1, §9.1 |
| design-decision | Tiered module licensing (open verification + commercial generation) | §2.2 |
| design-decision | carvetrace-connect repositioning (audit design-decision-CRIT-1) | §13.1 |
| design-decision + design-decision | CarveTrace Witness distribution model: per-adapter Docker images | §8.1 |
| design-decision | CTP_SPECIFICATION.md is authoritative; v2.3 §T30 example proto is illustrative | §4.1 |
| design-decision | Witness Analysis Extensions placement: inline within signed scope | §7.5, §8.1 |
| design-decision | WASM verifier: Rust → wasm-pack, separate repo | §7.3 |
| design-decision | verify-comparison: package not submodule; proof-level granularity | §7.1 |
| design-decision–design-decision | Dual payload mode (PM.01, spec v2.4) | §5 |
| design-decision | Store public API vs internal classification | §9.1 |
| design-decision | Multi-segment Merkle architecture: rotation triggers, within-segment anchor semantics (design-decision R3), byte-identity preservation, rotation seam atomicity, leaf-prefix path encoding, External Mode single-segment scope | §3.7, §4.2, §4.4 |
| design-decision | Aggregation runtime architecture: three ordering modes, `ReorderBuffer` interface + Caffeine impl + `AnomalyEmittingEvictionPolicy`, idempotency token derivation, `DeduplicationIndex` interface + Store-backed and Embedded impls, `AggregationPartial` lifecycle event, `@CarveTraceAggregationProducer` runtime placement, `Ordering.CAUSAL` consumer runtime. **F-18 wiring closures (design-decision + design-decision.1.3, 2026-05-10):** `AggregationProducerProcessor` emits `aggregation.partial` after each persisted checkpoint via the `PartialAggregationEmitter` SPI (default `DefaultPartialAggregationEmitter` over `CarveTraceRuntime.emitLifecycle(...)`); checkpoint-then-emit ordering with emit failures isolated; replay re-emission produces a byte-identical `AggregationPartial` proto payload via `PartialState.foldedInputHashes()` supplying a deterministic `received_hash` on the `recover()` path. | §3.7, §6.2, §9.2, §9.3 |
| design-decision | Embedded query index architecture: three RocksDB column families, index-as-chain replay invariant, per-producer index isolation, additive-extensible builder API, restart rebuild from chain replay, synchronous index writes (design-decision LOCKED), public/internal package classification | §9.1, §13.7 |
| design-decision | Node-to-node mTLS: cert generation per the design decision (ECDSA P-256 self-signed X.509), `TrustEstablishmentPolicy` PUBLIC strategy + TOFC default, trust-store-as-CarveTrace-log, trust-store distribution via cluster join, cert rotation with retire TTL, cert expiry auto-revoke (design-decision NEW vs v2.3), compromise handling via chain-as-revocation-list, `CarveTraceNodeServer.start()` throw fix, public/internal package classification | §9.1, §13.10 |
| design-decision | Annotation runtime: `@CarveProducer` runtime via `ProducerInvoker` (design-decision, distinct from `AggregationProducerProcessor`), `@CarveConsumer` via extended `ConsumerDispatcher`, `ChainHeadStore` + `ConsumerCheckpointer` interfaces in carvetrace-sdk-java-core (design-decision cycle-break mirroring design-decision; embedded impls use RocksDB not MapDB; design-decision amended via.1 — `StoreBackedChainHeadStore` persists the full `ChainHead` triple via the new `CasStore.compareAndSwapTriple` method, closing the 09.11 deviation 5 best-effort-zero gap), Spring Boot integration via `carvetrace-sdk-java-pro-spring-boot-starter` sibling repository (design-decision revised in.0a — supersedes the deviation-3 documentation-only approach shipped in 09.11), reflection default + opt-in compile-time scanner, public/internal classification. **F-16 wiring closures (design-decision.1c, design-decision.2c, design-decision.4c, design-decision.5c —.1.1, 2026-05-09):** `CarveTraceRuntime.emitLifecycle(...)` + `CarveTraceAnnotationRegistrar` emit `producer.registered` once per producer-id (design-decision.1c); `ConsumerDispatcher.halted` + composed registrar reporter emit `consumer.error` AND halt the dispatcher on first handler exception (design-decision.2c); `CarveTraceRuntime.shutdown()` / `AutoCloseable` + Spring `CarveTraceRuntimeShutdownLifecycle` (`SmartLifecycle` + `DisposableBean`) emit `producer.suspended` per registered producer-id on graceful shutdown (design-decision.4c); spec §6.2 prose verified accurate post-fix (design-decision.5c). Wiring-fixes inside the existing design-decision surface, not new architecture. The five `@Disabled` integration tests landed in `carvetrace-sdk-java-pro-spring-boot-starter` (09.07.1) re-enabled and pass green. | §6.2 |
| D-CC | Three-way verifier conformance (Java + Python + WASM) on shared 28-fixture corpus (D-CC1), corpus stays in carvetrace-verify-python (D-CC2), WASM runs via Node.js target not browser (D-CC3), customer-facing byte-identical guarantee in carvetrace-verify README (D-CC4). Closes 09.02.1 / closes the validation-gate cross-impl item before 09.07. | §7.7 |
| design-decision | Multi-party signing extension: REQUIRED_ALL + THRESHOLD event semantics, canonical preimage extension with multi_party_indicator + additional_signers + optional threshold_required (design-decision, NONE preserves design-decision byte-identity), signature-list storage layer, per-mode verification semantics with binary PASS/FAIL, MultiPartyEventSigner + MultiPartySignedEvent.aggregate API in carvetrace-sdk-java-core, @CarveProducer.coSigners + thresholdSigners + thresholdRequired annotation surface with synchronous in-process aggregator. Closes 09.13. Cross-impl conformance vectors at `carvetrace-verify-python/tests/fixtures/multi-party-vectors.json` (Java + Python + WASM three-way agreement post-09.07.2 — see D-WASM-1). | §3.1, §3.3, §3.4, §6.1, §6.2 |
| design-decision | External time anchoring: `external.time-anchor` lifecycle event with RFC 3161 token + chain-head digest + TSA identity + HLC, TSA configuration surface with default DigiCert + FreeTSA + customer-TSA endpoints, opt-in cadence-driven scheduler with non-blocking TSA-failure handling, event-level verification with attribution `external_time_anchor_invalid` and HLC-vs-genTime consistency check, bundled-roots + custom + JVM-fallback trust model with revocation deferred to v0.2.0, `carvetrace anchor` CLI commands trigger / status / verify. Closes 09.14. Cross-impl conformance vectors at `carvetrace-verify-python/tests/fixtures/anchor-vectors.json` (Java + Python + WASM codec-layer three-way agreement post-09.07.2 — see D-WASM-2; full RFC 3161 token verification in WASM partial per D-WASM-3). | §3.7, §3.8, §7.4 |
| D-WASM | WASM verifier multi-party + anchor closure (closes F-15): design-decision multi-party canonical preimage ported byte-for-byte to Rust (D-WASM-1), design-decision ExternalTimeAnchor codec layer ported byte-for-byte to Rust (D-WASM-2), full RFC 3161 TimeStampToken verification in WASM partial for v0.1.0 with documented `EXTERNAL_TIME_ANCHOR_INVALID` reason for real-looking tokens (D-WASM-3, deferred to v0.1.x follow-up pending wasm32-friendly RFC 3161 / CMS Rust crate), bundled DigiCert + FreeTSA roots + browser-side `add_trust_root` API deferred to D-WASM-3 finalisation (D-WASM-4). Cross-impl conformance vectors C, D, E (multi-party) + F, G (anchor) reach three-way Java + Python + WASM agreement on documented `preimage_hex`, `expected_hash`, codec field values, and placeholder-token MALFORMED verdict. Closes 09.07.2. | §7.3 |
| design-decision | Enumeration-based proofs of non-existence: model = walk supplied events, filter to HLC range, confirm none match (design-decision, cryptographic non-membership deferred to v0.2.0); five-primitive predicate language `SchemaHashMatches` / `IntendedAfterContains` / `SignedBy` / `PayloadContainsPattern` + `And` / `Or` composition, no NOT, no external resolution (design-decision — `EventTypeMatches` and `SchemaHashMatches` collapse to one primitive at the implementation level since the on-event field is a 32-byte hash, not a string); `NonExistenceProver.prove(Path, Iterable<CarveEvent>, long, long, NonExistencePredicate)` API (design-decision — events parameter added vs the prompt's draft signature because the `.ctp` does not carry per-event payloads); range-coverage check throws `IllegalArgumentException` rather than returning false-positive PASS on out-of-range queries; `carvetrace non-existence verify` CLI with tiny `key=<hex>` AND/OR DSL. Closes 09.15. Implemented in `io.carvetrace.verify.nonexistence` (Apache 2.0) + `io.carvetrace.cli.nonexistence` (proprietary). | §7.8 |
| design-decision | Hardware-backed key management via PKCS#11: opt-in `Pkcs11EventSigner` in `carvetrace-sdk-java-core` whose signature bytes are byte-identical to the software signer (design-decision, verifiers unchanged → D-CC unaffected); shared YAML configuration shape across Witness / Store / Spring starter with PIN sourced from env var, never inline; on-HSM key generation via JCA `KeyPairGenerator.getInstance("EC", provider)` so the private scalar is created inside the token; validated targets AWS CloudHSM + Google Cloud HSM + Azure Dedicated HSM + SoftHSM2, on-prem HSMs architecturally supported but unvalidated; public `EventSigner` API unchanged so customer application code is identical regardless of where the key lives; SoftHSM2-gated tests via `@EnabledIfSoftHsmAvailable` keep the build green when SoftHSM2 isn't installed. Closes 09.16. Cross-impl conformance unchanged because the wire signature is unchanged. | §3.6, §6.1, §6.5 |
| design-decision | Evidence summary presentation layer over `.ctp` verification: `EvidenceSummary` record as a parallel projection of `VerificationReport` for non-developer audiences; six-section content surface — header / chain of custody / cryptographic checks / event manifest / trust model / verifier footer; evidence-grade visual discipline — serif body, status-only colour, grouped-hex hashes, no decorative gradients / shadows; browser verifier `verify.carvetrace.com` upgrade to render the same HTML inline post-verification with `window.print()` Download-PDF button; `carvetrace evidence-package` CLI for multi-file ZIP bundling with chain-of-custody metadata; custodian signing leverages design-decision's `Pkcs11EventSigner` when `--pkcs11-*` flags are set, software key path otherwise; license boundary — single-file summary in open layer (Apache 2.0), multi-file bundling + custodian signing in proprietary `carvetrace-cli`; PDF rendering via `com.openhtmltopdf:openhtmltopdf-pdfbox` (design-decision — pure Java, no native deps); golden-file HTML tests with volatile-field stripping plus PDF structural-validity tests via PDFBox. Closes 09.17. Implemented in `io.carvetrace.verify.evidence` (Apache 2.0) + `io.carvetrace.cli.evidence` (proprietary) + `verify.carvetrace.com` (web). | §7.4, §7.9 |
| design-decision | Post-09.06.5 implementation decisions consolidation: cross-reference entry collecting design-decision (aggregation runtime), design-decision (query index), design-decision (mTLS), design-decision (annotation runtime), design-decision (multi-party signing), design-decision (external time anchoring), design-decision (proof of non-existence), design-decision (PKCS#11 hardware keys) as the v0.1.0 commercial layer architecture. Each decision was implemented via a corresponding 09.x prompt with cross-impl harness validation where wire format was affected. Closes 09.12 v2. Numerically lower than design-decision–design-decision because the consolidation slot was reserved at the five-review synthesis time but execution-time ordering shipped design-decision–design-decision individually first. | This appendix; §13 cleanup; STRATEGY_DECISIONS S1, S5, S20, S21, S22 (via §11). |
| design-decision | Resilience patterns. Witness-side (design-decision–design-decision): pattern selection per dependency (Resilience4j retry + per-attempt timeout around `EventSource.start` Kafka/CDC poll and `ProofWriter.write` S3/filesystem write; circuit breaker intentionally not used at the witness boundary in v0.1.0); optional `resilience:` YAML config block; `WitnessMetrics` SPI with five operational counters (`carvetrace_witness_kafka_poll_retries_total`, `carvetrace_witness_kafka_poll_failures_total`, `carvetrace_witness_s3_write_retries_total`, `carvetrace_witness_s3_write_failures_total`, `carvetrace_witness_s3_write_timeouts_total`); decorator placement in `witness-core` so adapters and sinks remain free of resilience concerns. SDK-side closure (design-decision deferred at 09.05; closed at 09.07.3 under design-decision–design-decision as a no-op): the SDK does not ship a gRPC client in v0.1.0 (no `CarveTraceClient`, no `ManagedChannel`, no protobuf stub), so there is no gRPC call site to wrap; integration with `carvetrace-store` is in-process via `ProducerContext`. A forward-compatible kit ships under `io.carvetrace.sdk.pro.resilience` (`DefaultGrpcResilienceConfig`, `RetryableSinkClassifier` with conservative don't-retry-unknown default per the design decision, `ResilientEventSink` decorator) for customers who later wire a remote `EventSink`; `CarveTraceMetrics` gains `recordSinkRetry` / `recordSinkTimeout` / `recordSinkCircuitBreakerTransition` so Spring Boot starter Micrometer wrappers re-expose `carvetrace_sdk_grpc_retries_total` / `carvetrace_sdk_grpc_circuit_breaker_state` / `carvetrace_sdk_grpc_timeouts_total`. design-decision documents the witness-side increment in Appendix D; design-decision closure is a no-op. Closes F-13. | §1, §6.2 |

#### Sidebar — design alternative considered: fastest-ack quorum replication (former §T23)

A "fastest-ack quorum" design — ack on the fastest M-of-N backups rather than waiting for
all backups in the active set — was considered and rejected. The rejection rationale
matters because every distributed-systems-literate prospect asks "why not Raft / quorum?"
within the first sales conversation; the answer must be in the canonical document.

The rejection: fastest-ack quorum violates Invariant I1 (every recorded event is durable on
all backups in the active set BEFORE the producer ack returns). With fastest-ack, an event
acknowledged on the first M backups can be lost if those M backups all fail before the
slower N−M backups receive it. The producer has been told "your event is durable" but the
event survives only on the first M nodes — a violation of "no silent data loss."

CarveTrace's actual choice: **all-ack within the active set, with explicit DEGRADED tracking when
a backup is missing**. The active set is reconfigurable (T6.X) so a slow backup can be
removed via a CAS-in-etcd operation, but until the removal, every member must ack. This
trades latency (the slowest backup bounds write latency) for explicit durability semantics
(every ack means every-active-backup-has-it).

The full rationale is in v2.3 §T23 (retained as a design-history reference). The post-v0.1.0
roadmap may revisit quorum semantics if a paying customer's workload demonstrates the
all-ack latency cost in production.

### Appendix C — Glossary

- **Active set** — the set of backups currently included in the durability commitment for a
  given producer. Reconfigurable via CAS-in-etcd (T6.X).
- **Anchor** — a Merkle root checkpoint within a `ChainProof.anchors[]` array.
- **Boundary event** — for a multi-segment proof, the last leaf of segment N (whose append
  triggered rotation creating segment N+1's lifecycle event); seeds the within-segment
  Merkle inclusion path for that segment per the design decision R3.
- **`.carvetrace` contact card** — out-of-band cross-organisation trust establishment file
  (post-MVP, §13.1).
- **`.ctp` proof file** — CarveTrace Witness Proof; portable, verifiable, self-contained proof of
  a contiguous range of events.
- **Causal context** — runtime that propagates `intended_after` references across virtual
  threads in a producer (post-MVP, in `carvetrace-sdk-java-pro`).
- **Chain hash** — the SHA-256 of an event's canonical preimage; the event's identity.
- **Compound event** — an event packing N sub-events under one chain-bound preimage (§3.7).
- **Content reference (`ContentRef`)** — a by-reference payload: URI + content hash + size +
  type; the chain records the cryptographic claim, content stays at the URI.
- **Durability levels** — REGIONAL (all active-set backups ack'd), DEGRADED (within grace
  period, some backups missing), WRITE_BLOCKED (grace expired, writes refuse).
- **External Mode** — CarveTrace Witness ingestion: events come from external sources (Kafka, CDC,
  …), Witness signs and frames them as `.ctp` files.
- **Fingerprint** — `producer_key_fingerprint` is the SHA-256 of the producer's
  DER-encoded public key; 32 bytes.
- **Hybrid Logical Clock (HLC)** — 64-bit signed integer encoding causal-time-bounded
  monotonic clock; per-producer monotonic; not authoritative wall-clock.
- **Intended-after (`intended_after`)** — list of predecessor event hashes the consumer
  must process before this event; protocol-level primitive for causal ordering.
- **Lifecycle event** — first-class event types for producer state changes: schema
  evolution, key compromise, suspend/decommission/transfer.
- **Multi-segment Merkle** — design-decision protocol extension where a proof spanning multiple
  producer segments carries one anchor per segment; each non-final anchor's path proves
  the boundary event sits in that segment's tree. Native Mode only in v0.1.0 per the design decision.
- **Native Mode** — CarveTrace Store ingestion: applications write events directly via the SDK,
  Store chain-hashes / signs / replicates them.
- **Preimage** — the byte sequence (per §3.3) that BOTH the SHA-256 hash AND the ECDSA
  signature cover.
- **Producer-owned log** — every event is written to the producer's own local disk; no
  event leaves the producer without the producer's explicit replication. The first of the
  Four Principles.
- **Segment rotation** — CarveTrace Store's per-producer transition from one Chronicle Queue
  segment to the next, triggered by soft-cap byte threshold (default 128 MiB) or
  configurable UTC hour-of-day per the design decision. Each rotation seals the prior segment's Merkle
  tree and emits a `SegmentRotation` lifecycle event as leaf 0 of the new segment.
- **Validation gate** — the alignment audit + 09.06 cross-impl + license
  boundary + headers + LICENSE files + READMEs checks. Gates publication of v0.1.0
  artefacts.
- **Witness proof** — the `.ctp` file produced by CarveTrace Witness or by `carvetrace witness` CLI
  against a Store chain.

### Appendix D — Change history

A summary of structural changes from v2.3 to v3.0. The full per-section drift audit is in
`docs/spec-v3.0-drift-report.md`; the resolved-findings narrative is in
`docs/spec-v2.3-to-v3.0-changelog.md`.

**Major changes:**

- Cover page rebuilt: title, version, date, domain.
- Module taxonomy expanded from 7 modules to 13 (added `carvetrace-protocol`, `carvetrace-verify-wasm`,
  `carvetrace-sdk-java-pro`, `carvetrace-adapters`, `carvetrace-verify-python`).
- License model corrected: BUSL → proprietary commercial across `carvetrace-witness`, `carvetrace-store`,
  `carvetrace-cli`, `carvetrace-adapters`, `carvetrace-connect`, `carvetrace-contracts`, `carvetrace-sdk-java-pro`.
- Distribution model added (§10): Maven Central + GitHub Releases for open layer; private
  direct delivery for commercial layer; **explicit no-Docker-Hub-at-any-tier** rule.
- Canonical encoding documented (§3.3) byte-precisely: fixed-size + length-prefixed binary,
  NOT "canonical CBOR" as some earlier prose claimed.
- §T1 Four Principles preimage formula corrected: was `payload + parent_hash + producer_seq
  + producer_pub_key`; now correct `parent_hash + hlc + schema_hash + producer_key_fingerprint
  + intended_after_count + intended_after + payload_length + payload`. The wrong v2.3 §T1
  formula was a stale documentation artefact, not a behaviour change — verified by
  Phase 2 investigation A: zero implementations match the wrong formula.
- EventSigner placement documented (§6.1): Apache 2.0 reference primitive in
  `carvetrace-sdk-java-core` (moved out of proprietary in 07.06.2).
- Store public API split documented (§9.1): `io.carvetrace.store.*` public, `io.carvetrace.store.internal.*`
  internal; per the design decision / design-decision / `api-classification-FINAL.md`.
- Dual payload mode added (§5): inline + by-reference, both shipped at v0.1.0 (PM.01 /
  design-decision–design-decision).
- §13 "Out of MVP scope" added: 11 deferred features with explicit trigger-to-revisit
  columns.
- §T16 Public Transparency Mode removed entirely.
- §T9, §T20, §T21 substantially reduced to one-paragraph entries in §13.
- §T11/T12/T13 Aggregation reduced to §13.9 (annotation in core; runtime in pro
  placeholder).
- §T28 renamed "Cryptographic primitives": describes only what ships; mTLS portion moved
  to §13.10.
- New appendices A–D for self-contained reading.

**Cross-cutting sweeps:**

- Module names: "CarveTrace Core" → "CarveTrace Protocol"; "carvetrace-core" → "carvetrace-protocol";
  "carvetrace-server" → "carvetrace-store".
- License: "BUSL" / "Business Source License" → "proprietary commercial".
- URLs: `github.com/carvetrace-io/*` → `github.com/aryamind-tech/*`.
- Domain: `carvetrace.io` / `verify.carvetrace.io` → `aryamind.ma/carvetrace` / `verify.carvetrace.com`.
- GroupId: open-layer `io.carvetrace:*` → `ma.aryamind.carvetrace:*`; proprietary retains `io.carvetrace:*`.
- Status: "v1 launch (week N work)" → "v0.1.0 (shipped)" or "post-MVP" per current reality.
- SDK: "carvetrace-sdk-java-core" (single artefact) → "carvetrace-sdk-java-core" (Apache) + "carvetrace-sdk-java-pro"
  (proprietary, post-MVP placeholder) where relevant.

**What did NOT change between v2.3 and v3.0:**

- The cryptographic core: chain construction, signature scheme, Merkle tree, canonical
  preimage byte layout. (v2.3 §T22 already had the correct preimage layout; v3.0 just
  promotes it to a first-class section and corrects the v2.3 §T1 contradiction.)
- The `.ctp` file format at the wire level (frozen at CTP_SPECIFICATION.md v1.0.0).
- The verification semantics (per-axis verdict, three depth levels).
- The four-principle architectural framing.

Code that verifies v2.3-produced `.ctp` files continues to work against v3.0 specification.
The changes between v2.3 and v3.0 are documentation, not behaviour.

#### Decision history (v3.0 baseline + post-v3.0 additions)

The v3.0 baseline ships under the strategic positioning locked by the five-review
synthesis (`STRATEGY_DECISIONS.md` §11, S1 / S5 / S20 / S21 / S22). Architectural
additions below are documented inline in §3–§10; this table is the chronological
evidence pointer. Cumulative validation evidence: 28/28 cross-impl harness three-way
agreement (Java + Python + WASM); 120/120 carvetrace-protocol tests; 157/157 carvetrace-sdk-java-pro
tests; 381/381 carvetrace-store tests; per-CLI suites green. Per-finding closure log lives
in `carvetrace-verify-python/findings.md`; per-prompt evidence is preserved in
`docs/SPEC_DECISIONS.md` (design-decision–design-decision, D-CC, D-WASM) and per-repo git history.

| Date | Prompt | Decision(s) | Summary | Sections touched | Wire-format impact |
|---|---|---|---|---|---|
| 2026-05-09 | 09.06.5 | design-decision | Native Mode multi-segment Merkle: rotation triggers, within-segment anchor semantics (design-decision R3), byte-identity preservation, rotation seam atomicity, leaf-prefix path encoding, External Mode single-segment scope. Cross-impl harness 28/28. | §3.7, §4.1, §4.2, §4.4 | Additive; CTP §5.2 patched 1.0.0 → 1.0.2. design-decision byte-identity preserved. |
| 2026-05-09 | 09.08 | design-decision | Aggregation runtime: `ReorderBuffer` interface + Caffeine impl + `AnomalyEmittingEvictionPolicy`, `IdempotencyTokenDeriver`, `DeduplicationIndex` interface with Store-backed and Embedded impls, `AggregationPartial` lifecycle event, `@CarveTraceAggregationProducer` runtime, `Ordering.CAUSAL` consumer runtime. Closes §13.9 deferral. T13 CRDT gossip remains out of scope. | §6.2, §9.2, §9.3 | None at the wire. New lifecycle event type added. |
| 2026-05-09 | 09.09 | design-decision | Embedded query index: three RocksDB column families, index-as-chain replay invariant, per-producer isolation, additive-extensible builder API, restart rebuild from chain replay, synchronous index writes, public/internal classification. Public `QueryBuilder` / `QueryResult` API + `carvetrace query` CLI subcommand. Closes §13.7 deferral. | §9.1 | None — derived index, not a wire change. |
| 2026-05-08 | 09.10 | design-decision | Node-to-node mTLS: ECDSA P-256 self-signed X.509 certs per node, `TrustEstablishmentPolicy` PUBLIC strategy + TOFC default, trust-store-as-CarveTrace-log, trust-store distribution via cluster join, cert rotation with retire TTL, cert auto-revoke on expiry (design-decision — NEW vs v2.3), compromise handling via chain-as-revocation-list, `CarveTraceNodeServer.start()` throw fix, public/internal classification. CLI commands: `carvetrace rotate-node-key`, `carvetrace trust list-nodes`, `carvetrace trust revoke-node`, `carvetrace cluster join`. Closes §13.10 deferral and M3 / F-9. | §9.1 | None — transport security, not chain wire. |
| 2026-05-08 | 09.11 / 09.11.0a / 09.11.1 | design-decision | Annotation runtime: `@CarveProducer` runtime via `ProducerInvoker` (design-decision, distinct from `AggregationProducerProcessor`), `@CarveConsumer` via extended `ConsumerDispatcher`, `ChainHeadStore` + `ConsumerCheckpointer` interfaces in `carvetrace-sdk-java-core` (design-decision cycle-break mirroring design-decision; amended in 09.11.1 — `StoreBackedChainHeadStore` persists the full `ChainHead` triple via `CasStore.compareAndSwapTriple`, closing 09.11 deviation 5 best-effort-zero), Spring Boot integration via `carvetrace-sdk-java-pro-spring-boot-starter` sibling repository (design-decision revised in 09.11.0a), reflection default + opt-in compile-time scanner, public/internal classification. Resolves M1 contradiction in pre-09.11 §6.2. | §6.2 | None — runtime placement, not wire. |
| 2026-05-09 | 09.02.1 | D-CC | Three-way verifier conformance (Java + Python + WASM) on shared 28-fixture corpus (D-CC1), corpus stays in `carvetrace-verify-python` (D-CC2), WASM runs via Node.js target not browser (D-CC3), customer-facing byte-identical guarantee in `carvetrace-verify` README (D-CC4). Phase 3 ports design-decision leaf-prefix path encoding into the WASM verifier; conformance reaches 28/28 three-way. | §7.7 | None — conformance contract over the existing wire. |
| 2026-05-09 | 09.13 | design-decision | Multi-party signing: REQUIRED_ALL + THRESHOLD event semantics, canonical preimage extension with `multi_party_indicator` + `additional_signers` + optional `threshold_required` (design-decision — NONE preserves design-decision byte-identity), signature-list storage layer, per-mode verification semantics with binary PASS/FAIL, `MultiPartyEventSigner` + `MultiPartySignedEvent.aggregate` API in `carvetrace-sdk-java-core`, `@CarveProducer.coSigners` + `thresholdSigners` + `thresholdRequired` annotation surface with synchronous in-process aggregator. Vectors at `carvetrace-verify-python/tests/fixtures/multi-party-vectors.json`. | §3.1, §3.3, §3.4, §6.1, §6.2 | Additive multi-party block when opted in; CTP patched 1.0.2 → 1.1.0. NONE-mode events remain byte-identical. |
| 2026-05-10 | 09.14 | design-decision | External time anchoring: `external.time-anchor` lifecycle event with RFC 3161 token + chain-head digest + TSA identity + HLC, TSA configuration surface with default DigiCert + FreeTSA + customer-TSA endpoints, opt-in cadence-driven scheduler with non-blocking TSA-failure handling, event-level verification with attribution `external_time_anchor_invalid`, bundled-roots + custom + JVM-fallback trust model, `carvetrace anchor` CLI commands trigger / status / verify. Vectors at `carvetrace-verify-python/tests/fixtures/anchor-vectors.json`; full RFC 3161 verification gated to Java + Python in v0.1.0. | §3.7, §3.8, §7.4 | Additive lifecycle event type; CTP patched 1.1.0 → 1.1.1 (new §7 anchor verification step). Chains without anchoring remain byte-identical. |
| 2026-05-10 | 09.15 | design-decision | Enumeration-based proofs of non-existence: walk-and-filter prover model (design-decision, cryptographic non-membership deferred to v0.2.0); five-primitive predicate language `SchemaHashMatches` / `IntendedAfterContains` / `SignedBy` / `PayloadContainsPattern` + `And` / `Or`; `NonExistenceProver.prove(Path, Iterable<CarveEvent>, long, long, NonExistencePredicate)` API; range-coverage check throws on out-of-range queries; `carvetrace non-existence verify` CLI with `key=<hex>` AND/OR DSL. Implemented in `io.carvetrace.verify.nonexistence` (Apache 2.0) + `io.carvetrace.cli.nonexistence` (proprietary). | §7.8 | None — verifier-side, no wire change. |
| 2026-05-10 | 09.16 | design-decision | Hardware-backed key management via PKCS#11: opt-in `Pkcs11EventSigner` in `carvetrace-sdk-java-core` whose signature bytes are byte-identical to the software signer (design-decision, verifiers unchanged → D-CC unaffected); shared YAML configuration shape across Witness / Store / Spring starter with PIN sourced from env var; on-HSM key generation via JCA `KeyPairGenerator.getInstance("EC", provider)`; validated targets AWS CloudHSM + Google Cloud HSM + Azure Dedicated HSM + SoftHSM2, on-prem HSMs architecturally supported but unvalidated; public `EventSigner` API unchanged; SoftHSM2-gated tests via `@EnabledIfSoftHsmAvailable`. | §3.6, §6.1, §6.5 | None — signature bytes are byte-identical to the software path. |
| 2026-05-10 | 09.12 v2 | design-decision | Post-09.06.5 implementation decisions consolidation: cross-reference entry collecting design-decision (aggregation runtime), design-decision (query index), design-decision (mTLS), design-decision (annotation runtime), design-decision (multi-party signing), design-decision (external time anchoring), design-decision (proof of non-existence), design-decision (PKCS#11 hardware keys) as the v0.1.0 commercial-layer architecture. Strategic positioning locked: S1 / S5 / S20 / S21 / S22. §13.7, §13.9, §13.10 removed (shipped); §13.1 reframed to v0.2.0 commitment; §13.12 (privacy) and §13.13 (anomaly detection) added. | Appendix D; §13 cleanup; STRATEGY_DECISIONS S1, S5, S20, S21, S22. | None. |
| 2026-05-09 | 09.17 | design-decision, D-WASM | Evidence summary presentation layer: `EvidenceSummary` parallel projection of `VerificationReport` for non-developer audiences; six-section content surface — header / chain of custody / cryptographic checks / event manifest / trust model / verifier footer; evidence-grade visual discipline; browser verifier renders the HTML inline post-verification with `window.print()` Download-PDF button; `carvetrace evidence-package` CLI for multi-file ZIP bundling; custodian signing leverages design-decision's `Pkcs11EventSigner` when `--pkcs11-*` flags are set, software key path otherwise; license boundary — single-file summary in open layer, multi-file bundling in proprietary `carvetrace-cli`; PDF rendering via `com.openhtmltopdf:openhtmltopdf-pdfbox`; golden-file HTML tests + PDFBox structural-validity tests. D-WASM-1/2/3/4 closes F-15 by porting design-decision multi-party preimage and design-decision anchor codec to Rust/WASM (full RFC 3161 in WASM deferred). | §7.4, §7.9, §7.3 | Presentation-layer only. CTP bumped 1.1.1 → 1.1.2 to reference the evidence summary as a legitimate verifier output mode (verification procedure bytes unchanged). |
| 2026-05-10 | 09.05 (Witness) + 09.07.3 (SDK) | design-decision | Resilience patterns. Witness-side (design-decision–design-decision): Resilience4j retry + per-attempt timeout around `EventSource.start` Kafka/CDC poll and `ProofWriter.write` S3/filesystem write; circuit breaker not used at the witness boundary in v0.1.0; optional `resilience:` YAML config block; `WitnessMetrics` SPI with five operational counters; decorator placement in `witness-core`. SDK-side closure (design-decision deferred at 09.05; closed at 09.07.3 under design-decision–design-decision as no-op): SDK does not ship a gRPC client in v0.1.0. Forward-compatible kit ships under `io.carvetrace.sdk.pro.resilience` (`DefaultGrpcResilienceConfig`, `RetryableSinkClassifier` with conservative don't-retry-unknown default per the design decision, `ResilientEventSink` decorator); `CarveTraceMetrics` gains `recordSinkRetry` / `recordSinkTimeout` / `recordSinkCircuitBreakerTransition`. Closes F-13. | §1, §6.2 | None. |
| 2026-05-10 | 09.07.4 | design-decision | `carvetrace-cli` distribution channels: container-embedded (Channel 1), standalone signed jar in delivery package (Channel 2), customer-internal Maven (Channel 3) per the design decision; per-customer-profile selection matrix; GPG verification documented as prerequisite. Closes M2. | §10.2.1, §10.3 | None. |
| 2026-05-09 | 09.07.1.1 | design-decision.1c, design-decision.2c, design-decision.4c, design-decision.5c | F-16 closure (lifecycle-event emission wiring inside the existing design-decision surface). `CarveTraceRuntime.emitLifecycle(...)` + `CarveTraceAnnotationRegistrar` emit `producer.registered` once per producer-id (design-decision.1c); `ConsumerDispatcher.halted` + composed registrar reporter emit `consumer.error` AND halt the dispatcher on first handler exception (design-decision.2c); `CarveTraceRuntime.shutdown()` / `AutoCloseable` + Spring `CarveTraceRuntimeShutdownLifecycle` (`SmartLifecycle` + `DisposableBean`) emit `producer.suspended` per registered producer-id on graceful shutdown (design-decision.4c); §6.2 prose verified accurate post-fix (design-decision.5c). Five `@Disabled` integration tests in `carvetrace-sdk-java-pro-spring-boot-starter` re-enabled and pass green. | §6.2 | None — wiring fix inside an existing surface. |
| 2026-05-10 | 09.07.1.2 | design-decision–design-decision | F-17 closure (production wire-up of design-decision external time anchoring on the Store side). `CarveTraceNodeServer.start(...)` constructs a `DefaultStoreChainHeadProvider`, an `HttpStoreTsaClient` posting RFC 3161 `TimeStampReq` to the configured TSA, and a `DefaultStoreAnchorEmitter` that builds the anchor payload via `ExternalTimeAnchorCodec.encode(...)` and appends it through the new `ProducerContext.writeLifecycleEvent(payload, schemaHash)` API. `CarveTraceNodeServerConfig.Builder` defaults `timeAnchoring` to enabled with FreeTSA primary + DigiCert fallback at 24h cadence. Operator-facing stderr notice fires under bundled defaults. `MockTsaServer` in tests via BC TSP behind JDK `HttpServer` on 127.0.0.1. Phase 9 broader-codec re-audit surfaces F-18 (`AggregationPartialCodec` lacks production caller). | §3.8, §9.5 | None — anchors continue to be ordinary chain leaves with the existing schema hash; cross-impl conformance vectors remain green. |
| 2026-05-10 | 09.07.1.3 | design-decision, design-decision | F-18 closure (production wire-up of `aggregation.partial` lifecycle emission on the SDK side). `AggregationProducerProcessor` fires the new `PartialAggregationEmitter` SPI after every persisted checkpoint and once per replay during `recover()`. Default `DefaultPartialAggregationEmitter` routes through `CarveTraceRuntime.emitLifecycle(...)` (same seam as design-decision.1c). design-decision — checkpoint-then-emit (emit failures log/meter and continue; checkpoint is durable source of truth). design-decision — replay byte-determinism (a restart that re-emits via `recover()` produces a byte-identical `AggregationPartial` proto payload, anchored on `PartialState.foldedInputHashes()` accessor). On-disk RocksDB checkpoint format unchanged at format version 1. `AggregationProducerProcessor.Builder.partialEmitter(...)` defaults to `noop()` for backward compat. Four new tests in `AggregationPartialEmissionTest`; existing 153 SDK pro tests stay green. Phase 6 broader-codec re-audit confirmed every lifecycle codec in `carvetrace-protocol` now has at least one production caller. | §6.2 | None — no on-disk format change, no wire-format change to existing events, no cross-impl harness fixture refresh required. |
| 2026-05-11 | 09.07.6 | F-19 closure (Witness-side anchor scaffolding deletion) | Witness-side design-decision anchor scaffolding shipped in 09.14 Phase 4 (`AnchorEmitter`, `ChainHeadProvider`, `TsaClient`, `HttpTsaClient`, `TimeAnchorScheduler`, `TimeAnchoringConfig` under `io.carvetrace.witness.core.anchor`) had no production implementations and was never wired into `WitnessServerApplication.run(...)`. Inspection established that wiring is structurally blocked at the v0.1.0 CTP file format (no per-leaf `schema_hash` field on the witness path → anchor leaves cannot be discovered by `CtpVerifier` / `Rfc3161AnchorVerifier`). Per the "wire it or delete it" rule, the witness-side scaffolding was deleted; v0.1.0 anchoring ships only on the Store side where it is end-to-end verifiable. §2 narrative updated to "periodic anchor scheduler in Store" (was "in Witness and Store"). Re-introduction scheduled with a witness CTP format bump (post-MVP, customer-driven). | §2 | None. Store-side anchoring untouched. |
| 2026-05-11 | 08.05 | design-decision RESOLVED | design-decision documentation closure. The original design-decision carry-over (Apache `carvetrace-sdk-java-core` / `carvetrace-cli` depending on commercial `io.carvetrace:store-server` at compile time) was already structurally closed by 07.06 (SDK split — `EventProducer` moved to `carvetrace-sdk-java-pro`; `carvetrace-sdk-java-core` has zero `io.carvetrace.store.*` imports) and 09.03 (`carvetrace-cli` flipped to proprietary commercial per `STRATEGY_DECISIONS.md` §S6, making the CLI's continued direct dependency on `io.carvetrace:store-server` commercial → commercial). 08.05 only updates `SPEC_DECISIONS.md` design-decision from open to RESOLVED. No `ProducerContext` interface extracted to `carvetrace-protocol` (the original design-decision plan): post-07.06 there is no Apache 2.0 caller; design-decision / PO.03 already narrowed `ProducerContext.segments()`'s return type to the new `SegmentDirectory` PUBLIC interface. design-decision-FINDING-1 already RESOLVED at PO.03 / design-decision. | (none — bookkeeping only) | None. |

**Tagging deferral.** This document is the v3.0 baseline + post-v3.0 in-place
absorption. The git tag for v3.0 is gated on the 09.07 alignment audit closure
plus the additional validation gate items per existing methodology and is cut by a
later operation. Customer-visible spec stays at v3.0 — wire-format compatibility is
unchanged across the post-v3.0 additions tabulated above (cross-impl harness 28/28
three-way agreement is the executable proof).

**Per-prompt evidence pointers.** `docs/SPEC_DECISIONS.md` (design-decision–design-decision, D-CC, D-WASM,
design-decision), per-repo git history, `carvetrace-verify-python/findings.md` closure log.


---

**End of specification.**
