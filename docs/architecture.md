# CarveTrace — Architecture Overview

**Status:** v0 GA-candidate. **Pivot:** from "distributed event platform" (Carvetrace v3.0) to
"cryptographic evidence engine for regulated event logging" (CarveTrace v3.1).

## The three operational modes

CarveTrace v0 ships with three explicit operational modes, each optimised for a different
customer pattern :

### 1. Live embedded mode

The application annotates its own producer methods with `@CarveProducer` and consumer methods
with `@CarveConsumer`. The CarveTrace SDK (via the Spring Boot Starter's
`CarveBeanPostProcessor`) intercepts every method invocation, signs the payload, and chains
the event in-process before returning to the caller.

```
@CarveProducer
public void recordPayment(byte[] payload) {  /* SDK signs + chains in-process */ }
```

**Best for:** greenfield apps + apps where the dev team owns the producer code.

### 2. Bridge mode

A long-running consumer reads events from an existing (untrusted) pipeline (Kafka topic, JDBC
CDC stream) via an `EventSource` adapter, signs + chains each record, and forwards to an
`EventSink`. The original producer does **not** need to be modified.

```java
EventSource kafka = new KafkaEventSource(bootstrap, group, topic);
EventSink sink = new FilesystemCarvePackagerWriter(dataDir);
try (CarveBridge bridge = new CarveBridge(kafka, sink, producer)) {
    bridge.start();
    // ... runs on virtual thread, drains source ...
}
```

**Best for:** retrofitting evidence-grade logging onto existing Kafka/Postgres CDC streams.

### 3. Batch migration mode

One-shot enumeration of legacy data via `EventSource.iterator()`, producing a chained `.ctp`
archive.

```java
EventSource csv = ... ;
CarveMigrator m = new CarveMigrator(csv, producer);
CarveMigrator.MigrationResult result = m.run();
```

**Best for:** onboarding historical data ahead of live-mode or bridge-mode for new events.

## Module layout

| Module | Purpose | License |
|---|---|---|
| `carvetrace-protocol` | Canonical event encoding, hash preimage, codecs, AI/Article-12 schemas | Apache 2.0 |
| `carvetrace-sdk-java-core` | Public SPI : `EventSource`, `EventSink`, `ChainHeadStore`, `ProducerContext`, `@PII`, `Pseudonymizer`, `@CarveOversight` | Apache 2.0 |
| `carvetrace-sdk-java-pro` | Production runtime : `EventProducer`, `CarveSession`, `CarveRetention`, `CarveBridge`, `CarveMigrator`, `CarvePackager`, `OversightEmitter`, `PiiWalker` | Proprietary |
| `carvetrace-sdk-spring-boot-starter` | Spring Boot 3.x auto-config for the runtime | Proprietary |
| `carvetrace-verify` | Java reference verifier (.ctp + back-compat .ctp) | Apache 2.0 |
| `carvetrace-verify-python` | Python cross-impl verifier + harness driver | Apache 2.0 |
| `carvetrace-cli` | Operator CLI : `retention apply`, `evidence`, `key`, lifecycle | Apache 2.0 |
| `carvetrace-sdk-adapter-kafka` | `KafkaEventSource` (live mode) | Apache 2.0 |
| `carvetrace-sdk-adapter-jdbc` | `JdbcEventSource` (batch) + `JdbcChainHeadStore` | Apache 2.0 |
| `carvetrace-sdk-adapter-s3` | `S3EventSink` (awssdk v2) — archival output | Apache 2.0 |
| `carvetrace-sdk-adapter-file` | `FilesystemCarvePackagerWriter` + `FileChainHeadStore` | Apache 2.0 |
| `carvetrace-sdk-adapter-rocksdb` | `RocksDbChainHeadStore` + `RocksDbProducerContext` (default backend) | Apache 2.0 |
| `carvetrace-samples` | 3 working sample apps : Spring Boot Kafka, Bridge Kafka, Batch Migration | Apache 2.0 |

## Framework coverage (EU AI Act + RGPD Article 12, NIST AI RMF, ISO/IEC 42001)

| Article | Schema / Runtime | Coverage |
|---|---|---|
| 12.1 (logs of operation) | `CarveEvent` envelope (signature + HLC + chain) | ~95% |
| 12.2(a) process + outcome | `AiInferenceEvent` + `CarveSession` | ~90% |
| 12.2(c) input + pseudonymization | `@PII` + `Pseudonymizer` + `PiiAwareWrite` | ~90% |
| 12.2(d) human oversight | `HumanOversightEvent` + `@CarveOversight` + `OversightEmitter` | ~90% |
| 12.3 retention | `RetentionEvent` + `CarveRetention` + `RetentionPolicy.fromYaml` | ~85% |

