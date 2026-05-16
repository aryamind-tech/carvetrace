# CarveTrace Protocol Reference (Language-Agnostic)

**Status :** v0.1.2. Authoritative wire-format reference. Independent of any specific
implementation language — a Go, Rust, Python, or C++ developer can implement a
conforming verifier from this document alone.

## 1. Conventions

- All multi-byte integers are **big-endian** unless otherwise noted.
- `||` denotes byte concatenation.
- All hashes are **SHA-256** (32 bytes).
- All signatures are **ECDSA P-256 / SHA-256** (DER-encoded ASN.1, variable length).
- Producer keys are **EC P-256** (X.509 SubjectPublicKeyInfo DER).

## 2. Event canonical preimage

Every event has a **canonical preimage** — the byte sequence that is hashed to
produce the event's `event_hash`. The preimage layout is :

```
offset  size       field                       description
------  ----       -------------------------   ---------------------------------------------
   0    32         parent_hash                 raw bytes of the predecessor's event_hash
                                               (or 32 zero bytes for the chain genesis)
  32     8         hlc                         signed int64, big-endian (Hybrid Logical Clock)
  40    32         schema_hash                 SHA-256 of the schema descriptor (or zero bytes
                                               when no schema is declared)
  72    32         producer_key_fingerprint    SHA-256 of the producer's DER X.509 SPKI
 104     4         intended_after_byte_len     uint32 big-endian = N × 32 (N = list size)
 108   N × 32      intended_after              concatenated 32-byte event_hashes, in order
108+N×32  4        payload_byte_len            uint32 big-endian = M (payload length in bytes)
112+N×32  M        payload                     raw payload bytes
```

Total preimage length = `112 + N × 32 + M` bytes.

The event_hash is then :

```
event_hash = SHA-256(preimage)
```

Notes :

- `parent_hash` for the genesis event is **32 zero bytes** (`0x00 ×32`).
- `schema_hash` for an event with no schema is **32 zero bytes** (`0x00 ×32`).
- `intended_after` enables causal ordering — verifiers MAY reject events whose listed
  predecessors aren't visible in the chain.
- The producer's ECDSA signature is computed over the SAME preimage bytes but is NOT
  itself part of the preimage (chicken-and-egg).

### Worked example

A genesis event with `hlc = 0x000000018F2C5A00`, no schema, fingerprint =
`0xAB×32`, no intendedAfter, payload = `"hello"` (5 bytes UTF-8) :

```
parent_hash             : 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
                          00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
hlc                     : 00 00 00 01 8F 2C 5A 00
schema_hash             : 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
                          00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
producer_key_fingerprint: AB AB AB AB AB AB AB AB AB AB AB AB AB AB AB AB
                          AB AB AB AB AB AB AB AB AB AB AB AB AB AB AB AB
intended_after_byte_len : 00 00 00 00
intended_after          : (empty)
payload_byte_len        : 00 00 00 05
payload                 : 68 65 6C 6C 6F        ("hello")

Total preimage          = 117 bytes
event_hash              = SHA-256(preimage)    (32 bytes, value depends on the actual fingerprint)
```

## 3. Event signature

The producer signs the SAME preimage bytes with their EC P-256 private key :

```
signature = ECDSA_P256_SHA256_sign(producer_private_key, preimage)
```

The signature is DER-encoded ASN.1 (typically 70-72 bytes for P-256). Verifiers
recompute the preimage, then check the signature against the producer's
`SubjectPublicKeyInfo` DER form via standard ECDSA verification.

## 4. Merkle tree (chain root)

A segment of N consecutive events with leaf hashes `L[0], L[1], ..., L[N-1]`
(each `L[i] = SHA-256(payload_i)` per the leaf-hash convention used by
`CarvePackager` / `EventChainBuilder.leafHashFor`) produces a Merkle root :

- For N = 1 : `root = L[0]`.
- For N > 1 : pair adjacent leaves left-to-right ; if a level has an odd number of
  nodes, the LAST node is paired with itself (the "duplicate-last" rule). Each parent
  is `SHA-256(left || right)`. Repeat until one node remains.

The chain root is the top-level Merkle root over the segment.

## 5. Merkle inclusion proof (sibling-only, used by spotlight)

To prove that leaf `L[i]` belongs to a tree with root `R` :

1. The proof is a sequence of 32-byte sibling hashes from leaf level upward.
2. Verifier walks from `current = L[i]` :
   - If `i & 1 == 0` (even index, leaf is the LEFT child) : `current = SHA-256(current || sibling)`.
   - If `i & 1 == 1` (odd index, leaf is the RIGHT child) : `current = SHA-256(sibling || current)`.
   - Then `i = i >> 1` and continue with the next sibling.
