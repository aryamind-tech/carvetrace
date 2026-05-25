# CarveTrace SDK Feature Matrix

**Status :** v0.1.2. Shipping reference for what's in each module + which features
are open-source vs commercial.

## Modules — Apache 2.0 (open source)

| Module | Description |
|---|---|
| `carvetrace-protocol` | Protocol definitions, canonical preimage encoding, `HashComputer`, proto schemas (event types, lifecycle, `CarveReport`, `Attestation`, `SpotlightProof`). |
| `carvetrace-sdk-java-core` | Public SDK API : `ProducerContext` interface, `EventSigner`, PII pseudonymization (`Pseudonymizer`, `HmacPseudonymizer`, `JcaPseudonymKeyStore`, `EnvPseudonymKeyStore`), annotations, basic primitives. |
| `carvetrace-sdk-adapter-rocksdb` | RocksDB primary storage : `RocksDbProducerContext`, `RocksDbChainHeadStore`, `CarveEventEnvelopeCodec`. The default chain backend. |
| `carvetrace-sdk-adapter-kafka` | Kafka event source for bridge mode (`KafkaEventSource`). |
| `carvetrace-sdk-adapter-jdbc` | JDBC event source for batch migration (`JdbcEventSource`, `JdbcChainHeadStore`). |
| `carvetrace-sdk-adapter-s3` | S3 event sink for raw signed events (`S3EventSink`). |
| `carvetrace-sdk-adapter-file` | Filesystem event sink + chain head store. |
| `carvetrace-verify` | Java offline verifier : `CtpFileReader`, `CtpVerifier`, Merkle primitives, evidence-summary HTML/PDF renderers, v0.1.1 `CanonicalReport` + `Attestation` builder/signer/verifier, v0.1.1 spotlight builder/verifier, RFC 3161 TSA client + anchor service + verifier, multi-format report renderers (HTML/PDF/MD/JSON). |
| `carvetrace-verify-python` | Python cross-implementation verifier : .ctp file parsing, canonical preimage hashing, Merkle, signature verification, v0.1.2 multi-format report envelope verification (HTML/MD/JSON ; PDF via optional pypdf). |
| `carvetrace-cli` | Operator CLI : `carvetrace chain-audit-report`, `carvetrace coverage-report`, `carvetrace decision-audit-report`, `carvetrace prove-event`, `carvetrace verify`, `carvetrace retention`, `carvetrace anchor`, etc. |
| `carvetrace-samples/sample-spring-boot-kafka` | Quickstart Spring Boot sample. |
| `carvetrace-samples/sample-batch-migration` | Batch migration sample. |
| `carvetrace-samples/sample-bridge-kafka` | Bridge-mode sample. |
| `carvetrace-samples/sample-ai-inference` | EU AI Act Article 12 demo with `@CarveOutboxProducer`. |

## Modules — proprietary commercial

| Module | Description |
|---|---|
| `carvetrace-sdk-java-pro` | Production runtime : `CarveRuntime`, `EventProducer` fluent builder, bridge-mode runtime (`CarveBridge`), batch migrator (`CarveMigrator`), `CarvePackager` for `.ctp` rotation, multi-party signing, oversight emitter, compound events, causal context propagation, resilience (`ResilientEventSink`), aggregation (`CarveAggregationProducer`). |
| `carvetrace-sdk-spring-boot-starter` | Spring Boot integration : `@CarveProducer` aspect, `@CarveOutboxProducer` aspect (v0.1.1), `OutboxScheduler` + JPA entity (v0.1.1), `CarveTsaAutoConfiguration` for periodic TSA anchoring (v0.1.1), `CarveAutoConfiguration` for the full runtime + lifecycle. |

## Features by tier

| Feature | Open source (Apache 2.0) | Pro (commercial) |
|---|---|---|
| Event signing primitives (`EventSigner`, `HashComputer`) | ✓ | ✓ |
| Canonical preimage encoding | ✓ | ✓ |
| `ProducerContext` interface + RocksDB impl | ✓ | ✓ |
| RocksDB envelope persistence (Issue 12.1 fix in v0.1.1) | ✓ | ✓ |
| Reading + iterating chains via `RocksDbCarveDataReader` | ✓ | ✓ |
| Java offline verifier (`CtpVerifier`) | ✓ | ✓ |
| Python offline verifier — `.ctp` chain | ✓ | ✓ |
| Python offline verifier — multi-format reports (v0.1.2) | ✓ | ✓ |
| `.ctp` portable wire format | ✓ | ✓ |
| Multi-format reports (HTML/PDF/MD/JSON) with embedded attestation (v0.1.1) | ✓ | ✓ |
| Spotlight single-event proofs (v0.1.1) | ✓ | ✓ |
| `carvetrace verify` unified CLI (v0.1.1) | ✓ | ✓ |
| `carvetrace chain-audit-report` periodic audit CLI (v0.1.1) | ✓ | ✓ |
| `carvetrace prove-event` CLI (v0.1.1) | ✓ | ✓ |
| Article 12 mapping in reports | ✓ | ✓ |
| TSA RFC 3161 client + anchor verifier (with trust-store pinning, v0.1.2) | ✓ | ✓ |
| PII pseudonymization (`Pseudonymizer` + `@PII`) | ✓ | ✓ |
| `EventSink` interface + S3/file sinks | ✓ | ✓ |
| `EventSource` interface + Kafka/JDBC sources | ✓ | ✓ |
| **`@CarveProducer` annotation runtime** | — | ✓ |
| **`@CarveOutboxProducer` annotation + outbox stack (v0.1.1)** | — | ✓ |
| **TSA anchor scheduler (Spring Boot, v0.1.1)** | — | ✓ |
| **`EventProducer` fluent builder runtime** | — | ✓ |
| **Bridge mode (`CarveBridge`)** | — | ✓ |
| **Batch migrator (`CarveMigrator`)** | — | ✓ |
| **`CarvePackager` rotation + .ctp packaging** | — | ✓ |
| **Multi-party signing (`MultiPartyProducerInvoker`)** | — | ✓ |
| **Oversight emitter (`OversightEmitter`)** | — | ✓ |
| **Aggregation (`CarveAggregationProducer`)** | — | ✓ |
| **Causal context propagation (`CausalContext`)** | — | ✓ |
| **Spring Boot auto-configuration** | — | ✓ |
| **Resilience wrappers (`ResilientEventSink`, retry/circuit breaker)** | — | ✓ |
| Premium compliance schemas (industry-specific) | — | Future (v1.0+) |
| WASM verifier | — | Roadmap |

## Licensing notes

- The open-source modules are Apache 2.0 — operators can redistribute, modify, and
  embed them in commercial products without commercial licensing.
- The proprietary modules (`carvetrace-sdk-java-pro`, `carvetrace-sdk-spring-boot-starter`)
  ship under a commercial license — see the LICENSE file at each module root.
- The `carvetrace verify` CLI tool is Apache 2.0 — auditors and customers receiving
  signed reports can run it freely without a commercial license.
- The `.ctp` wire format and `CanonicalReport` proto schema are stable contracts —
  any conforming verifier (Java, Python, future WASM) can validate artefacts produced
  by either tier.

## Pricing + sales

Detailed commercial pricing for `carvetrace-sdk-java-pro` and the Spring Boot
starter is set per deployment scale. Contact sales for evaluation / production
licensing terms.