## Cross-impl harness

The 28-fixture cross-implementation harness verifies that the Java, Python, and WASM
verifiers produce **byte-identical** canonical preimage and **identical** verify verdicts on
the corpus fixtures. The CarveTrace pivot does not modify any preimage encoding rule, so the
v3.0 fixtures pass v3.1 verifiers byte-for-byte.

## Cryptographic primitives

- **Hash:** SHA-256 over the §3.3 canonical preimage (parent_hash || hlc || schema_hash ||
  producer_key_fingerprint || intended_after_concat || payload_len || payload)
- **Signature:** ECDSA P-256 (secp256r1)
- **Key fingerprint:** SHA-256 of DER `SubjectPublicKeyInfo`
- **HLC:** Hybrid Logical Clock, monotonically increasing per producer
- **Multi-party signing:**  `NONE` (single signer, default), `REQUIRED_ALL`, `THRESHOLD`

## Test invariants

- 625+ tests across all modules and languages
- 11/11 Java conformance tests GREEN on cross-impl reference vectors
- Cross-impl harness 28/28 byte-identical preserved by construction
- 16-thread concurrency tests pass on every `ChainHeadStore` impl (File, JDBC, RocksDB)

## Sidecar architecture (alternative to SDK in-process integration)

The three operational modes above all assume the customer can integrate the Spring Boot
SDK (in-process annotations) or run a long-running bridge consumer alongside their app.

For systems where SDK integration is not feasible (legacy black-box vendor systems,
hard real-time systems where in-process annotation overhead is unacceptable, multi-tenant
shared infrastructure where the customer doesn't control the runtime), a **sidecar
pattern** can be implemented externally :

- The customer writes events to an append-only log (file, message queue, RocksDB).
- A sidecar process (CarveTrace consumer) reads the log, signs + chains each event
  into a CarveTrace producer chain.
- The sidecar's signature attests "this event was observed by CarveTrace at this HLC".

This is the pattern used by the VeritasChain Protocol's `VCP-RTA` reference (trading
sidecars that observe cTrader / MT5 message buses without modifying the trading
platform). CarveTrace does not ship a sidecar in v0.3 — the SDK in-process path covers
the targeted use case (Spring Boot apps + bridge mode for Kafka/JDBC CDC). The sidecar
pattern is **architecturally supported** : the public producer API (`ProducerContext`)
is the integration boundary, and any external process holding a producer's signing key
can sign events. Operators with legacy-system constraints can implement it externally
and contribute the implementation back if useful.

## Algorithm-agility (VCP.ALIGNMENT Axis 7)

The `Attestation.signature_algorithm` proto field is the post-quantum migration seam.
Today : `"ECDSA-P256-SHA256"`. Future : `"DILITHIUM3-SHAKE256"`,
`"FALCON-512-SHAKE256"`. A verifier upgrade ships BEFORE producers sign with the new
algorithm ; unknown algorithm identifiers are rejected outright (the verifier never
silently downgrades to a known algorithm).

Empty string still means today's default (back-compat with pre-Axis-7 attestations
shipped before VCP.ALIGNMENT) ; explicit `"ECDSA-P256-SHA256"` is the new default for
attestations created from v0.3 onwards.

## OpenTimestamps optional anchor (VCP.ALIGNMENT Axis 4)

In addition to the RFC 3161 TSA anchors (mandatory today, used by every signed
report), CarveTrace optionally supports **OpenTimestamps** — a decentralised
timestamping protocol that anchors evidence in the Bitcoin blockchain. Enable via :

```yaml
carvetrace:
  tsa:
    opentimestamps:
      enabled: true
```

OpenTimestamps proofs take ~6 hours to fully confirm (BTC block depth) ; the customer-
side process is async (request a partial proof immediately, upgrade to a full proof
later). Use OpenTimestamps in addition to RFC 3161 when an operator wants
defence-in-depth across two timestamping authorities of fundamentally different trust
models (centralised eIDAS TSP vs decentralised PoW).

CarveTrace does NOT replace RFC 3161 with OpenTimestamps — RFC 3161 is more mature,
better supported by qualified eIDAS TSPs CarveTrace targets, and verifiable offline
without network access.

## See also

- `carvetrace-protocol/docs/ai-events.md` — Article 12 schema reference
- `carvetrace-sdk-java-core/docs/oversight.md` — `@CarveOversight` runtime
- `carvetrace/docs/maven-central-staging-runbook.md` — operator deploy runbook
- `what-carvetrace-proves.md` — three-layer terminology + named threat model