3. After consuming all siblings, `current` should equal `R`.

The wire format used by spotlight proofs concatenates the sibling hashes back-to-back
(`32 × steps` bytes total). No position bytes are needed because parity is recovered
from the leaf index.

## 6. `.ctp` file format (witness proof envelope)

The `.ctp` file layout (from `CTP_SPECIFICATION.md` §3) :

```
[magic 4 bytes]    Either "CTP1" (0x4F 0x57 0x50 0x31, current writer) or "CTP1"
                   (0x43 0x54 0x50 0x31, accepted by v0.1.2+ readers for forward-compat)
[CBOR header]      Canonical CBOR (RFC 8949 §4.2.1) map with these keys :
                     v   = 1                              (uint, schema version)
                     len = <payload length in bytes>      (uint, big-endian when serialized)
                     alg = "SHA256"                       (text)
                     h   = SHA-256(payload)               (bytes, exactly 32 bytes)
                     ct  = "application/carvetrace.witness.v1"  (text, content type)
                     enc = "identity"                     (text, payload encoding ; v1 supports
                                                          identity only)
[protobuf payload] An CtpWitnessProof message (proto3 wire format), exactly `len` bytes.
```

The `CtpWitnessProof` message contains the chain segment metadata (event count,
from_hash, to_hash, the Merkle anchors + sibling paths, the producer identity, and
the producer's ECDSA signature over the message bytes excluding the `proof_signature`
field).

## 7. CanonicalReport (v0.1.1+ signed report payload)

The CanonicalReport proto (defined in `carve_report.proto`, package
`com.carvetrace.proto.report`) :

```
schema_version          string         = "carvetrace.report.v1"
generated_at_hlc        int64
verdict                 enum           VERDICT_UNSPECIFIED | VERIFIED |
                                       PASSED_WITH_GAPS | TAMPERING_DETECTED
carve_data_source       string
external_source         string
source_type             string
period_from_hlc         int64
period_to_hlc           int64
events_count            uint64
source_rows_count       uint64
matched_count           uint64
anomalies               repeated Anomaly
article_12_mapping      Article12Coverage
methodology             Methodology
chain_root              bytes (32)
producer_key_fingerprint bytes (32)
tsa_anchors             repeated TsaAnchor
```

For canonical signing, the report MUST be serialized via **proto3 deterministic
encoding** (sorted-tag wire output, sorted-key map encoding). The standard
protobuf-java `CodedOutputStream.useDeterministicSerialization()` produces this ;
other languages have equivalents.

## 8. Attestation (signature over a CanonicalReport)

The Attestation proto carries the producer's ECDSA seal over the CanonicalReport :

```
canonical_hash             bytes (32) = SHA-256(deterministic-proto(CanonicalReport))
signature                  bytes      = ECDSA_P256_SHA256(signed_payload)
producer_key_fingerprint   bytes (32) = SHA-256(producer's SPKI DER)
attestation_hlc            int64
```

The `signed_payload` is exactly :

```
signed_payload = canonical_hash       (32 bytes)
              || chain_root            (32 bytes — from the CanonicalReport)
              || hlc                   (8 bytes, big-endian int64 = generated_at_hlc)

Total = 72 bytes
```

A verifier given a CanonicalReport + Attestation + producer public key MUST :

1. Recompute `canonical_hash` = SHA-256 of the deterministic-proto encoding of the
   CanonicalReport.
2. Compare to `attestation.canonical_hash` — must equal exactly.
3. Recompute `producer_key_fingerprint` = SHA-256 of the supplied public key's SPKI
   DER. Compare to `attestation.producer_key_fingerprint` — must equal exactly.
4. Reconstruct `signed_payload` per the layout above.
5. Verify the ECDSA P-256 signature over `signed_payload` under the supplied
   public key.

If all four checks pass, the attestation is VALID.

## 9. Attestation envelope (multi-format embedding)

The 4 rendered surfaces (HTML / PDF / Markdown / JSON) all embed a JSON envelope :

```json
{
  "schema":           "carvetrace.attestation-envelope.v1",
  "canonical_report": "<base64 of deterministic-proto bytes of the CanonicalReport>",
  "attestation":      "<base64 of the Attestation proto bytes>"
}
```

Per-format embedding :

- **HTML** : a `<script type="application/x-carvetrace-attestation+json">` tag in the
  document head. Verifier extracts the script's text content.
