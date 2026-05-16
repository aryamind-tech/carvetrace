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

## EU AI Act / RGPD Article 12 coverage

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

## See also

- `carvetrace-protocol/docs/ai-events.md` — Article 12 schema reference
- `carvetrace-sdk-java-core/docs/oversight.md` — `@CarveOversight` runtime
- `carvetrace/docs/maven-central-staging-runbook.md` — operator deploy runbook