- **PDF** : a PDF embedded file named `carvetrace-attestation.json`. Verifier extracts
  via the document's `/Names` → `/EmbeddedFiles` name tree.
- **Markdown** : a fenced section delimited by `[CARVETRACE-ATTESTATION-BEGIN]` and
  `[CARVETRACE-ATTESTATION-END]` lines. Verifier extracts the JSON between them.
- **JSON** : the envelope is base64'd into a `_attestation_envelope_b64` field at the
  top level of the report JSON. Verifier extracts via the JSON key.

Once extracted, the envelope JSON is parsed, the two base64-encoded blobs are decoded
to proto bytes, and the Attestation flow from §8 runs against the recovered
CanonicalReport + Attestation.

## 10. SpotlightProof (single-event proof)

A SpotlightProof binds one specific event to a chain root + Merkle inclusion proof :

```
schema_version              string         = "carvetrace.spotlight.v1"
generated_at_hlc            int64
carve_data_source           string
tx_id                       string
tx_id_field                 string
event_payload               bytes
event_hash                  bytes (32)
parent_hash                 bytes (32)
event_hlc                   int64
event_signature             bytes
producer_key_fingerprint    bytes (32)
leaf_index                  uint64
merkle_path                 bytes        (concat of sibling 32-byte hashes — see §5)
total_leaves                uint64
chain_root                  bytes (32)
tsa_anchors                 repeated TsaAnchor
```

To verify a SpotlightProof :

1. Recompute the leaf hash : `leaf = SHA-256(event_payload)`.
2. Walk the Merkle inclusion proof per §5 with `leaf`, `leaf_index`, `merkle_path`.
3. The walked result must equal `chain_root`.

If both pass, the spotlight is VALID — the event is cryptographically proven to
belong to the chain whose root is `chain_root`.

## 11. TSA anchor (RFC 3161 timestamp)

Each TsaAnchor carries an RFC 3161 TimeStampToken DER over `SHA-256(chain_head)` :

```
anchor_time_hlc           int64
chain_head_at_anchor      bytes (32)
tsa_token_der             bytes        (RFC 3161 TimeStampToken in DER form ; CMS SignedData)
tsa_provider              string       (e.g. "DigiCert", "Sectigo")
```

Verification :

1. Parse `tsa_token_der` as RFC 3161 `TimeStampToken` (CMS SignedData).
2. Extract the `MessageImprint` from `TSTInfo` ; verify it equals
   `SHA-256(chain_head_at_anchor)` — i.e., the TSA timestamped this exact chain head.
3. Verify the CMS signature on the token using the cert embedded in the token (and,
   for strict mode, that the cert is in the operator's trust store).

The TSA's claimed timestamp lives in `TSTInfo.genTime` ; verifiers surface it for
audit reporting.

## 12. Cross-implementation invariants

The cross-impl harness pins these invariants across Java + Python (+ future WASM)
verifiers :

1. Identical event preimage bytes → identical SHA-256 event hash.
2. Identical Merkle leaf list → identical Merkle root.
3. A `.ctp` file produced by the canonical Java writer MUST verify successfully
   under the Python verifier with the same verdict.
4. A signed report produced by the canonical Java renderers MUST verify successfully
   under the Python verifier (multi-format coverage as of v0.1.2 : HTML / Markdown /
   JSON ; PDF requires the optional pypdf Python package).

## 13. Implementing a conforming verifier

A new-language verifier MUST :

1. Implement SHA-256 + ECDSA P-256 / SHA-256 verification.
2. Decode CBOR for the `.ctp` header (use a stdlib or well-tested library).
3. Decode proto3 wire format for `CtpWitnessProof`, `CanonicalReport`, `Attestation`,
   `SpotlightProof`, `TsaAnchor`. Either use a generated proto binding or hand-roll
   a wire-format scanner for the specific fields it needs.
4. Implement the Merkle root + sibling-path verification per §4 + §5.
5. For the report side : implement proto3 deterministic serialization for the
   recompute-canonical-hash step (see §7).
6. For TSA : optionally implement RFC 3161 token parsing + verification (CMS
   SignedData ; many languages have library support).

The Java reference implementation (`carvetrace-verify`) and the Python implementation
(`carvetrace-verify-python`) are both Apache 2.0 — read either as a worked example.

## See also

- `carvetrace_technical_spec_v3.1.md` — full architectural narrative
- `evidence-report-guide.md` — how reports are produced + verified
- `tsa-anchoring-guide.md` — RFC 3161 anchoring details
- The `.proto` files in `carvetrace-protocol/src/main/proto/` — authoritative schemas
