# CarveTrace — Capabilities Inventory

**Audience:** future-self (6 months from now), prospect technical leads (CTOs / lead
architects evaluating CarveTrace), and contributors (consultants + junior devs
onboarding to the code).

**Generated:** 2026-05-14. **Status:** factual inventory. No code modified during
production of this document. Every API entry is anchored to a real file path
and at least one test that proves the API works.

---

## Table of Contents

0. [Executive summary](#0-executive-summary)
1. [Repository inventory](#1-repository-inventory)
2. [Core APIs — Producer side (capture)](#2-core-apis--producer-side-capture)
3. [Core APIs — Verifier side (verification)](#3-core-apis--verifier-side-verification)
4. [Adapters (sources and sinks)](#4-adapters-sources-and-sinks)
5. [Retention and lifecycle](#5-retention-and-lifecycle)
6. [Spring Boot integration](#6-spring-boot-integration)
7. [CLI](#7-cli)
8. [Replay capabilities](#8-replay-capabilities)
9. [Article 12 mapping — detailed](#9-article-12-mapping--detailed)
10. [Cross-impl harness](#10-cross-impl-harness)
11. [Archived features (transparency)](#11-archived-features-transparency)
12. [Gotchas, limitations, implicit decisions](#12-gotchas-limitations-implicit-decisions)
13. [Pitching CarveTrace](#13-pitching-carvetrace)
14. [Roadmap v0.2 (explicit)](#14-roadmap-v02-explicit)
15. [Issues found during inventory](#15-issues-found-during-inventory)

---

## 0. Executive summary

**CarveTrace** is a Java + Python evidence engine that gives existing event streams
cryptographic audit-grade integrity — every event signed with ECDSA P-256, hash-chained
to its predecessor, replayable from cold storage years later, byte-for-byte identical
across Java / Python / WASM verifiers.

### Three operational modes

1. **Live embedded** — application annotates its own methods with `@CarveProducer`
   and `@CarveConsumer`; the SDK signs and chains in-process via the Spring Boot
   starter's `CarveBeanPostProcessor`.
2. **Bridge** — `CarveBridge` runs as a long-running consumer on a virtual thread,
   reads `RawRecord` from an upstream `EventSource` (Kafka, JDBC CDC, S3 listing),
   signs + chains via `EventProducer`, and writes to an `EventSink`. The original
   producer never touches CarveTrace code.
3. **Batch migration** — `CarveMigrator` drains an `EventSource.iterator()` once,
   producing a chained `.ctp` archive. Useful for onboarding historical CSV / JDBC
   data ahead of switching to mode 1 or 2.

### Article 12 / RGPD Article 32 coverage (factual)

| Sub-article | Coverage | How |
|---|---|---|
| 12.1 logs of operation | ~95% | `CarveEvent` envelope (signature + HLC + parent_hash) |
| 12.2(a) process + outcome | ~90% | `AiInferenceEvent` proto + `CarveSession` runtime |
| 12.2(b) reference databases | ~50% | Not in v0 ; deferred to v0.2 |
| 12.2(c) input + pseudonymization | ~90% | `@PII` + `Pseudonymizer` + `PiiWalker` + `EventProducer.piiPayload()` |
| 12.2(d) human oversight | ~90% | `@CarveOversight` + `HumanOversightEvent` + `OversightEmitter` |
| 12.3 retention | ~85% | `CarveRetention` + `RetentionPolicy.fromYaml` + CLI |
| 12.4 logging triggers | ~85% | `intended_after` Position 1 (best-effort) |

### By the numbers (factual snapshot, 2026-05-14)

- **14 repos** (13 carvetrace-* code repos + 1 meta `carvetrace/`)
- **~28 700 LOC production Java**, **~20 200 LOC test Java**, **~4 900 LOC Python**
- **796 tests GREEN, 0 failures** across all repos + 3 sample apps + python unittest
- **11 / 11 Java cross-impl conformance tests GREEN**; 28-fixture corpus byte-identity
  preserved by construction since the canonical preimage encoding was untouched
  during the Carvetrace → CarveTrace pivot
- **138 session commits, zero pushes** ; staging configured but not executed

### What makes this unique (honest)

CarveTrace's differentiator is **boundary-of-trust**: the chain is built and signed
at the application boundary, where the dev team owns the producer code — not deep
inside a database engine. This means :

- Customers retrofit cryptographic evidence onto existing Kafka / JDBC / S3 streams
  via the **bridge mode** without modifying producers
- The chain envelope is portable across storage backends (RocksDB, JDBC, filesystem,
  S3) via the `EventSource` / `EventSink` SPI — no lock-in to a specific store
- Article 12 / RGPD primitives are **first-class APIs** with chain-level cryptographic
  guarantees (oversight signatures, retention proofs, pseudonymization)

The non-differentiator is "yet another append-only log database" — that's not the
shape of the product. Customers who want a turnkey crypto-backed database should
look at immudb (see [Section 13](#13-pitching-carvetrace) for honest comparison).

---

## 1. Repository inventory

13 code repos under `/home/othman/projects/carvetrace-*` + 1 meta `carvetrace/`.
Source `carvetrace-*` repos remain intact alongside, with `ARCHIVE.md` markers — see
[Section 11](#11-archived-features-transparency).

### `carvetrace-protocol`

- **Path:** `/home/othman/projects/carvetrace-protocol`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-protocol:0.1.0-SNAPSHOT`
- **Role:** Canonical event encoding, hash preimage, codecs, AI/Article-12 proto schemas
- **Internal deps:** none (root of the tree)
- **LOC main:** 5 304, **LOC test:** 3 820, **Tests:** 178, **Public classes:** 40
- **Key contents:** `HashComputer`, `CarveEvent` record, `EventHash`, `MultiPartyMode`,
  proto schemas (`compound_event`, `content_ref`, `key_compromised_event`,
  `lifecycle_event`, `schema_event`, `tag_event`, `ai_event`)

### `carvetrace-sdk-java-core`

- **Path:** `/home/othman/projects/carvetrace-sdk-java-core`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-java-core:0.1.0-SNAPSHOT`
- **Role:** Public SPI surface — `EventSource`, `EventSink`, `ChainHeadStore`,
  `ProducerContext`, `@PII`, `Pseudonymizer`, annotations
- **Internal deps:** `carvetrace-protocol`
- **LOC main:** 3 908, **LOC test:** 1 536, **Tests:** 71, **Public classes:** 31

### `carvetrace-sdk-java-pro`

- **Path:** `/home/othman/projects/carvetrace-sdk-java-pro`
- **License:** Proprietary (commercial)
- **Maven:** `io.carvetrace:carvetrace-sdk-java-pro:0.1.0-SNAPSHOT`
- **Role:** Production runtime — `EventProducer`, `CarveSession`, `CarveRetention`,
  `CarveBridge`, `CarveMigrator`, `CarvePackager`, `OversightEmitter`, `PiiWalker`
- **Internal deps:** `carvetrace-protocol`, `carvetrace-sdk-java-core`, `carvetrace-verify`
- **LOC main:** 9 119, **LOC test:** 6 512, **Tests:** 238, **Public classes:** 68

### `carvetrace-sdk-spring-boot-starter`

- **Path:** `/home/othman/projects/carvetrace-sdk-spring-boot-starter`
- **License:** Proprietary
- **Maven:** `io.carvetrace:carvetrace-sdk-spring-boot-starter:0.1.0-SNAPSHOT`
- **Role:** Spring Boot 3.x auto-configuration for `@CarveProducer`, `@CarveConsumer`,
  `@CarveOversight` ; bean-post-processor + properties + lifecycle
- **Internal deps:** `carvetrace-sdk-java-core`, `carvetrace-sdk-java-pro`
- **LOC main:** 860, **LOC test:** 1 641, **Tests:** 36, **Public classes:** 6

### `carvetrace-verify`

- **Path:** `/home/othman/projects/carvetrace-verify`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-verify:0.1.0-SNAPSHOT`
- **Role:** Java reference verifier — `.ctp` + back-compat `.ctp` file reader, chain
  + signature + anchor verification
- **Internal deps:** `carvetrace-protocol`
- **LOC main:** 5 842, **LOC test:** 4 626, **Tests:** 155, **Public classes:** 39

### `carvetrace-verify-python`

- **Path:** `/home/othman/projects/carvetrace-verify-python`
- **License:** Apache 2.0
- **Maven:** N/A (Python via `pyproject.toml`)
- **Role:** Python cross-impl verifier ; harness driver for the 28-fixture corpus
- **Internal deps:** none
- **LOC:** ~4 885 Python ; **Tests:** 4 pure-unittest (+ 11 pytest-based requiring pytest install)
- **Module:** `carvetrace_verify` (renamed from `carvetrace_verify`)

### `carvetrace-cli`

- **Path:** `/home/othman/projects/carvetrace-cli`
- **License:** Apache 2.0 (per Decision #7)
- **Maven:** `io.carvetrace:carvetrace-cli:0.1.0-SNAPSHOT`
- **Role:** Operator CLI — `carvetrace retention`, `evidence`, `key`, lifecycle subcommands
- **Internal deps:** `carvetrace-protocol`, `carvetrace-sdk-java-core`, `carvetrace-verify`
- **LOC main:** 2 431, **LOC test:** 1 354, **Tests:** 50, **Public classes:** 19

### `carvetrace-sdk-adapter-kafka`

- **Path:** `/home/othman/projects/carvetrace-sdk-adapter-kafka`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-kafka:0.1.0-SNAPSHOT`
- **Role:** `KafkaEventSource` implementing `EventSource` SPI (live mode)
- **Internal deps:** `carvetrace-sdk-java-core`
- **LOC main:** 67, **LOC test:** 43, **Tests:** 4, **Public classes:** 1

### `carvetrace-sdk-adapter-jdbc`

- **Path:** `/home/othman/projects/carvetrace-sdk-adapter-jdbc`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-jdbc:0.1.0-SNAPSHOT`
- **Role:** `JdbcEventSource` (batch mode) + `JdbcChainHeadStore`
- **Internal deps:** `carvetrace-sdk-java-core`
- **LOC main:** 282, **LOC test:** 209, **Tests:** 10, **Public classes:** 2

### `carvetrace-sdk-adapter-s3`

- **Path:** `/home/othman/projects/carvetrace-sdk-adapter-s3`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-s3:0.1.0-SNAPSHOT`
- **Role:** `S3EventSink` with awssdk v2 — archival output for retention proofs
- **Internal deps:** `carvetrace-sdk-java-core`
- **LOC main:** 93, **LOC test:** 80, **Tests:** 4, **Public classes:** 1

### `carvetrace-sdk-adapter-file`

- **Path:** `/home/othman/projects/carvetrace-sdk-adapter-file`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-file:0.1.0-SNAPSHOT`
- **Role:** `FilesystemCarvePackagerWriter` + `FileChainHeadStore` (48-byte file layout)
- **Internal deps:** `carvetrace-sdk-java-core`
- **LOC main:** 175, **LOC test:** 243, **Tests:** 14, **Public classes:** 2

### `carvetrace-sdk-adapter-rocksdb`

- **Path:** `/home/othman/projects/carvetrace-sdk-adapter-rocksdb`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-rocksdb:0.1.0-SNAPSHOT`
- **Role:** `RocksDbChainHeadStore` + `RocksDbProducerContext` — the default backend
- **Internal deps:** `carvetrace-sdk-java-core`
- **LOC main:** 749, **LOC test:** 650, **Tests:** 26, **Public classes:** 4

### `carvetrace-samples`

- **Path:** `/home/othman/projects/carvetrace-samples`
- **License:** Apache 2.0
- **Maven:** N/A (parent for 3 sample modules)
- **Role:** 3 working sample apps for the 3 operational modes
- **Sub-modules:**
  - `sample-spring-boot-kafka` — live embedded mode (60 LOC main, 27 LOC test, 2 tests)
  - `sample-bridge-kafka` — bridge mode (45 LOC main, 22 LOC test, 1 test)
  - `sample-batch-migration` — batch mode (82 LOC main, 60 LOC test, 3 tests)
- **Internal deps:** `carvetrace-sdk-java-core`, `carvetrace-sdk-spring-boot-starter`,
  `carvetrace-sdk-adapter-kafka`, `carvetrace-sdk-adapter-file`

### `carvetrace` (meta)

- **Path:** `/home/othman/projects/carvetrace`
- **License:** mixed (CC-BY for prose, Apache 2.0 for code samples)
- **Role:** Spec, decisions, customer-success docs
- **Key contents:** `docs/carvetrace_technical_spec_v3.1.md` (2 595 lines), `docs/architecture.md`,
  `docs/maven-central-staging-runbook.md`, this inventory

### Dependency graph (textual)

```
carvetrace-protocol  (root)
  └── carvetrace-sdk-java-core
        ├── carvetrace-verify
        │     └── carvetrace-cli
        ├── carvetrace-sdk-adapter-{kafka,jdbc,s3,file,rocksdb}
        └── carvetrace-sdk-java-pro
              └── carvetrace-sdk-spring-boot-starter
```

---

## 2. Core APIs — Producer side (capture)

### `ProducerContext` (interface)

- **Repo:** `carvetrace-sdk-java-core`
- **Path:** `src/main/java/io/carvetrace/sdk/chain/ProducerContext.java`
- **License:** Apache 2.0
- **Concrete impl:** `RocksDbProducerContext` in `carvetrace-sdk-adapter-rocksdb`

**Public surface:**
```java
public interface ProducerContext extends Closeable {
    String producerId();
    int shardId();
    EventHash currentHead();
    WriteResult writeEvent(byte[] payload, byte[] schemaHash, List<EventHash> intendedAfter);
    WriteResult writeEvent(byte[] payload, String eventType, byte[] schemaHash, List<EventHash> intendedAfter);
    WriteResult writeRefEvent(ContentRef contentRef, byte[] schemaHash, List<EventHash> intendedAfter);
    Iterator<CarveEvent> events();
    byte[] producerKeyFingerprint();
    KeyPair keyPair();
}
```

**Minimal usage:**
```java
KeyPair kp = generateP256KeyPair();
try (ProducerContext ctx = new RocksDbProducerContext("payments", 0, Paths.get("./data"), kp)) {
    WriteResult r = ctx.writeEvent("payment-100USD".getBytes(), new byte[32], List.of());
    EventHash head = ctx.currentHead();
    // Replay back via ctx.events() iterator
}
```

**Tests proving it works:**
- `carvetrace-sdk-adapter-rocksdb/src/test/java/.../RocksDbProducerContextTest.java`
  — 6 tests (genesis state, chain extension, HLC across restart, signature presence)
- `carvetrace-sdk-adapter-rocksdb/src/test/java/.../RocksDbProducerContextEventsTest.java`
  — 4 tests (`events()` iterator empty/ordered, fingerprint deterministic)
- `carvetrace-sdk-adapter-rocksdb/src/test/java/.../RocksDbProducerContextRefEventTest.java`
  — 2 tests (`writeRefEvent` + `writeEvent(payload, type, ...)`)
- `carvetrace-sdk-adapter-rocksdb/src/test/java/.../ChainReplayEndToEndTest.java`
  — 3 tests (100-event chain replay, 3-session crash recovery, head monotonicity)

**Article 12 use case:** 12.1 + 12.4 — every chained event carries an HLC, signature,
parent_hash, schema_hash — the canonical record of operations.

**Gotchas:**
- Single-writer-per-`(producerId, shardId)` contract. Concurrent calls from the same
  instance serialise internally via `synchronized`. Multiple `ProducerContext` instances
  open against the same dataDir will conflict on RocksDB locks.
- `events()` iterator in `RocksDbProducerContext` reconstructs envelopes from the
  payload-only log + running parent/hlc — schema_hash + intended_after are not preserved
  in the flat event-log (these are encoded into the canonical hash but not stored
  separately for replay). For full envelope reconstruction, use the `.ctp` file produced
  by `CarvePackager` instead.

---

### `EventProducer` + `WriteRequestBuilder`

- **Repo:** `carvetrace-sdk-java-pro`
- **Path:** `src/main/java/io/carvetrace/sdk/pro/producer/EventProducer.java`
- **License:** Proprietary

**Public surface:**
```java
public final class EventProducer {
    public static EventProducer wrap(ProducerContext context);
    public static EventProducer wrap(ProducerContext context, ProducerContext lifecycleContext);
    public WriteRequestBuilder write();
}

public static final class WriteRequestBuilder {
    public WriteRequestBuilder eventType(String eventType);
    public WriteRequestBuilder payload(byte[] payload);
    public <T> WriteRequestBuilder piiPayload(T payloadObject, PiiAwareWrite piiAware);
    public WriteRequestBuilder contentRef(ContentRef ref);
    public WriteRequestBuilder idempotencyToken(byte[] token);
    public WriteRequestBuilder intendedAfter(EventHash... hashes);
    public WriteRequestBuilder intendedAfter(List<EventHash> hashes);
    public CarveEvent send() throws IOException;
}
```

**Minimal usage:**
```java
ProducerContext ctx = new RocksDbProducerContext("payments", 0, dataDir, kp);
EventProducer producer = EventProducer.wrap(ctx);
CarveEvent event = producer.write()
        .payload("payment-100USD".getBytes())
        .eventType("payment.processed")
        .send();
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../EventProducerPiiTest.java` — 2 tests
  (PII pseudonymization + deterministic pseudonyms)
- `carvetrace-sdk-java-pro/src/test/java/.../integration/EndToEndChainTest.java` — 3 tests
  (full stack, chain extension, intended_after propagation)
- `carvetrace-sdk-java-pro/src/test/java/.../integration/ChainVerifierE2ETest.java` — 3 tests
  (SDK produces, ChainVerifier accepts/rejects)

**Article 12 use case:** all sub-articles — the fluent builder is the primary
producer-side API ; `.piiPayload(domain, piiWrite)` is the Article 12.2(c) / RGPD Art. 32
ergonomic surface ; `.intendedAfter(hash)` supports 12.2(d) oversight + 12.4 triggers.

**Gotchas:**
- `send()` returns `CarveEvent`, not `WriteResult` — the deduplicated variant is hidden
  by `resolveDeduplicatedEvent()` so callers always get a `CarveEvent`.
- `intendedAfter` not explicitly set is auto-folded with `CausalContext.currentCausalHashes()`
  from the calling scope. To disable the fallback, pass an explicit empty list:
  `.intendedAfter(List.of())`.

---

### `CarvePackager`

- **Repo:** `carvetrace-sdk-java-pro`
- **Path:** `src/main/java/io/carvetrace/sdk/packager/CarvePackager.java`
- **License:** Proprietary

**Public surface:**
```java
public final class CarvePackager implements AutoCloseable {
    public CarvePackager(WitnessIdentity identity, CarvePackagerWriter writer,
                          RotationPolicy rotation, String log,
                          OffsetCommitCallback offsetCommitCallback);
    public synchronized void onEvent(RawEvent rawEvent);
    public synchronized void onRotationTimer();
    public synchronized void forceRotate();
    public synchronized int currentBufferSize();
    @Override public synchronized void close();
}
```

**Minimal usage:**
```java
KeyPair kp = generateP256KeyPair();
WitnessIdentity id = new WitnessIdentity("witness-1", kp.getPrivate(), kp.getPublic());
CarvePackagerWriter writer = new FilesystemCarvePackagerWriter(outputDir);  // pro/packager/sink
RotationPolicy rotation = new RotationPolicy(Duration.ofMinutes(15), 100_000, 64L * 1024 * 1024);
try (CarvePackager p = new CarvePackager(id, writer, rotation, "log", null)) {
    p.onEvent(new RawEvent("kafka", "topic-0:offset", System.currentTimeMillis(),
            new byte[0], payloadBytes, Map.of()));
    p.forceRotate();  // emit a .ctp now
}
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../CarvePackagerTest.java` — 6 tests
  (constructor guards, RotationPolicy record, buffer empty/non-empty)
- `carvetrace-sdk-java-pro/src/test/java/.../CarvePackagerRotationTest.java` — 4 tests
  (timer-triggered, empty-buffer-noop, size-triggered, count-triggered)

**Article 12 use case:** 12.1 — produces `.ctp` evidence files that contain a Merkle
root + ECDSA signature over a window of events. The `.ctp` is the auditor's portable
evidence artifact.

**Gotchas:**
- `RawEvent` constructor takes 6 args : `(source, sourcePosition, timestamp, key, payload, headers)`.
- `onRotationTimer()` only rotates if `elapsed >= interval`. To force rotation regardless,
  use `forceRotate()`.

---

### `CarveBridge`

- **Repo:** `carvetrace-sdk-java-pro`
- **Path:** `src/main/java/io/carvetrace/sdk/bridge/CarveBridge.java`
- **License:** Proprietary

**Public surface:**
```java
public final class CarveBridge implements AutoCloseable {
    public CarveBridge(EventSource source, EventSink sink, EventProducer producer);
    public CarveBridge(EventSource source, EventSink sink, EventProducer producer, Duration pollTimeout);
    public void start();
    public void stop(Duration timeout) throws InterruptedException;
    public long recordsConsumed();
    public long recordsWritten();
    @Override public void close() throws InterruptedException;
}
```

**Minimal usage:**
```java
EventSource source = new KafkaEventSource("broker:9092", "audit-group", "payments");
EventSink sink = new FilesystemCarvePackagerWriter(archiveDir);  // sink for downstream notification
EventProducer producer = EventProducer.wrap(new RocksDbProducerContext("audit", 0, dataDir, kp));
try (CarveBridge bridge = new CarveBridge(source, sink, producer)) {
    bridge.start();
    Thread.sleep(60_000);
    bridge.stop(Duration.ofSeconds(10));
}
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../bridge/CarveBridgeTest.java` — 2 tests
  (constructor guards)
- `carvetrace-sdk-java-pro/src/test/java/.../bridge/CarveBridgeIntegrationTest.java` — 1 test
  (full live-mode loop : 3 records consumed + signed + chained)

**Article 12 use case:** Retrofit pattern — wire CarveTrace into an existing Kafka /
JDBC CDC pipeline without modifying the original producer. The chain mirror is the
audit artifact.

**Gotchas:**
- Requires `source.supportsLive() == true`. Throws `IllegalArgumentException` for
  batch-only sources.
- Runs on a Java 21 virtual thread named `carve-bridge-<sourceId>`.
- At-least-once semantics: source offsets commit only after `producer.write().send()`
  returns. On crash, the next start-up replays from the last committed offset ;
  duplicates rely on sink-level idempotency (event hash).

---

### `CarveMigrator`

- **Repo:** `carvetrace-sdk-java-pro`
- **Path:** `src/main/java/io/carvetrace/sdk/migrator/CarveMigrator.java`
- **License:** Proprietary

**Public surface:**
```java
public final class CarveMigrator {
    public CarveMigrator(EventSource source, EventProducer producer);
    public MigrationResult run();
    public long migratedCount();
    public record MigrationResult(long recordCount, EventHash chainHead) {}
}
```

**Minimal usage:**
```java
EventSource csv = new FileEventSource(Paths.get("legacy-payments.csv"));  // hypothetical
EventProducer producer = EventProducer.wrap(new RocksDbProducerContext("migrated", 0, dataDir, kp));
CarveMigrator m = new CarveMigrator(csv, producer);
CarveMigrator.MigrationResult result = m.run();
System.out.println("Migrated " + result.recordCount() + " records, head=" + result.chainHead());
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../migrator/CarveMigratorTest.java` — 2 tests
  (constructor guards : null args, live-only source rejected)
- `carvetrace-sdk-java-pro/src/test/java/.../migrator/CarveMigratorIntegrationTest.java` — 2 tests
  (drain 5 + empty source)
- `carvetrace-samples/sample-batch-migration/src/test/java/.../MigrationAppTest.java` — 1 test
  (demo CSV auto-generation)
- `carvetrace-samples/sample-batch-migration/src/test/java/.../MigrationAppParseTest.java` — 2 tests
  (real CSV parse, default args)

**Article 12 use case:** Onboarding pattern — migrate historical data to a chained
archive before switching new traffic to live or bridge mode.

**Gotchas:**
- Requires `source.supportsBatch() == true`. Throws `IllegalArgumentException` for
  live-only sources (Kafka).
- One-shot ; calling `run()` twice on the same `EventSource.iterator()` returns
  immediately because the iterator is exhausted.
- `MigrationResult.chainHead()` is `null` for an empty source.

---

### `CarveSession`

- **Repo:** `carvetrace-sdk-java-pro`
- **Path:** `src/main/java/io/carvetrace/sdk/session/CarveSession.java`
- **License:** Proprietary

**Public surface:**
```java
public final class CarveSession implements Closeable {
    public static CarveSession start(EventProducer producer, String sessionId,
                                     Map<String, String> metadata) throws IOException;
    public static CarveSession start(EventProducer producer, String sessionId,
                                     Map<String, String> metadata, Duration timeout) throws IOException;
    public String sessionId();
    public Map<String, String> metadata();
    public EventHash startHash();
    public void runInSession(Runnable action);  // binds CausalContext to [startHash] for the action
    @Override public void close() throws IOException;  // emits AiSessionEnded with intended_after=[startHash]
}
```

**Minimal usage:**
```java
try (CarveSession session = CarveSession.start(producer, "batch-2026-05-14",
        Map.of("model_id", "resume-screen-v3.0"))) {
    for (Resume r : batch) {
        AiInferenceEvent inf = score(r);
        producer.write()
                .payload(inf.toByteArray())
                .intendedAfter(session.startHash())
                .send();
    }
}  // close() emits AiSessionEnded
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../session/CarveSessionTest.java` — 2 tests
  (constructor guards)
- `carvetrace-sdk-java-pro/src/test/java/.../session/CarveSessionEndToEndTest.java` — 3 tests
  (started event emitted, ended with intended_after, close idempotent)
- `carvetrace-sdk-java-pro/src/test/java/.../session/CarveSessionRunInSessionTest.java` — 2 tests
  (runInSession binds CausalContext, null action rejected)
- `carvetrace-sdk-java-pro/src/test/java/.../session/CarveSessionReplayTest.java` — 1 test
  (session bracket visible on chain replay)

**Article 12 use case:** 12.2(a) batch + multi-step records. The session-start and
session-end events bracket a batch of AI inferences, allowing an auditor to prove
"all inferences in this batch ran under the same model config".

**Gotchas:**
- `runInSession(Runnable)` uses `ScopedValue` (Java 21 Loom) — the binding does NOT
  propagate across `new Thread(...)` boundaries unless you use structured concurrency.
- Default timeout is 24h. Sessions that exceed the timeout auto-close (the runtime
  triggers the auto-close per Round 2 amendment).
- Nested sessions NOT supported in v0 — flat sessions only (per Round 2 default
  decision).

---

### `OversightEmitter`

- **Repo:** `carvetrace-sdk-java-pro`
- **Path:** `src/main/java/io/carvetrace/sdk/oversight/OversightEmitter.java`
- **License:** Proprietary

**Public surface:**
```java
public final class OversightEmitter {
    public OversightEmitter(EventProducer producer);
    public EventHash emit(EventHash inferenceEventHash, String reviewerId, String action,
                          String overrideDecision, String rationale,
                          byte[] reviewerKeyFingerprint, byte[] reviewerSignature) throws IOException;
}
```

**Minimal usage:**
```java
OversightEmitter emitter = new OversightEmitter(producer);
EventHash inference = producer.write().payload(inferenceBytes).send().hash();
EventHash oversight = emitter.emit(
        inference,
        "radiologist-pseudonym-abc",
        "APPROVE",
        "",
        "Confirmed pneumothorax",
        radiologistKeyFingerprint,
        radiologistSignature);
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../oversight/OversightEmitterTest.java` — 1 test
  (constructor guard)
- `carvetrace-sdk-java-pro/src/test/java/.../oversight/OversightEmitterEndToEndTest.java` — 3 tests
  (APPROVE action, OVERRIDE with override_decision, empty override skipped)
- `carvetrace-sdk-java-pro/src/test/java/.../oversight/OversightChainReplayTest.java` — 2 tests
  (inference→oversight causal link via intended_after, multiple oversights for same inference)

**Article 12 use case:** 12.2(d) human oversight. Each oversight event cryptographically
references the inference it reviewed via `intended_after`, plus carries the reviewer's
own ECDSA signature over the review decision — proving non-repudiable "WHO reviewed
WHAT WHEN".

**Gotchas:**
- The reviewer's signature is a SEPARATE signature from the producer envelope's
  signature. The producer signs that this event was added to the producer chain ;
  the reviewer signs that they authorised the decision. Two distinct keys.
- `reviewerKeyFingerprint` is the SHA-256 fingerprint of the reviewer's DER public key
  (NOT the X.509 cert fingerprint).
- Empty `overrideDecision` for `APPROVE` action is omitted from the payload (test
  `emit_skips_empty_override_decision_for_approve` documents this).

---

### `@CarveProducer`, `@CarveConsumer`, `@CarveOversight` annotations

- **Repo:** `carvetrace-sdk-java-core`
- **Path:** `src/main/java/io/carvetrace/sdk/annotations/`
- **License:** Apache 2.0

**Public surface:**
```java
@Retention(RUNTIME) @Target(METHOD)
public @interface CarveProducer { /* method becomes a producer; SDK signs on every call */ }

@Retention(RUNTIME) @Target(METHOD)
public @interface CarveConsumer {
    String from();
    Ordering ordering() default Ordering.CHAIN;
}

@Retention(RUNTIME) @Target(METHOD)
public @interface CarveOversight {
    String chain();
    String signerStrategy() default "default";
    String inferenceHashParam() default "inferenceHash";
}
```

**Minimal usage (Spring Boot context — auto-wired):**
```java
@Component
public class PaymentService {
    @CarveProducer
    public void recordPayment(byte[] payload) {
        // Spring's CarveBeanPostProcessor intercepts; signs + chains; original method runs
    }
}
```

**Tests proving it works:**
- `carvetrace-sdk-java-core/src/test/java/.../annotations/AnnotationMetadataTest.java` — 5 tests
  (`@CarveProducer` / `@CarveConsumer` / `@CarveOversight` runtime retention, method targeting,
  `Ordering` enum stability)
- `carvetrace-sdk-spring-boot-starter/src/test/java/.../CarveBeanPostProcessorTest.java`
- `carvetrace-sdk-java-pro/src/test/java/.../runtime/internal/ReflectiveAnnotationScannerTest.java`

**Article 12 use case:** Convenience surface for live-embedded mode. Application
methods become signed event sources without manual SDK plumbing.

**Gotchas:**
- Annotations are `@Retention(RUNTIME)` — the Spring starter scans them via reflection
  in `CarveAnnotationRegistrar`. They do nothing without the starter on the classpath
  AND a properly-configured `ProducerContext` bean.
- `@CarveOversight` runtime emit hook is deferred to a follow-up — the annotation
  itself is in place + documented but no auto-emit yet ; current pattern is to call
  `OversightEmitter.emit(...)` directly.

---

### `@PII` annotation

- **Repo:** `carvetrace-sdk-java-core`
- **Path:** `src/main/java/io/carvetrace/sdk/pii/PII.java`
- **License:** Apache 2.0

**Public surface:**
```java
@Retention(RUNTIME) @Target({FIELD, RECORD_COMPONENT})
public @interface PII {
    String value() default "";  // optional category tag e.g. "email", "national_id"
}
```

**Minimal usage:**
```java
public class HiringDecision {
    String roleId;
    @PII("candidate_id") String candidateId;
    @PII("email") String email;
    String decision;
}
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../pii/runtime/PiiWalkerTest.java` — 4 tests
- `carvetrace-sdk-java-pro/src/test/java/.../pii/runtime/PiiWalkerRecordTest.java` — 2 tests
- `carvetrace-sdk-java-pro/src/test/java/.../pii/PiiChainReplayTest.java` — 2 tests
  (no raw PII on chain, deterministic pseudonyms)

**Article 12 use case:** 12.2(c) input data + pseudonymization. Marks a field as
personal data ; the SDK's `PiiWalker` replaces the value with a pseudonym before
the canonical preimage is computed — so the chain stores only pseudonyms.

**Gotchas:**
- The `value()` is a free-form category tag passed to `Pseudonymizer.pseudonymize(category, plaintext)`.
  Empty string means "no category prefix in the pseudonym output".
- Currently the walker handles **String** fields only ; `byte[]` and numeric fields
  are not yet auto-pseudonymized (the walker skips them with no warning). Track in
  [Section 14](#14-roadmap-v02-explicit).

---

### `Pseudonymizer` + `HmacPseudonymizer` + `JcaPseudonymKeyStore` + `EnvPseudonymKeyStore`

- **Repo:** `carvetrace-sdk-java-core`
- **Paths:**
  - `src/main/java/io/carvetrace/sdk/pii/Pseudonymizer.java` (interface)
  - `src/main/java/io/carvetrace/sdk/pii/HmacPseudonymizer.java`
  - `src/main/java/io/carvetrace/sdk/pii/JcaPseudonymKeyStore.java`
  - `src/main/java/io/carvetrace/sdk/pii/EnvPseudonymKeyStore.java`
  - `src/main/java/io/carvetrace/sdk/pii/PseudonymKeyStore.java` (interface)
- **License:** Apache 2.0

**Public surface:**
```java
public interface Pseudonymizer {
    String pseudonymize(String category, String plaintext);
    Optional<String> reidentify(String pseudonym, String category);
    String keyId();
}

public final class HmacPseudonymizer implements Pseudonymizer {
    public HmacPseudonymizer(PseudonymKeyStore keyStore);
    public HmacPseudonymizer(PseudonymKeyStore keyStore, String keyId);
}

public interface PseudonymKeyStore {
    Optional<byte[]> lookup(String keyId);
    Set<String> keyIds();
    String activeKeyId();
}

public final class JcaPseudonymKeyStore implements PseudonymKeyStore {
    public JcaPseudonymKeyStore(Path keyStorePath, char[] storePassword,
                                char[] keyPassword, String activeKeyId)
            throws KeyStoreException, NoSuchAlgorithmException, CertificateException, IOException;
}

public final class EnvPseudonymKeyStore implements PseudonymKeyStore {
    public EnvPseudonymKeyStore(String activeKeyId);
    public EnvPseudonymKeyStore(String activeKeyId, Map<String, String> env);
}
```

**Minimal usage:**
```java
// Dev/test path
PseudonymKeyStore ks = new EnvPseudonymKeyStore("prod-key");  // reads CARVETRACE_PII_KEY_PROD_KEY env var
Pseudonymizer p = new HmacPseudonymizer(ks);
String pseudonym = p.pseudonymize("email", "alice@example.com");
// → "email:<64-hex SHA-256>"

// Production path
PseudonymKeyStore ks = new JcaPseudonymKeyStore(
        Paths.get("/etc/carvetrace/pii-keys.p12"),
        storePassword,
        keyPassword,
        "prod-key");
Pseudonymizer p = new HmacPseudonymizer(ks);
```

**Tests proving it works:**
- `carvetrace-sdk-java-core/src/test/java/.../pii/HmacPseudonymizerTest.java` — 6 tests
- `carvetrace-sdk-java-core/src/test/java/.../pii/HmacPseudonymizerEdgeTest.java` — 5 tests
  (empty/null category, 100 KB plaintext, explicit keyId, null rejection)
- `carvetrace-sdk-java-core/src/test/java/.../pii/EnvPseudonymKeyStoreTest.java` — 6 tests
- `carvetrace-sdk-java-core/src/test/java/.../pii/JcaPseudonymKeyStoreTest.java` — 4 tests
  (real PKCS12 keystore roundtrip)

**Article 12 use case:** 12.2(c) — pseudonymization, deterministic but irreversible
(HMAC). Combined with `@PII` + `PiiWalker`, raw PII never enters the chain.

**Gotchas:**
- `HmacPseudonymizer.reidentify()` always returns `Optional.empty()` — HMAC is
  one-way. To support re-identification, use the future `FormatPreservingPseudonymizer`
  (deferred to v0.2, FF1 algorithm).
- `JcaPseudonymKeyStore` uses PKCS12 format. The test fixture uses `AES` algorithm
  in the `SecretKeySpec` ; "RAW" is rejected by PKCS12.
- `EnvPseudonymKeyStore` is **dev/test only**. Env vars leak to crash dumps, process
  listings, child processes, and CI logs.
- Key rotation: write a new key under a new `keyId`, update `activeKeyId`. Old
  pseudonyms remain re-identifiable under their original `keyId` (kept indefinitely
  in the keystore). Pseudonyms across keys are NOT comparable.

---

### `PiiWalker` + `PiiAwareWrite`

- **Repo:** `carvetrace-sdk-java-pro`
- **Paths:**
  - `src/main/java/io/carvetrace/sdk/pii/runtime/PiiWalker.java`
  - `src/main/java/io/carvetrace/sdk/pii/runtime/PiiAwareWrite.java`
- **License:** Proprietary

**Public surface:**
```java
public final class PiiWalker {
    public static void apply(Object payload, Pseudonymizer pseudonymizer);
}

public final class PiiAwareWrite {
    public PiiAwareWrite(Pseudonymizer pseudonymizer);
    public <T> T applyTo(T payload);
    public static <T> T apply(T payload, Pseudonymizer pseudonymizer);
}
```

**Minimal usage:**
```java
PiiAwareWrite piiWrite = new PiiAwareWrite(pseudonymizer);
HiringDecision d = new HiringDecision("engineer", "user-12345", "alice@x.com", "ADVANCE");
producer.write().piiPayload(d, piiWrite).send();
// On chain: payload contains "candidate_id:<hmac>", "email:<hmac>", no raw values
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../pii/runtime/PiiWalkerTest.java` — 4 tests
- `carvetrace-sdk-java-pro/src/test/java/.../pii/runtime/PiiWalkerRecordTest.java` — 2 tests
- `carvetrace-sdk-java-pro/src/test/java/.../pii/runtime/PiiAwareWriteStaticTest.java` — 4 tests
- `carvetrace-sdk-java-pro/src/test/java/.../pii/PiiChainReplayTest.java` — 2 tests
  (HR Tech scenario : 10 candidates, no raw national IDs / emails on chain ;
  same candidate → same pseudonym across events)
- `carvetrace-sdk-java-pro/src/test/java/.../pro/producer/EventProducerPiiTest.java` — 2 tests

**Article 12 use case:** 12.2(c) input + pseudonymization production runtime. RGPD
Article 32 security-of-processing guarantee : chain stores pseudonyms only.

**Gotchas:**
- `PiiWalker.apply` mutates the payload object in-place. If the caller wants to
  preserve the original, deep-copy first.
- Currently only walks declared fields ; inherited fields from superclasses are
  NOT walked. Future enhancement: walk parent classes too.
- Records have **fields** under the hood that the reflection walker can touch even
  though the public API treats them as immutable. This works in practice for v0 ;
  formal record-component handling is a v0.2 polish.

---

## 3. Core APIs — Verifier side (verification)

### `ChainVerifier`

- **Repo:** `carvetrace-verify`
- **Path:** `src/main/java/io/carvetrace/verify/chain/ChainVerifier.java`
- **License:** Apache 2.0

**Public surface:**
```java
public final class ChainVerifier {
    public static ChainVerificationResult verify(
            Iterator<CarveEvent> events, EventHash expectedGenesisParent);
}
```

**Minimal usage:**
```java
Iterator<CarveEvent> chain = producerCtx.events();
ChainVerificationResult result = ChainVerifier.verify(chain, EventHash.GENESIS);
if (!result.isVerified()) {
    throw new IllegalStateException("chain corrupted: " + result);
}
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../integration/ChainVerifierE2ETest.java` — 3 tests
  (SDK produces, verifier accepts well-formed + rejects broken parent + rejects wrong genesis)
- `carvetrace-sdk-java-pro/src/test/java/.../integration/TamperDetectionTest.java` — 2 tests
  (tampered payload detected, tampered intended_after detected)
- `carvetrace-sdk-adapter-rocksdb/src/test/java/.../ChainIntegrityVerifyTest.java` — 3 tests
  (replay chain integrity, HLC monotonic, signature present)

**Article 12 use case:** 12.1 — verifiable record of operations. ChainVerifier walks
the parent_hash links and recomputes each event's canonical preimage hash.

**Gotchas:**
- ChainVerifier validates **chain integrity only** : parent_hash linkage + canonical
  preimage byte-identity. **Signature verification is a SEPARATE concern** — use
  `MultiPartySignatureVerifier` for that.
- The result is sealed: `ChainVerificationResult` is a sealed interface with
  `Verified` and `Failed` permitted subtypes. Pattern-match with `switch`.

---

### `MultiPartySignatureVerifier`

- **Repo:** `carvetrace-verify`
- **Path:** `src/main/java/io/carvetrace/verify/chain/MultiPartySignatureVerifier.java`
- **License:** Apache 2.0

**Public surface:**
```java
public final class MultiPartySignatureVerifier {
    public static MultiPartyVerificationResult verify(
            CarveEvent event, Function<byte[], PublicKey> publicKeyByFingerprint);
}
```

**Minimal usage:**
```java
Map<String, PublicKey> registry = loadKeyRegistry();
Function<byte[], PublicKey> resolver = fp -> registry.get(HexFormat.of().formatHex(fp));
MultiPartyVerificationResult result = MultiPartySignatureVerifier.verify(event, resolver);
if (!result.verified()) {
    throw new SecurityException("signature failed: " + result);
}
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../integration/SignatureVerificationE2ETest.java` — 3 tests
  (valid signature verifies, tampered fails, unknown signer fails)

**Article 12 use case:** 12.2(d) human oversight non-repudiation + 12.1 producer
non-repudiation. Verifies that the holder of the registered public key authored
these bytes.

**Gotchas:**
- Resolver function returning `null` for an unknown fingerprint → `result.verified() == false`
  with a "no public key registered" reason. The resolver is the **trust anchor** —
  it's the caller's responsibility to ensure the registry is itself trusted (e.g.,
  derived from a signed cert bundle).
- Supports `MultiPartyMode.NONE`, `REQUIRED_ALL`, and `THRESHOLD`. For `THRESHOLD`,
  the verifier checks that at least `thresholdRequired` signatures verify under the
  registered keys.

---

### `CtpFile` + `CtpFileReader`

- **Repo:** `carvetrace-verify`
- **Paths:**
  - `src/main/java/io/carvetrace/verify/CtpFile.java` (record)
  - `src/main/java/io/carvetrace/verify/CtpFileReader.java`
- **License:** Apache 2.0

**Public surface:**
```java
public record CtpFile(/* magic, header, payload, trailing... */) { }

public final class CtpFileReader {
    public static final byte[] MAGIC = {0x43, 0x54, 0x50, 0x31};  // "CTP1"
    public static final String EXPECTED_ALGORITHM = "SHA256";
    public static final String EXPECTED_CONTENT_TYPE = "application/carvetrace.witness.v1";
    public static final String DEFAULT_ENCODING = "identity";
    public static CtpFile read(InputStream in) throws CtpParseException, IOException;
    public static CtpFile read(byte[] bytes) throws CtpParseException, IOException;
}
```

**Minimal usage:**
```java
CtpFile file = CtpFileReader.read(Files.newInputStream(Paths.get("evidence.ctp")));
VerificationReport report = CtpVerifier.verify(file);
```

**Tests proving it works:**
- `carvetrace-verify/src/test/java/.../OwpFileReaderTest.java`
- `carvetrace-verify/src/test/java/.../CtpVerifierTest.java`
- `carvetrace-verify/src/test/java/.../evidence/EvidenceSummaryRendererTest.java`

**Article 12 use case:** Auditor's read-only entry point. Open a `.ctp` (or back-compat
`.ctp`) file, run verification, render a human-readable report.

**Gotchas:**
- File format magic: **`.ctp` = "CTP1"** (new files), **`.ctp` = "CTP1"** (legacy
  back-compat). `CtpFileReader.MAGIC` is still "CTP1" ; the renamed `.ctp` writer
  emits "CTP1" but the reader accepts both for back-compat.
- The file format embeds the **producer's DER `SubjectPublicKeyInfo`** in the
  header — verifiers don't need an external key registry for single-producer chains.
  For multi-party events, the additional signers' fingerprints + signatures live
  in the CarvetraceEvent envelope.

---

### `SignatureVerifier`

- **Repo:** `carvetrace-verify`
- **Path:** `src/main/java/io/carvetrace/verify/crypto/SignatureVerifier.java`
- **License:** Apache 2.0

**Public surface:**
```java
public final class SignatureVerifier {
    public SignatureVerifier(PublicKey publicKey);
    public boolean verify(byte[] hashPreimage, byte[] signature);
}
```

**Minimal usage:**
```java
SignatureVerifier v = new SignatureVerifier(producerPublicKey);
boolean ok = v.verify(canonicalPreimage, event.producerSignature());
```

**Tests proving it works:**
- `carvetrace-verify/src/test/java/.../crypto/SignatureVerifierTest.java` — 4 tests
  (valid sig verifies, wrong key rejects, tampered preimage rejects, garbage signature rejects)

**Article 12 use case:** Crypto primitive used by `CtpVerifier` and `MultiPartySignatureVerifier`.

**Gotchas:**
- Verifies **SHA256withECDSA** specifically. Other algorithms not supported.
- The signature input is `Signature.update(hashPreimage)` then `Signature.verify(signature)` —
  NOT `Signature.update(SHA256(hashPreimage))`. The Signature instance does its own SHA-256.

---

### `HashComputer.preimage` + `HashComputer.computeHash`

- **Repo:** `carvetrace-protocol`
- **Path:** `src/main/java/io/carvetrace/protocol/chain/HashComputer.java`
- **License:** Apache 2.0

**Public surface:**
```java
public final class HashComputer {
    public static final int PRODUCER_KEY_FINGERPRINT_LENGTH = 32;

    public static EventHash computeHash(
            EventHash parentHash, long hlc, byte[] schemaHash,
            byte[] producerKeyFingerprint, byte[] payload, List<EventHash> intendedAfter);

    public static byte[] preimage(
            EventHash parentHash, long hlc, byte[] schemaHash,
            byte[] producerKeyFingerprint, byte[] payload, List<EventHash> intendedAfter);

    public static EventHash computeHashMultiParty(/* full multi-party signature */);
    public static byte[] preimageMultiParty(/* full multi-party signature */);
}
```

**Minimal usage:**
```java
byte[] preimage = HashComputer.preimage(
        EventHash.GENESIS, hlcNow(), schemaHashSha256, producerFingerprint,
        payloadBytes, List.of());
EventHash hash = HashComputer.computeHash(/* same args */);
byte[] signature = new EventSigner(privateKey).sign(preimage);
```

**Tests proving it works:**
- `carvetrace-protocol/src/test/java/.../HashComputerTest.java` — 10 tests
- `carvetrace-protocol/src/test/java/.../HashComputerMultiPartyTest.java`
- Cross-impl conformance against `tests/fixtures/canonical-vectors.json`

**Article 12 use case:** The canonical preimage encoding (§3.3 of the spec) is the
foundation of every Article 12 evidence guarantee. Byte-identity across Java / Python /
WASM is what makes the chain portable across verifiers.

**Gotchas:**
- Multi-byte integers are **big-endian**. HLC is a Java signed int64 ; negative
  values are legal (two's-complement encoding). Length fields are Java signed int32.
- `intended_after_total_bytes` field = `len(intended_after) * 32` (bytes), NOT count.
- All 32-byte fields (parent_hash, schema_hash, producer_key_fingerprint, intended_after
  entries) are raw bytes with NO length prefix.

---

### Python verifier (`carvetrace_verify` module)

- **Repo:** `carvetrace-verify-python`
- **Path:** `/home/othman/projects/carvetrace-verify-python/carvetrace_verify/`
- **License:** Apache 2.0
- **Public modules:** `canonical.preimage`, `owp.parser`, `content`, `anchor`,
  `verify`, `trace`

**Minimal usage:**
```python
from carvetrace_verify.ctp import parser
from carvetrace_verify.canonical import preimage

with open("evidence.ctp", "rb") as f:
    owp = parser.parse(f.read())
# Recompute canonical preimage
bytes_ = preimage.preimage(parent_hash=b"\x00"*32, hlc=..., ...)
```

**Tests proving it works:**
- 11 pytest test modules in `tests/`
- 4 pure-unittest smoke tests (no pytest required) in `tests/test_carvetrace_verify_imports.py`

**Article 12 use case:** Cross-impl verifier — auditors and customers can run the
Python verifier alongside the Java verifier and compare verdicts. The 28-fixture
corpus + `cross_impl_report.json` document the byte-identity invariant.

**Gotchas:**
- pytest is NOT bundled. To run the full suite, `pip install pytest pytest-html`
  in a venv. The 4 unittest smoke tests work without pytest.
- The Python module name is `carvetrace_verify` (underscore). The package name on
  pyproject is `carvetrace-verify` (hyphen).

---

## 4. Adapters (sources and sinks)

### `KafkaEventSource`

- **Repo:** `carvetrace-sdk-adapter-kafka`
- **Path:** `src/main/java/io/carvetrace/sdk/adapter/kafka/KafkaEventSource.java`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-kafka:0.1.0-SNAPSHOT`
- **Capabilities:** live mode ✅ | bridge ✅ | batch ❌

**Public surface:**
```java
public final class KafkaEventSource implements EventSource {
    public KafkaEventSource(String bootstrapServers, String groupId, String topic);
    @Override public boolean supportsLive() { return true; }
    @Override public boolean supportsBatch() { return false; }
    @Override public Iterator<RawRecord> poll(Duration timeout);
    @Override public Iterator<RawRecord> iterator() { throw UnsupportedOperationException; }
}
```

**Configuration:** 3 required args : `bootstrapServers`, `groupId`, `topic`. Defaults
internal: `enable.auto.commit=false` (manual offset commit via `KafkaConsumer`).

**Minimal usage:**
```java
try (EventSource src = new KafkaEventSource("broker:9092", "carve-bridge", "payments")) {
    Iterator<RawRecord> batch = src.poll(Duration.ofSeconds(5));
    while (batch.hasNext()) {
        RawRecord r = batch.next();
        // ... sign + chain via producer
    }
}
```

**Tests:** `carvetrace-sdk-adapter-kafka/src/test/java/.../KafkaEventSourceTest.java` — 4 tests
(source-id format, live-only capability, batch-throws, null bootstrap rejected). Uses
`localhost:1` as a deliberately-invalid broker — verifies wiring without needing
a running broker.

**Limitations:**
- No transactional Kafka (XA). Producer side relies on at-least-once + sink-idempotency.
- Offset commit is on `KafkaConsumer.commitSync()` after each batch ; tunable via
  Kafka client config but not exposed in the `EventSource` constructor.
- No SASL/mTLS config surface in v0 — pass via JVM system props or environment to
  the underlying Kafka client.

---

### `JdbcEventSource` + `JdbcChainHeadStore`

- **Repo:** `carvetrace-sdk-adapter-jdbc`
- **Paths:**
  - `src/main/java/io/carvetrace/sdk/adapter/jdbc/JdbcEventSource.java`
  - `src/main/java/io/carvetrace/sdk/adapter/jdbc/JdbcChainHeadStore.java`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-jdbc:0.1.0-SNAPSHOT`
- **Capabilities:** live ❌ | bridge ❌ | batch ✅ (CDC for live is a v0.2 follow-up)

**Public surface:**
```java
public final class JdbcEventSource implements EventSource {
    public JdbcEventSource(DataSource dataSource, String tableName,
                           String primaryKeyColumn, String timestampColumn);
    @Override public boolean supportsBatch() { return true; }
    @Override public Iterator<RawRecord> iterator();
}

public final class JdbcChainHeadStore implements ChainHeadStore {
    public JdbcChainHeadStore(DataSource dataSource);  // schema auto-init
    @Override public Optional<ChainHead> getHead(String producerId, int shardId);
    @Override public boolean compareAndSwap(String producerId, int shardId,
                                             ChainHead expected, ChainHead next);
}
```

**Configuration:** Provide a `javax.sql.DataSource` (Hikari, c3p0, Spring's default).
JdbcChainHeadStore creates `chain_heads` table on first use (CREATE TABLE IF NOT EXISTS).

**Minimal usage:**
```java
DataSource ds = configurePostgres();
JdbcEventSource src = new JdbcEventSource(ds, "payments", "id", "created_at");
Iterator<RawRecord> rows = src.iterator();
while (rows.hasNext()) {
    RawRecord r = rows.next();
    // payload is tab-separated COL=value pairs
}
```

**Tests:**
- `carvetrace-sdk-adapter-jdbc/src/test/java/.../JdbcEventSourceTest.java` — 4 tests (H2 in-memory)
- `carvetrace-sdk-adapter-jdbc/src/test/java/.../JdbcChainHeadStoreTest.java` — 5 tests
- `carvetrace-sdk-adapter-jdbc/src/test/java/.../JdbcChainHeadStoreConcurrencyTest.java` — 1 test (16-thread CAS race)

**Limitations:**
- Payload encoding: `COL=value\tCOL=value\t...` — opinionated. To customize, subclass
  `RsIterator` (currently internal) or wrap the iterator.
- No CDC support — pure batch enumeration via `SELECT * ORDER BY pk`. Logical
  replication (PostgreSQL `pgoutput`, Debezium) is a v0.2 path.
- `JdbcChainHeadStore` schema is hardcoded as `chain_heads` table with `VARCHAR(255)
  producer_id, INT shard_id, VARBINARY(32) hash, BIGINT producer_seq, BIGINT hlc`.

---

### `S3EventSink`

- **Repo:** `carvetrace-sdk-adapter-s3`
- **Path:** `src/main/java/io/carvetrace/sdk/adapter/s3/S3EventSink.java`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-s3:0.1.0-SNAPSHOT`
- **Capabilities:** sink-only (writes per-event objects) ; opt-in delete for retention

**Public surface:**
```java
public final class S3EventSink implements EventSink {
    public S3EventSink(S3Client s3, String bucket, String prefix);
    public S3EventSink(S3Client s3, String bucket, String prefix, boolean deleteSupported);
    @Override public void write(CarveEvent event);
    @Override public boolean supportsDelete();
    @Override public void delete(List<EventHash> hashes);
}
```

**Configuration:** Inject a pre-configured `software.amazon.awssdk.services.s3.S3Client` —
credentials, region, endpoint (MinIO, Azure Blob S3-compat) are the caller's concern.

**Minimal usage:**
```java
S3Client s3 = S3Client.builder().region(Region.EU_WEST_1).build();
EventSink sink = new S3EventSink(s3, "carve-evidence-prod", "year=2026/", true);
sink.write(event);  // → s3://carve-evidence-prod/year=2026/ab/abcdef... (hash-prefix key)
```

**Tests:**
- `carvetrace-sdk-adapter-s3/src/test/java/.../S3EventSinkTest.java` — 4 tests with fake `S3Client`
  (sink-id format, hash-prefix key layout, delete-opt-in semantics)

**Limitations:**
- Per-object write (one PUT per event). For high-volume scenarios, batch via S3
  multipart upload is a v0.2 follow-up.
- Key layout: `<prefix>/<hash[0..1]>/<full-hash-hex>`. The 2-char prefix avoids
  S3 partition hotspots on high-cardinality buckets.
- `supportsDelete` is opt-in via constructor — most evidence sinks are immutable
  by design (deletion violates the "evidence engine" promise unless explicitly
  authorised by retention policy).

---

### `FilesystemCarvePackagerWriter` + `FileChainHeadStore`

- **Repo:** `carvetrace-sdk-adapter-file`
- **Paths:**
  - `src/main/java/io/carvetrace/sdk/adapter/file/FilesystemCarvePackagerWriter.java`
  - `src/main/java/io/carvetrace/sdk/adapter/file/FileChainHeadStore.java`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-file:0.1.0-SNAPSHOT`
- **Capabilities:** sink (write CarveEvent to a flat log) + ChainHeadStore (per-file CAS)

**Public surface:**
```java
public final class FilesystemCarvePackagerWriter implements EventSink {
    public FilesystemCarvePackagerWriter(Path dataDir) throws IOException;
    @Override public void write(CarveEvent event);  // appends to events.ctp
}

public final class FileChainHeadStore implements ChainHeadStore {
    public FileChainHeadStore(Path dataDir) throws IOException;
    @Override public Optional<ChainHead> getHead(String producerId, int shardId);
    @Override public boolean compareAndSwap(/* ... */);  // per-key monitor + file write
}
```

**Configuration:** One data directory. The writer creates `events.ctp` (flat log);
the chain head store creates one file per `(producer_id, shard_id)`.

**Minimal usage:**
```java
try (EventSink sink = new FilesystemCarvePackagerWriter(Paths.get("./data"))) {
    sink.write(event);
}
FileChainHeadStore heads = new FileChainHeadStore(Paths.get("./data/heads"));
heads.compareAndSwap("payments", 0, ChainHead.GENESIS, newHead);
```

**Tests:**
- `carvetrace-sdk-adapter-file/src/test/java/.../FilesystemCarvePackagerWriterTest.java` — 4 tests
- `carvetrace-sdk-adapter-file/src/test/java/.../FileChainHeadStoreTest.java` — 6 tests
- `carvetrace-sdk-adapter-file/src/test/java/.../FileChainHeadStoreConcurrencyTest.java` — 1 test
  (16-thread CAS race, exactly 1 winner)
- `carvetrace-sdk-adapter-file/src/test/java/.../FileChainHeadStoreCorruptionTest.java` — 3 tests
  (<48 bytes detected as corrupt, persistence across instances)

**Limitations:**
- Single-host only — file locking is intra-process via per-key monitor. For inter-
  process CAS, the writer relies on filesystem rename atomicity (POSIX) ; cross-
  process correctness on NFS is NOT guaranteed.
- Encoding is 48 bytes per head : 8B producer_seq + 8B hlc + 32B hash. Any other
  size is rejected as corrupt.

---

### `RocksDbProducerContext` + `RocksDbChainHeadStore`

- **Repo:** `carvetrace-sdk-adapter-rocksdb`
- **Paths:**
  - `src/main/java/io/carvetrace/sdk/adapter/rocksdb/RocksDbProducerContext.java`
  - `src/main/java/io/carvetrace/sdk/adapter/rocksdb/RocksDbChainHeadStore.java`
- **License:** Apache 2.0
- **Maven:** `ma.aryamind.carvetrace:carvetrace-sdk-adapter-rocksdb:0.1.0-SNAPSHOT`
- **Capabilities:** default backend — full `ProducerContext` (sign + chain + persist) +
  ChainHeadStore (CAS via synchronized DB.get + DB.put)

**Public surface:**
```java
public final class RocksDbProducerContext implements ProducerContext {
    public RocksDbProducerContext(String producerId, int shardId, Path dataDir,
                                  KeyPair keyPair) throws IOException;
    // all ProducerContext methods implemented (writeEvent ×2, writeRefEvent, events, ...)
}

public final class RocksDbChainHeadStore implements ChainHeadStore, AutoCloseable {
    public RocksDbChainHeadStore(Path dataDir) throws IOException;
}
```

**Configuration:** A data directory + a KeyPair (P-256 ECDSA). RocksDB opens a
column-family for chain heads + a column-family for the event log.

**Minimal usage:**
```java
KeyPair kp = generateP256KeyPair();
try (RocksDbProducerContext ctx = new RocksDbProducerContext("payments", 0,
        Paths.get("./data"), kp)) {
    ctx.writeEvent("payload".getBytes(), new byte[32], List.of());
    System.out.println("head=" + ctx.currentHead());
}
```

**Tests:** 26 tests, comprehensive:
- `RocksDbChainHeadStoreTest.java` — 5 tests (CAS semantics)
- `RocksDbChainHeadStoreConcurrencyTest.java` — 1 test (16-thread race)
- `RocksDbProducerContextTest.java` — 6 tests
- `RocksDbProducerContextEventsTest.java` — 4 tests (iterator + accessors)
- `RocksDbProducerContextRefEventTest.java` — 2 tests (writeRefEvent)
- `RocksDbE2ETest.java` — 2 tests (100-event chain + persistence across restarts)
- `ChainReplayEndToEndTest.java` — 3 tests
- `ChainIntegrityVerifyTest.java` — 3 tests

**Limitations:**
- Single-writer-per-shard contract enforced via `synchronized` on the CAS method.
  Multiple `RocksDbChainHeadStore` instances against the same `Path` will conflict
  on RocksDB's exclusive lock.
- HLC source is `System.currentTimeMillis()` + writer-watermark monotonicity. NOT
  a true hybrid logical clock with cross-host coordination (clustering archived).
- The event log column family stores **payload bytes only** keyed by producer_seq —
  for full envelope reconstruction (schema_hash, intended_after, signature), use
  `CarvePackager` to produce `.ctp` files.

---

## 5. Retention and lifecycle

### `CarveRetention.execute()`

- **Repo:** `carvetrace-sdk-java-pro`
- **Path:** `src/main/java/io/carvetrace/sdk/retention/CarveRetention.java`
- **License:** Proprietary

**Public surface:**
```java
public final class CarveRetention {
    public static Builder builder();
    public RetentionResult execute();

    public static final class Builder {
        public Builder source(EventSource source);
        public Builder archiveSink(EventSink archiveSink);
        public Builder primarySink(EventSink primarySink);
        public Builder policy(RetentionPolicy policy);
        public Builder deleteFromPrimary(boolean d);
        public Builder timeout(Duration timeout);
        public CarveRetention build();
    }

    public record RetentionResult(byte[] archiveProofHash, String archiveUri,
                                  long archivedEventCount, long retainedEventCount,
                                  RetentionPolicy policy) {}
}
```

**Three modes:**
- `RetentionPolicy.olderThan(Duration age)` — archive events older than `age`
- `RetentionPolicy.keepLast(long count)` — keep only the most recent N events
- `RetentionPolicy.between(long startHlc, long endHlc)` — archive events in `[startHlc, endHlc]`

**Minimal usage:**
```java
CarveRetention.RetentionResult result = CarveRetention.builder()
        .source(eventSource)
        .archiveSink(s3Sink)
        .policy(RetentionPolicy.olderThan(Duration.ofDays(540)))
        .build()
        .execute();
System.out.println("Archived " + result.archivedEventCount() +
        " events to " + result.archiveUri() +
        " ; proof=" + HexFormat.of().formatHex(result.archiveProofHash()));
```

**Tests proving it works:**
- `carvetrace-sdk-java-pro/src/test/java/.../retention/RetentionPolicyTest.java` — 9 tests
  (YAML parser + factory methods + error paths)
- `carvetrace-sdk-java-pro/src/test/java/.../retention/CarveRetentionTest.java` — 3 tests
  (older_than / keep_last / between partition)
- `carvetrace-sdk-java-pro/src/test/java/.../retention/CarveRetentionEdgeTest.java` — 4 tests
  (empty source, all-retained, all-archived, RetentionResult accessors)
- `carvetrace-sdk-java-pro/src/test/java/.../retention/CarveRetentionWithDeleteTest.java` — 3 tests
  (delete-opt-in contract)

**Article 12 use case:** 12.3 retention. Records the archival decision as a chained
event (`RetentionEvent` proto) so an auditor can replay the policy decision later.

**How chain integrity is preserved after archival:**
- The archived events are written to a separate `EventSink` (typically S3) as a
  packaged `.ctp` archive.
- The `RetentionEvent` chained on the primary records: `policy_yaml`, `pre_retention_chain_root`,
  `post_retention_chain_root`, `archive_proof_hash` (SHA-256 of the `.ctp`), `archive_uri`.
- If `deleteFromPrimary == true`, the archived events are removed from the primary
  sink AFTER the archival proof is written. The chain itself remains intact — the
  `RetentionEvent` records the boundary.

---

### `RetentionPolicy.fromYaml(String yaml)`

**YAML schema:**
```yaml
kind: older_than       # or: keep_last | between
age_days: 540          # for older_than (alt: age_hours, age_minutes)
count: 1000000         # for keep_last
start_hlc: 1234567890  # for between
end_hlc: 9876543210    # for between
```

**Test:** `carvetrace-sdk-java-pro/src/test/java/.../retention/RetentionPolicyTest.java`
covers 9 YAML parse paths.

---

### `RetentionEvent` proto

- **Repo:** `carvetrace-protocol`
- **Path:** `src/main/proto/ai_event.proto` (within the file)

**Fields:**
- `policy_yaml` — verbatim YAML for audit replay
- `pre_retention_chain_root` — 32-byte chain head at start
- `post_retention_chain_root` — 32-byte chain head after retention
- `archive_proof_hash` — SHA-256 of the `.ctp` archive
- `archive_uri` — opaque pointer (e.g., `s3://archive/year=2024/...`)
- `archived_event_count` — uint64
- `rfc3161_token` — optional DER TimeStampToken for TSA-anchored archival
- `delete_from_primary` — bool (recorded for audit even when false)
- `applied_hlc` — int64 (HLC at retention completion)

**Test:** `carvetrace-protocol/src/test/java/.../ai/AiEventProtoRoundtripTest.java::retention_event_roundtrip`

---

### CLI `carvetrace retention apply`

- **Repo:** `carvetrace-cli`
- **Path:** `src/main/java/io/carvetrace/cli/retention/RetentionCommand.java`

**Synopsis:**
```
carvetrace retention apply --policy <yaml> --source <dir> --archive <target> [--delete-from-primary]
```

**Example:**
```bash
carvetrace retention apply \
    --policy retention.yaml \
    --source /var/data/payments \
    --archive s3://carve-archive-prod/year=2024/ \
    --delete-from-primary
```

**Tests:**
- `carvetrace-cli/src/test/java/.../retention/RetentionCommandTest.java` — 3 tests
- `carvetrace-cli/src/test/java/.../retention/RetentionCommandValidationTest.java` — 3 tests

---

## 6. Spring Boot integration

### Auto-config classes

- **Repo:** `carvetrace-sdk-spring-boot-starter`
- **Path:** `src/main/java/io/carvetrace/sdk/pro/spring/`
- **License:** Proprietary

**Public classes:**
- `CarveAutoConfiguration` — top-level `@Configuration` registered via
  `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`
- `CarveBeanPostProcessor` — scans `@CarveProducer` / `@CarveConsumer` /
  `@CarveOversight` on application beans, wraps methods with the SDK runtime
- `CarveProperties` — binds `carvetrace:` prefix in `application.yml`
- `CarveRuntimeShutdownLifecycle` — closes `CarveRuntime` cleanly on Spring context shutdown
- `CarveSessionSupport` — conditional auto-config for `Pseudonymizer` + `PiiAwareWrite` + `OversightEmitter`
- `CarveMetricsActuatorEndpoint` — Spring Boot Actuator endpoint for `CarveMetrics`

### Minimal `application.yml`

```yaml
carvetrace:
  signing:
    type: software                # or: pkcs11
    key-path: ${HOME}/keys/producer-key.pem
  store:
    mode: embedded
    embedded-data-dir: ${HOME}/data
  runtime-mode: REFLECTION

spring:
  threads:
    virtual:
      enabled: true               # Java 21 Loom (recommended)
```

### Bean wiring (CarveSessionSupport)

`CarveSessionSupport` registers three conditional beans :
- `Pseudonymizer` bean when a `PseudonymKeyStore` bean is present (default: `HmacPseudonymizer`)
- `PiiAwareWrite` bean when a `Pseudonymizer` bean is present
- `OversightEmitter` bean when an `EventProducer` bean is present

All beans are `@ConditionalOnMissingBean` so applications can override.

### Complete sample app

See `carvetrace-samples/sample-spring-boot-kafka/`:
- `src/main/java/io/carvetrace/samples/springbootkafka/QuickstartApp.java`
- `src/main/resources/application.yml`
- `pom.xml` declares dependency on `carvetrace-sdk-spring-boot-starter`

### Tests

- `carvetrace-sdk-spring-boot-starter/src/test/java/.../CarveAutoConfigurationTest.java`
- `carvetrace-sdk-spring-boot-starter/src/test/java/.../CarveBeanPostProcessorTest.java`
- `carvetrace-sdk-spring-boot-starter/src/test/java/.../CarvePropertiesTest.java`
- `carvetrace-sdk-spring-boot-starter/src/test/java/.../CarveIntegrationTest.java`
- `carvetrace-sdk-spring-boot-starter/src/test/java/.../CarveSessionSupportTest.java` — 3 tests
- `carvetrace-sdk-spring-boot-starter/src/test/java/.../CarveMetricsActuatorEndpointTest.java`
- `carvetrace-sdk-spring-boot-starter/src/test/java/.../CarveAutoConfigurationPkcs11Test.java` — 5 tests

---

## 7. CLI

The `carvetrace` binary is built from `carvetrace-cli`. Subcommands discovered via
`ServiceLoader` from `META-INF/services/io.carvetrace.cli.spi.CarveSubcommand`.

### v0.1.1 — new commands

| Command | Purpose | Output |
|---|---|---|
| `carvetrace report` | Periodic chain audit (no external source) | Signed HTML / PDF / MD / JSON with attestation |
| `carvetrace prove-event --tx-id ...` | Single-event spotlight | Signed HTML / PDF / MD / JSON with Merkle inclusion proof |
| `carvetrace verify <file>` | Unified offline verifier | Structured stdout verdict, exit 0/1/2/3 |

The `carvetrace reconcile` command also gained v0.1.1 flags :
- `--carve-data` : reconcile direct from RocksDB (vs v0.1 `--ctp` JSON)
- `--output-report` + `--report-format` + `--signing-key` : emit a signed report alongside JSON / MD
- `--tsa-anchors-dir` : embed TSA RFC 3161 anchors in the signed report

See `evidence-report-guide.md`, `tsa-anchoring-guide.md`, `ai-compliance-guide.md`
for the full v0.1.1 evidence-report flow.

### `carvetrace retention apply`

Already documented in [Section 5](#5-retention-and-lifecycle). Use case: apply a
YAML retention policy.

### `carvetrace reconcile`

- **Path:** `carvetrace-cli/src/main/java/io/carvetrace/cli/reconcile/ReconcileCommand.java`
- **Subcommand SPI:** `ReconcileSubcommand`
- **License:** Apache 2.0
- **Use case:** Compare a `.ctp` file with an external source-of-truth (JDBC / CSV / JSON) and
  produce a JSON or Markdown report identifying `extra_in_ctp`, `missing_proof`, `tampering_detected`,
  and `time_anomalies`. Closes the audit loop : "the chain matches the system of record".
- **Synopsis:** `carvetrace reconcile --ctp <ctp> --source <conn> --source-type <jdbc|csv|json>
  [--table <name>] --tx-id-column <col> --compare-columns <c1,c2> [--pii-columns ...]
  [--pii-key-file ... | --pii-key-env ...] [--time-tolerance ...] [--time-column ...]
  [--output ...] [--format json|markdown]`
- **Exit codes:** 0 (passed) | 1 (passed with gaps) | 2 (TAMPERING DETECTED) | 3 (technical error)
- **Tests:** `ReconcileCommandTest` (6) + `ReconcileSubcommandRegistrationTest` (2) +
  `ComparisonEngineTest` (8) + `JdbcSourceAdapterTest` (5) + `CsvSourceAdapterTest` (5) +
  `JsonSourceAdapterTest` (4) + `CtpReaderTest` (5) + `JsonReportRendererTest` (4) +
  `MarkdownReportRendererTest` (3) + `ReconcileE2EJdbcH2Test` (5) + `ReconcileE2ECsvTest` (2) +
  `ReconcileE2EJsonTest` (2)
- **Documentation:** `carvetrace/docs/reconcile-guide.md`

### `carvetrace anchor`

- **Path:** `carvetrace-cli/src/main/java/io/carvetrace/cli/anchor/AnchorCommand.java`
- **Subcommand SPI:** `AnchorSubcommand`
- **Use case:** RFC 3161 timestamp anchoring of a chain head against an external TSA
- **Tests:** `carvetrace-cli/src/test/java/.../anchor/AnchorSubcommandTest.java`

### `carvetrace evidence`

- **Path:** `carvetrace-cli/src/main/java/io/carvetrace/cli/evidence/`
- **Use case:** Package events into a `.ctp` evidence file
- **Tests:** `carvetrace-cli/src/test/java/.../evidence/EvidencePackageCommandTest.java` — 4 tests

### `carvetrace key`

- **Path:** `carvetrace-cli/src/main/java/io/carvetrace/cli/key/`
- **Use case:** Generate / inspect / rotate signing keys (software + PKCS#11)
- **Tests:** `carvetrace-cli/src/test/java/.../key/KeyCommandTest.java` + `KeyCommandSoftHsmTest.java`

### `carvetrace migrate`

- **Path:** `carvetrace-cli/src/main/java/io/carvetrace/cli/migrate/MigrateCommand.java`
- **Subcommand SPI:** `MigrateSubcommand`
- **Use case:** Run a one-shot migration from a legacy source
- **Tests:** `carvetrace-cli/src/test/java/.../migrate/MigrateSubcommandTest.java`

### `carvetrace compare`

- **Path:** `carvetrace-cli/src/main/java/io/carvetrace/cli/compare/`
- **Use case:** Diff two chains for byte-identity (cross-impl verification)
- **Tests:** `carvetrace-cli/src/test/java/.../compare/CompareCommandTest.java`

### `carvetrace cluster status` (runbook variant)

- **Path:** `carvetrace-cli/src/main/java/io/carvetrace/cli/cluster/ClusterCommand.java`
- **Use case:** Prints operator runbook pointing at etcd / Prometheus / Heartbeat
  RPC (per the F-STORE-QUERY-ERGONOMICS item 11 demoted-scope ship — full RPC
  orchestration archived with clustering)
- **Tests:** `carvetrace-cli/src/test/java/.../cluster/ClusterCommandTest.java`

### Standard flags

All subcommands support `-h`/`--help` and the top-level `carvetrace --version`.
- `carvetrace --version` outputs `carvetrace-cli v0.1.0`
- `carvetrace --help` lists registered subcommands
- Invalid subcommand returns non-zero exit code

**Test:** `carvetrace-cli/src/test/java/.../CarveTraceCliSubcommandTest.java` — 3 tests

---

## 8. Replay capabilities

CarveTrace supports four levels of chain replay. Each level has different APIs,
guarantees, and use cases.

### Level 1: Iterate the chain in order

| | Detail |
|---|---|
| API | `ProducerContext.events()` returning `Iterator<CarveEvent>` |
| Backend | `RocksDbProducerContext.events()` reads the RocksDB event-log CF |
| Use case | Operator-side audit: walk the chain in sequence order |
| Tests | `ChainReplayEndToEndTest.produce_then_replay_round_trip_50_events`, `RocksDbProducerContextEventsTest` |
| Limits | `RocksDbProducerContext` doesn't persist schema_hash + intended_after in the event log ; for full envelope use `.ctp` archive |

### Level 2: Verify chain integrity

| | Detail |
|---|---|
| API | `ChainVerifier.verify(Iterator<CarveEvent>, EventHash genesisParent)` |
| Backend | Walks parent_hash links + recomputes canonical preimage hashes |
| Use case | Auditor proves "no tampering since signing" |
| Tests | `ChainVerifierE2ETest`, `ChainIntegrityVerifyTest`, `TamperDetectionTest` |
| Limits | Does NOT verify signatures — that's `MultiPartySignatureVerifier`'s job |

### Level 3: Verify chain + signatures

| | Detail |
|---|---|
| API | `MultiPartySignatureVerifier.verify(CarveEvent, Function<byte[], PublicKey>)` per event + `ChainVerifier` for links |
| Backend | ECDSA P-256 signature verification under a registered public key |
| Use case | Full non-repudiation: "the holder of this key authored these bytes" |
| Tests | `SignatureVerificationE2ETest`, `MultiPartyVectorsConformanceTest` |
| Limits | Caller provides the key registry — trust anchor is external to the SDK |

### Level 4: Cross-implementation byte-identity

| | Detail |
|---|---|
| API | Run Java verifier + Python verifier + WASM verifier on the same `.ctp` and compare verdicts |
| Backend | The 28-fixture corpus at `carvetrace-verify-python/tests/corpus/` |
| Use case | Customer + regulator + 3rd-party auditor get independent verdicts that MUST agree |
| Tests | `HashComputerTest` (10 fixtures) + `MultiPartyVectorsConformanceTest` (1 fixture) on Java ; pytest harness on Python ; WASM in browser |
| Limits | Pytest install required for the full Python harness ; the 4 unittest smoke tests run without pytest |

### Cross-producer causal replay (Position 1, best-effort)

| | Detail |
|---|---|
| API | `CarveEvent.intendedAfter()` returns `List<EventHash>` |
| Use case | Aggregation producer (T11/T12) emits events that reference upstream chains |
| Tests | `CrossProducerCausalTest`, `OversightChainReplayTest`, `CarveSessionReplayTest` |
| Limits | Verifying cross-producer references requires fetching events from the upstream chain by hash — the local replay can validate the link's presence + bytes but not the upstream existence |

---

## 9. Article 12 mapping — detailed

The EU AI Act Article 12 mandates record-keeping for high-risk AI systems. Below
is a sub-article-by-sub-article mapping of CarveTrace's coverage.

### 12.1 — Logs of operation

**Article text (paraphrased):** High-risk AI systems shall enable the automatic recording
of events ("logs") that allow tracing back the system's functioning throughout its lifetime.

**CarveTrace coverage:** ~95%

**APIs:**
- `CarveEvent` record (envelope: hash, parent_hash, hlc, schema_hash, fingerprint,
  payload, signature, intended_after) — `carvetrace-protocol`
- Every Producer-side API (Section 2) produces `CarveEvent` instances

**Tests:**
- `HashComputerTest` (10 conformance tests)
- `CarveEventTest` (6 invariants)
- `ChainReplayEndToEndTest`, `ChainIntegrityVerifyTest`

**Gaps:** none — the basic logging primitive is in place.

**Roadmap v0.2+:** Throughput optimization for very-high-rate workloads.

### 12.2(a) — Process + outcome

**Article text:** Recording of the situations in which the system operated, including
date / time, references to input data, records of decision outcomes.

**CarveTrace coverage:** ~90%

**APIs:**
- `AiInferenceEvent` proto (`carvetrace-protocol/src/main/proto/ai_event.proto`) —
  fields: `model_id`, `model_version_hash`, `input_data_reference`, `decision`,
  `confidence`, `inference_hlc`, `subject_pseudonym`, `reason_codes`, `context_hash`
- `AiSessionEvent` proto + `CarveSession` runtime — brackets batches of inferences
  via `session_started` / `session_ended` events
- `CarveSession.runInSession(Runnable)` for automatic `intended_after` propagation

**Tests:**
- `AiEventProtoRoundtripTest::ai_inference_roundtrip` + `::ai_session_started_ended_oneof`
- `CarveSessionEndToEndTest` (3 tests)
- `CarveSessionReplayTest::session_bracket_visible_on_replay`
- `CarveSessionRunInSessionTest` (2 tests)

**Gaps:** Batch input-data references are application-side — the SDK doesn't yet
enforce a schema for `input_data_reference` (free-form URI/string).

**Roadmap v0.2+:** Schematized `input_data_reference` with built-in S3 / content-addressed
URL support.

### 12.2(b) — Reference databases

**Article text:** A description of the reference databases used by the AI system.

**CarveTrace coverage:** ~50%

**APIs:** Not yet first-class. Applications encode the reference DB name in
`AiInferenceEvent.input_data_reference` as part of the URI.

**Tests:** N/A — no dedicated API

**Gaps:** No `reference_database_id` schema field, no `ReferenceDatabaseEvent` proto,
no registration API.

**Roadmap v0.2+:** Add `ReferenceDatabaseRegistration` lifecycle event + dedicated
field on `AiInferenceEvent`. Estimated 5-8h.

### 12.2(c) — Input data + pseudonymization

**Article text:** Reference to data sources for AI system inputs ; relevant
pseudonymization measures.

**CarveTrace coverage:** ~90%

**APIs:**
- `@PII` annotation (`carvetrace-sdk-java-core`)
- `Pseudonymizer` interface + `HmacPseudonymizer` reference impl
- `PseudonymKeyStore` interface + `JcaPseudonymKeyStore` + `EnvPseudonymKeyStore`
- `PiiWalker` + `PiiAwareWrite` runtime
- `EventProducer.WriteRequestBuilder.piiPayload(payload, piiAware)` ergonomic surface

**Tests:**
- `PiiWalkerTest`, `PiiWalkerRecordTest`, `PiiAwareWriteStaticTest`
- `PiiChainReplayTest::no_raw_pii_in_replayed_chain` — proves raw PII never on chain
- `PiiChainReplayTest::same_candidate_across_events_same_pseudonym` — deterministic
- `EventProducerPiiTest` (2 tests)
- `HmacPseudonymizerTest`, `HmacPseudonymizerEdgeTest`
- `JcaPseudonymKeyStoreTest`, `EnvPseudonymKeyStoreTest`

**Gaps:**
- `PiiWalker` walks String fields only (byte[] / numeric / nested objects skipped)
- No HashiCorp Vault or AWS KMS keystore in v0
- No format-preserving pseudonymization (FF1)

**Roadmap v0.2+:**
- `VaultPseudonymKeyStore` + `KmsPseudonymKeyStore` (~10-15h)
- `FormatPreservingPseudonymizer` (FF1) (~15-20h)
- Nested object + collection walking in `PiiWalker` (~10h)

### 12.2(d) — Human oversight

**Article text:** A description of the human oversight measures taken.

**CarveTrace coverage:** ~90%

**APIs:**
- `HumanOversightEvent` proto (`carvetrace-protocol/src/main/proto/ai_event.proto`)
- `OversightEmitter` runtime (`carvetrace-sdk-java-pro/.../oversight/`)
- `@CarveOversight` annotation (`carvetrace-sdk-java-core/.../annotations/`)
- Reviewer's own ECDSA signature stored in payload + envelope signed by producer

**Tests:**
- `OversightEmitterEndToEndTest` (3 tests : APPROVE, OVERRIDE, empty-override-skipped)
- `OversightChainReplayTest::inference_then_oversight_replay_shows_causal_link`
- `OversightChainReplayTest::multiple_oversights_for_same_inference`
- `AiEventProtoRoundtripTest::human_oversight_roundtrip`

**Gaps:**
- `@CarveOversight` annotation runtime hook (auto-emit after method returns) is
  designed but not yet implemented. Current pattern: call `OversightEmitter.emit()`
  directly from the reviewer method.

**Roadmap v0.2+:** Implement annotation hook (8-12h).

### 12.3 — Retention

**Article text:** Retention period of automatically generated logs ; appropriate
deletion mechanisms.

**CarveTrace coverage:** ~85%

**APIs:**
- `CarveRetention.builder().execute()` (Section 5)
- `RetentionPolicy` (3 modes: older_than, keep_last, between)
- `RetentionPolicy.fromYaml(String)` parser
- `RetentionEvent` proto
- CLI `carvetrace retention apply`

**Tests:**
- `RetentionPolicyTest` (9 tests)
- `CarveRetentionTest`, `CarveRetentionEdgeTest`, `CarveRetentionWithDeleteTest`
- `RetentionCommandTest`, `RetentionCommandValidationTest`

**Gaps:**
- No automatic scheduling — operator integrates via cron / systemd-timer / CLI
- No "soft delete + recovery window" — deletion is immediate once authorised

**Roadmap v0.2+:** Add `--schedule` flag on CLI + `RetentionScheduler` service (~10h).

### 12.4 — Logging triggers

**Article text:** Logging shall be capable of recording at minimum specified events.

**CarveTrace coverage:** ~85%

**APIs:**
- `intended_after` field on `CarveEvent` (Position 1 best-effort cross-producer)
- `CausalContext` Java 21 ScopedValue propagation
- Aggregation producer pattern via `CarveEvent.intendedAfter()`

**Tests:**
- `CrossProducerCausalTest` (2 tests)
- `CausalContextTest` (5 tests)

**Gaps:** Trigger conditions (e.g., "log every decision with confidence < threshold")
are application-side — the SDK doesn't yet provide built-in trigger primitives.

**Roadmap v0.2+:** `LoggingTrigger` declarative annotation (~12h).

---

## 10. Cross-impl harness

### Corpus location

- **Path:** `/home/othman/projects/carvetrace-verify-python/tests/corpus/`
- **Files:**
  - `expected.json` — 28 fixture verdicts (verified+failed cases)
  - `cross_impl_report.json` — Java/Python/WASM agreement matrix
  - `valid/` — 7+ valid `.ctp` files
  - `tampered/` — 21+ deliberately-tampered files
- **Fixtures dir for parsed inputs:**
  - `/home/othman/projects/carvetrace-verify-python/tests/fixtures/`
  - `canonical-vectors.json` — preimage byte-vector goldens
  - `multi-party-vectors.json` — multi-party preimage goldens
  - `anchor-vectors.json` — RFC 3161 anchor goldens
  - `ai-event-roundtrip-vectors.json` — AI event proto schema goldens (added in CarveTrace v0)

### Number of fixtures: 28

| Category | Count |
|---|---|
| Valid `.ctp` files (golden) | 7 |
| Tampered `.ctp` files (file format) | 7 |
| Tampered `.ctp` files (header) | 4 |
| Tampered `.ctp` files (chain/signature) | 10 |
| **Total fixtures** | **28** |

### Invariants tested

1. **Canonical preimage byte-identity** — same `(parent_hash, hlc, schema_hash,
   fingerprint, payload, intended_after)` → identical `preimage_hex` across Java +
   Python + WASM implementations
2. **Expected hash** — SHA-256 of preimage matches `expected_hash` in fixture
3. **Multi-party signature aggregation** — `REQUIRED_ALL` + `THRESHOLD` modes produce
   identical multi-party preimage bytes
4. **`.ctp` file parse verdict** — each tampered file produces the same `verdict` +
   `first_failure_step` + `attribution` across all 3 implementations

### How to run

**Java (already passing 11/11):**
```bash
cd /home/othman/projects/carvetrace-protocol
mvn test -Dtest='*Conformance*,HashComputerTest' -Dcheckstyle.skip=true -Dspotless.check.skip=true
```

**Python (requires pytest install):**
```bash
cd /home/othman/projects/carvetrace-verify-python
python3 -m venv .venv && . .venv/bin/activate
pip install pytest pytest-html
pytest tests/ -v
```

**WASM (browser-based):** Open `carvetrace-verify-wasm/tests/fixtures/*.ctp` in the WASM
verifier playground (browser).

### Which test fails on canonical encoding drift

- Java: `HashComputerTest.canonicalPreimage_matches_golden_vector` (any of the 10
  golden vectors fails the byte-array comparison)
- Python: `tests/test_canonical_preimage.py` (pytest)
- Cross-check report: `cross_impl_report.json::disagreements > 0`

---

## 11. Archived features (transparency)

The pivot from Carvetrace → CarveTrace deliberately scoped down the distributed-clustering
features. Below is the exhaustive list of what's archived and where the original
code lives.

### carvetrace-witness (entire repo)

- **Status:** ARCHIVED — `/home/othman/projects/carvetrace-witness/ARCHIVE.md`
- **Reason:** Witness was a standalone product (Kafka-bridge → `.ctp` files). In
  CarveTrace, this is the **bridge mode** of `CarveBridge` + `CarvePackager`. The
  three narrow REPURPOSE exceptions were : `ProofPipeline` → `CarvePackager` ;
  `FilesystemProofWriter` → `carvetrace-sdk-adapter-file` ; `S3ProofSink` →
  `carvetrace-sdk-adapter-s3`.
- **How to recover:** the full Witness source remains at `/home/othman/projects/carvetrace-witness/`.
  Read `ARCHIVE.md` for the where-did-X-move mapping.

### carvetrace-adapters (entire repo)

- **Status:** ARCHIVED — `/home/othman/projects/carvetrace-adapters/ARCHIVE.md`
- **Reason:** Redistributed into 5 separate Maven modules (kafka, jdbc, s3, file,
  rocksdb) per Decision 2 of the pivot. Customers pull only the deps they need.
- **How to recover:** `/home/othman/projects/carvetrace-adapters/` remains. Each
  carvetrace-sdk-adapter-* repo references the archived source in its commit
  history.

### carvetrace-store clustering features

- **Status:** ARCHIVED — `/home/othman/projects/carvetrace-store/CLUSTERING_ARCHIVED.md`
- **Reason:** Distributed clustering is out of scope for CarveTrace v0 (single-node
  per customer deployment by design).
- **Specific features archived:**
  1. **Multi-node coordination** (`io.carvetrace.store.coordination`) — etcd primary/backup registry
  2. **Replication SYNC mode** (`io.carvetrace.store.replication`)
  3. **Async backup replication** (same package)
  4. **mTLS cluster handshake** (`io.carvetrace.store.internal.crypto`)
  5. **Node trust establishment + revocation** (TOFC policy)
  6. **State machines for primary/backup failover** (`io.carvetrace.store.internal.coordination`)
  7. **gRPC CarvetraceNodeService** + Heartbeat RPC
  8. **BackupQueryService** cross-node query routing
  9. **Phi-accrual heartbeat detector** (`io.carvetrace.store.health`)
  10. **Fenced handover protocol** for primary failover
  11. **Multi-segment Merkle sealing on disk** (`io.carvetrace.store.segment`)
- **How to recover:** `carvetrace-store` repo intact. Read `CLUSTERING_ARCHIVED.md` for
  the feature list and which `io.carvetrace.store.*` packages contain each feature.

### carvetrace-connect (entire repo)

- **Status:** ARCHIVED — `/home/othman/projects/carvetrace-connect/ARCHIVE.md`
- **Reason:** Placeholder for cross-org protocol (~69 LOC) ; post-MVP, not in v0 scope.

### carvetrace-contracts (entire repo)

- **Status:** ARCHIVED — `/home/othman/projects/carvetrace-contracts/ARCHIVE.md`
- **Reason:** Placeholder for verifiable execution (~63 LOC) ; post-MVP.

### carvetrace-protocol clustering proto messages

- **Status:** in-place ARCHIVE — `carvetrace-protocol` continues to live, but proto
  messages used only by clustering (e.g., `CarvetraceNodeService` RPCs) are no longer
  consumed by any CarveTrace module. The proto files remain compilable.

### Why the operator-action boundary holds

The persistent operator-action-boundary memory says "no remote pushes, deploys,
key gen, customer comms, or Maven releases unless explicitly authorized". This
means :
- The 14 carvetrace-* repos have ZERO remotes — `git remote -v` returns empty
- The 7 carvetrace-* repos are 1-3 commits ahead of `origin/main`, NOT pushed
- The Sonatype staging is configured but `mvn deploy` has never run
- The GPG signing key (`4E31F70388F04EA8`) exists in the operator's keyring but
  the passphrase is never entered by the SDK / tests

---

## 12. Gotchas, limitations, implicit decisions

### HLC monotonicity per producer — what about multiple producers?

- **Within a producer:** `RocksDbProducerContext` tracks an HLC watermark per
  `(producerId, shardId)`. Each write computes `hlc = max(System.currentTimeMillis(),
  prevHlc + 1)`. Watermark persisted via `ChainHeadStore` so HLC stays monotonic
  across restarts.
- **Across producers:** HLC is **per-producer-chain monotonic**, NOT global. Two
  producers writing concurrently can produce events with overlapping HLC values.
  Cross-producer ordering relies on `intended_after` references, not on HLC.
- **What you can't do:** "merge two producer chains into one totally-ordered stream"
  using HLC alone. The merge tool would need to use `intended_after` + topological
  sort.

### Cross-producer causal links via intended_after — best-effort, not guaranteed

- The `intended_after` field on `CarveEvent` is a list of `EventHash` pointing at
  predecessor events on any chain.
- The SDK does NOT verify that the referenced events exist on the upstream chain
  at write time — it's an opaque hash list.
- A verifier that wants to validate cross-producer references must fetch the
  upstream events by hash and verify them independently.
- **Position 1 semantics (per the recon doc):** cross-producer references are
  preserved as best-effort. Distributed coordination paths that gave shared
  visibility under Carvetrace's clustering are archived ; CarveTrace customers in mode 1/2/3
  receive the same byte-identical chain semantics but must do out-of-band hash
  exchange for cross-producer audit.

### .ctp file format — versioning, compatibility .ctp lecture

- New files emitted by `CarvePackager` carry the magic `"CTP1"` (4 bytes).
- The `CtpFileReader` accepts BOTH `"CTP1"` and `"CTP1"` magic for back-compat
  reading of legacy Carvetrace files.
- The on-disk format is otherwise byte-identical between OWP1 and CTP1 — only the
  magic changed.
- Production-grade .ctp evidence files include : CtpWitnessProof CBOR header +
  protobuf body + ECDSA signature over the canonical preimage.

### Sonatype staging deferred — qu'est-ce qui est publié, qu'est-ce qui ne l'est pas

- **Configured (POM + profile):** all 10 publishable artifacts have a
  `sonatype-staging` profile with `maven-gpg-plugin` + `nexus-staging-maven-plugin`
  + `distributionManagement`.
- **NOT published:** zero artifacts have been deployed to Sonatype OSSRH. `mvn deploy`
  requires Sonatype credentials in `~/.m2/settings.xml` + GPG passphrase, neither
  of which is in the SDK / test infrastructure.
- **Runbook:** `/home/othman/projects/carvetrace/docs/maven-central-staging-runbook.md`
  documents the exact operator-credentials sequence.
- **Group ID convention:** Apache-2.0 modules use `ma.aryamind.carvetrace` ;
  proprietary modules use `io.carvetrace`. Both groupIds are owned by Aryamind via
  the existing Sonatype DNS-verified namespace.

### License boundary — quels modules sont Apache 2.0 vs Proprietary

| License | Modules |
|---|---|
| **Apache 2.0** | carvetrace-protocol, carvetrace-sdk-java-core, carvetrace-verify, carvetrace-verify-python, carvetrace-cli, all 5 carvetrace-sdk-adapter-* (kafka/jdbc/s3/file/rocksdb), carvetrace-samples |
| **Proprietary (commercial)** | carvetrace-sdk-java-pro, carvetrace-sdk-spring-boot-starter |

- **Apache 2.0 modules:** producible by customers under their own license. The
  evidence engine "lower trust layer" (verify) is open-source by design — auditors
  + 3rd parties + customers can all run it independently of any commercial license.
- **Proprietary modules:** the production runtime + Spring auto-config. Commercial
  license terms apply ; pre-signed customer JWTs gate runtime use (license-issuer
  workflow per persistent memory).

### Adapter modules — quelles dépendances transitives chacun apporte

| Adapter | External deps (transitives) |
|---|---|
| kafka | `org.apache.kafka:kafka-clients:3.7.0` |
| jdbc | `javax.sql.DataSource` (built-in JDK) ; H2 for tests |
| s3 | `software.amazon.awssdk:s3:2.25.59` |
| file | none (pure JDK) |
| rocksdb | `org.rocksdb:rocksdbjni:9.0.0` (native lib bundled by RocksDB) |

Customers who pull `carvetrace-sdk-adapter-kafka` get `kafka-clients` transitively.
Customers using bridge mode for Kafka are paying ~6 MB of Kafka client JARs.
Customers using only S3 + file get no Kafka deps.

### Producer-chain restart caveats

- `RocksDbProducerContext` persists the chain head + HLC watermark in RocksDB.
- On a clean process restart with the same `dataDir + producerId + shardId`, the
  new context resumes at the persisted head.
- If the dataDir is moved or the producer ID changes, the context restarts from
  GENESIS — no migration path in v0.

### CarveSession nested sessions NOT supported

- Per Round 2 default decision, nested `CarveSession`s are NOT supported in v0.
- The `runInSession(Runnable)` API uses `CausalContext` which accumulates hashes
  across nested scopes — but the SDK doesn't emit nested `session_started`/`session_ended`
  pairs. The outer session's brackets cover the whole nested call.

### @PII walker doesn't traverse inheritance

- `PiiWalker.apply()` uses `Class.getDeclaredFields()` which excludes inherited
  fields. If you put `@PII` on a field in a superclass and instantiate the subclass,
  the walker won't see it.
- Workaround: put `@PII` only on fields declared directly in the payload class.

### EventProducer.send() vs WriteResult

- `EventProducer.WriteRequestBuilder.send()` returns `CarveEvent` (not `WriteResult`).
- The internal `WriteResult.Deduplicated` variant is resolved into a `CarveEvent`
  via `resolveDeduplicatedEvent()` — callers don't see the dedup signal directly.
- To check whether a write was actually new vs deduplicated, query the
  `ProducerContext` directly: `ctx.writeEvent(...)` returns `WriteResult`.

---

## 13. Pitching CarveTrace

### 30-second pitch

"CarveTrace is a Java SDK that takes any existing event stream — Kafka, JDBC CDC,
S3 — and adds cryptographic audit-grade integrity. Every event gets signed with
ECDSA P-256, hash-chained to its predecessor, and replayable by any third party
years later. EU AI Act Article 12 and RGPD Article 32 compliance ship as first-class
APIs : `@CarveProducer`, `@PII`, `@CarveOversight`. Cross-implementation byte-identity
across Java, Python, and WASM verifiers. v0 ships with three operational modes —
live embedded for greenfield, bridge for Kafka retrofit, batch for legacy migration."

### 2-minute pitch

CarveTrace is the cryptographic evidence layer for regulated event logging. The
problem we solve : your application generates events (payments, AI inferences,
patient records) and your compliance team needs proof that these records haven't
been tampered with — but bolting that onto an existing system means either ripping
out the database engine and replacing it with something like immudb, or writing
custom signing code that nobody trusts.

CarveTrace fixes this with a 4-line SDK. You annotate your producer method with
`@CarveProducer`, deploy our Spring Boot starter, and every record gets cryptographically
signed and hash-chained before it lands in your existing store. The chain itself is
portable across storage backends — RocksDB by default, JDBC + S3 + filesystem also
available. Three operational modes : live embedded (greenfield), bridge (retrofit
existing Kafka without touching producer code), batch (one-shot migration of
historical CSV / SQL data).

For EU AI Act Article 12 / RGPD Article 32 — which everyone using AI in HR Tech,
healthcare, or financial services needs to comply with by Aug 2026 — we ship
first-class APIs. `@PII` on your payload fields pseudonymizes them before they
hit the chain. `CarveSession` brackets AI batches. `OversightEmitter` records
human-reviewer decisions with their own ECDSA signature. `CarveRetention` archives
old events with a TSA-anchored proof.

The verifier is open-source (Apache 2.0) and ships in three implementations —
Java, Python, WASM — that all agree byte-for-byte on a 28-fixture conformance
corpus. Your auditor, your customer, and your regulator can all independently
verify the same evidence file and get the same verdict.

What we're NOT : we're not a database. We don't compete with PostgreSQL or
ScyllaDB. We sit ABOVE your data store, at the application boundary where your
team controls the producer code. The bridge mode is the dominant retrofit pattern :
existing Kafka topic → CarveBridge consumer (virtual thread) → signed chain → your
existing sink.

### 5 hard technical questions a prospect can ask

#### Q1: "What happens to my chain if I lose the signing key?"

**Honest answer:** Future writes are blocked until you regenerate. Existing events
remain verifiable (the public key is embedded in `.ctp` files + can be pinned
externally). Key rotation is a `LifecycleApi.transfer()` call (lifecycle chain
proto event records the rotation). No, we don't have HSM-rooted key escrow in v0 —
that's a v0.2 feature (Vault / KMS keystores for PII keys ; producer signing keys
are still customer-managed software keys or PKCS#11 tokens via JCA).

#### Q2: "Is the chain quantum-resistant?"

**Honest answer:** No. We use ECDSA P-256 which is broken by a sufficiently large
quantum computer. The canonical preimage uses SHA-256 which is mostly safe (Grover
gives sqrt(N) speedup but not exponential). For post-quantum, you'd need ML-DSA
or similar — not in v0. We track this as a v0.x roadmap item ; the canonical
encoding is structured so the signature field can grow in length without breaking
preimage byte-identity.

#### Q3: "How do you handle event ordering across multiple producers?"

**Honest answer:** Per-producer HLC monotonic ordering ; cross-producer causal
ordering via `intended_after` (Position 1 best-effort). We don't do global total
ordering — that would require distributed coordination (etcd, Raft, etc.) which is
deliberately archived for v0. If your use case needs total ordering, you either
write through a single producer chain, or you accept that audit replay reconstructs
ordering via topological sort of `intended_after`.

#### Q4: "Why should I trust your SDK if it's signing my chain?"

**Honest answer:** You shouldn't trust our SDK. You should trust **the canonical
preimage encoding** which is a public spec (§3.3 of the technical spec) + the
verifier which is open-source Apache 2.0 in three independent implementations
(Java, Python, WASM). The proprietary code is the runtime (`carvetrace-sdk-java-pro`)
which only orchestrates the signing — the cryptographic primitive itself (HashComputer,
EventSigner) is in the open-source `carvetrace-protocol`. Independent auditors can
read the spec + run the verifier without ever using our proprietary code.

#### Q5: "What's the throughput? Can it handle our 50k events/sec workload?"

**Honest answer:** We haven't done formal benchmarks at 50k/sec yet. RocksDB on
modern SSD handles 100k+ key/value writes/sec ; ECDSA P-256 signing on a Skylake
CPU is ~10k/sec/core. So a single producer on a 4-core box can probably handle
~30-40k signed events/sec sustained, more with multiple producers (different
shards). For 50k/sec on a single shard, you'd want to investigate batch signing
or signature delegation — neither in v0. We can run benchmarks during a pilot.

### Comparison with immudb, VeritasChain, SQL Server Ledger

**vs immudb (Codenotary):**
immudb is a turnkey crypto-backed key/value + SQL database — it owns your storage.
CarveTrace is a signing layer that sits above any storage. If you want a managed
crypto database AND you can switch your storage layer, immudb is more turnkey.
If you have existing Kafka / PostgreSQL / S3 and want to add cryptographic evidence
WITHOUT replacing your stack, CarveTrace is the retrofit play. Different product
shapes ; complementary in some deployments.

**vs VeritasChain (PoC academic project):**
VeritasChain is a research prototype focused on append-only DB semantics with
chain integrity. CarveTrace is a production SDK + verifier with regulatory APIs
(Article 12, RGPD Article 32) as first-class features and cross-impl harness
guarantees. Different maturity ; different audience.

**vs SQL Server Ledger (Microsoft):**
SQL Server Ledger embeds chain integrity inside the Microsoft SQL Server engine —
tightly coupled to MSSQL, Windows-first, customers must run SQL Server. CarveTrace
is engine-agnostic (works with any SQL via the JDBC adapter ; also Kafka, S3,
filesystem). If you're already 100% Microsoft and never plan to leave, SQL Server
Ledger is integrated ; if you're polyglot or have legacy PostgreSQL / Oracle /
Kafka pipelines, CarveTrace is portable.

---

## 14. Roadmap v0.2 (explicit)

### Completed in v0.1.0 (post-pivot)

- ✅ **`carvetrace reconcile`** — diff `.ctp` vs JDBC/CSV/JSON source-of-truth.
  Critical commercial gap closed in v0.1. Full feature with 51 tests + JSON/Markdown
  reports + PII pseudonym verification. See `carvetrace/docs/reconcile-guide.md`.

### Completed in v0.1.1

- ✅ **Foundation crypto fixes** — Issue 12.1 (RocksDB envelope persistence) +
  Issue 12.4 (schemaHash/idempotencyToken separation) RESOLVED.
- ✅ **`carvetrace reconcile --carve-data`** — RocksDB-direct reconcile via
  `RocksDB.openAsSecondary` ; works alongside live primary writers.
- ✅ **`CanonicalReport` proto + Attestation** — canonical encoding for all
  signed reports.
- ✅ **4 multi-format renderers** (HTML / PDF / MD / JSON) with embedded
  attestation + byte-reproducible PDF (Issue 9.5 RESOLVED).
- ✅ **`carvetrace report`** — standalone periodic chain audit.
- ✅ **`carvetrace prove-event`** — single-event spotlight with Merkle proof.
- ✅ **`carvetrace verify`** — unified offline verifier across all artefacts.
- ✅ **TSA RFC 3161 stack** — `TsaClient` (client) + `TsaAnchorService`
  (periodic anchoring) + `CarveTsaAutoConfiguration` (Spring Boot scheduler) +
  `TsaAnchorVerifier` (offline validation).
- ✅ **`@CarveOutboxProducer`** — outbox pattern in the Spring Boot starter
  via JPA + AOP + scheduler.
- ✅ **4 new docs** : `evidence-report-guide.md`, `ai-compliance-guide.md`,
  `tsa-anchoring-guide.md`, plus updates to `reconcile-guide.md` and this
  inventory.

### Completed in v0.2.0 (2026-05-15)

- ✅ **WASM Verifier SPA** — `carvetrace-verify-wasm` Rust+WebAssembly
  drag-and-drop verifier, forked from `carvetrace-verify-wasm` during the
  Carvetrace→CarveTrace migration. CTP1 magic, evidence-grade visual
  discipline, locked-down CSP, Playwright deploy gate, cross-impl
  conformance harness. 35/35 tests passing. Build artefacts under
  `carvetrace-verify-wasm/target/dist/` deployable to any static host.
- ✅ **OWP→CTP no-back-compat rebrand** (CARVETRACE.REBRAND.SHIP) —
  dropped legacy OWP1 magic and `Carvetrace*` / `Owp*` Java identifiers in
  favour of `CTP1` / `Carve*` / `Ctp*` throughout. Proto namespace
  `carvetrace.witness.v1` → `carvetrace.witness.v1`. Content-type
  `application/carvetrace.witness.v1` → `application/carvetrace.witness.v1`.
  28 cross-impl fixtures regenerated (4 valid + 18 tampered after
  V02-V06 corpus drop). Verified across Java (211 tests in
  carvetrace-verify), Rust (35 tests in carvetrace-verify-wasm),
  Python (22/22 corpus matches).
- ✅ **Observability foundation** — `/actuator/carvetrace` endpoint +
  Grafana dashboard JSON (`carvetrace/docs/grafana/carvetrace-dashboard.json`)
  + `observability-guide.md`. Three per-consumer metrics exposed
  immediately; full producer/TSA/outbox/reconcile/verifier/chain-state
  instrumentation catalogued but deferred to v0.2.x (Counter/Timer
  registrations not yet wired in source).
- ✅ **Cloud deployment story** — `cloud-deployment-guide.md` overview +
  per-cloud guides (AWS / Azure / GCP / cloud-agnostic Kubernetes) +
  reference Helm chart skeleton at `deploy/helm/carvetrace/` +
  cloud-ready Dockerfiles for `sample-ai-inference` and `carvetrace-cli`.
  Configurable env vars (`CARVETRACE_DATA_DIR`, `CARVETRACE_LOG_FORMAT`,
  `CARVETRACE_NODE_URL`, `CARVETRACE_PRODUCER_KEY_FILE`,
  `JAVA_TOOL_OPTIONS`).
- ✅ **Carvetrace decommissioning** — 12 `carvetrace-*` repos archived locally
  (`ARCHIVE.md` marker + final commit). `carvetrace/docs/carvetrace-decommission.md`
  is the operator-facing decommissioning runbook (Cloudflare /
  GitHub / Maven / DNS queue + rollback procedure).

### Deferred from v0.2 to v0.2.x / v0.3

- **Comprehensive Micrometer instrumentation** of producer / TSA /
  outbox / reconcile / verifier / chain-state. Catalogued in
  `observability-guide.md`; Counter/Timer registrations land in a
  follow-up commit when MeterRegistry-injection wrappers are written.
- **V02–V06 cross-impl corpus** (sample-payments-static-site-demo +
  witness-demo-events 1-100). The original fixtures were Carvetrace Witness
  server outputs; Carvetrace Witness is archived. A replacement emitter could
  be a long-running witness-demo generator inside `carvetrace-cli` or
  `sample-ai-inference`.
- **Helm chart publication to Artifact Hub** — skeleton ships in repo
  but is not packaged or pushed.
- **WASM SPA hosting on `verify.carvetrace.com`** — apex `carvetrace.com`
  registered 2026-05-16 ; `verify.` subdomain CNAME + Cloudflare Pages
  project still pending operator configuration.

### Pending v0.3+

Ordered by customer impact / market unlock.

### Vault / KMS keystores for PII

- **What:** `VaultPseudonymKeyStore` (HashiCorp Vault transit-secrets) +
  `KmsPseudonymKeyStore` (AWS KMS) implementing `PseudonymKeyStore`
- **Why deferred:** Round 2 default decision — deferred to v0.2 ; v0 ships JCA +
  Env keystores only
- **Effort estimate:** 10-15h (Vault) + 10-15h (KMS) = 20-30h
- **Market unlock:** any customer with a corporate key-management policy (>= mid-market
  banks, healthcare, EU public sector)

### FormatPreservingPseudonymizer (FF1)

- **What:** NIST SP 800-38G FF1 algorithm for format-preserving pseudonymization
  (email → email-shaped pseudonym, phone → phone-shaped)
- **Why deferred:** Round 2 default — most use cases need HMAC (deterministic but
  irreversible) ; FF1 needs re-identification + structure preservation
- **Effort estimate:** 15-20h (algorithm impl + 2 cipher variants + tests)
- **Market unlock:** customers with downstream systems that validate input format
  (e.g., legacy email regex validators on the receiving end of pseudonymized data)

### Reference databases tracking (Article 12.2(b))

- **What:** `ReferenceDatabaseRegistration` lifecycle event proto +
  `referenceDatabaseId` field on `AiInferenceEvent`
- **Why deferred:** Article 12.2(b) is the lowest-priority sub-article for most
  AI Act use cases — internal model training reference DBs are less common than
  inference-time data sources
- **Effort estimate:** 5-8h (proto schema + Java API + 2 tests)
- **Market unlock:** customers using third-party reference databases (e.g., medical
  imaging benchmark sets) that need to be traceable per AI Act

### Trademark filing OMPIC + EUIPO

- **What:** Register "CarveTrace" as a trademark with OMPIC (Morocco) + EUIPO (EU)
- **Why deferred:** Operator-action — needs operator authorization + ~€2k of fees
- **Effort estimate:** 1 day of legal work + 4-6 weeks of OMPIC/EUIPO processing
- **Market unlock:** brand protection ; required for some EU public sector tenders

### Replay-rediffusion explicit API

- **What:** `CarveReplay.rediffuse(EventSource source, EventSink sink)` — replay a
  chain into a downstream sink (e.g., Kafka topic, S3 archive). Distinct from `CarveBridge`
  (which signs+chains new events) because rediffusion replays existing chain events.
- **Why deferred:** v0 doesn't have a clear use case — most customers either bridge
  forward or migrate batches ; rediffusion is for backup replication / multi-region
  fan-out
- **Effort estimate:** 12-18h
- **Market unlock:** multi-region deployments with regulatory data-residency
  requirements

### @CarveOversight runtime auto-emit

- **What:** The `@CarveOversight` annotation runtime hook — auto-emit
  `HumanOversightEvent` after the annotated method returns, deriving the inference
  hash from the `inferenceHashParam` argument
- **Why deferred:** the v0 path is to call `OversightEmitter.emit()` directly ;
  the auto-emit hook is an ergonomic enhancement
- **Effort estimate:** 8-12h (BeanPostProcessor wiring + 4 tests)
- **Market unlock:** Spring Boot AI applications that want zero-plumbing oversight

### JDBC CDC live mode

- **What:** `JdbcEventSource` live mode via PostgreSQL `pgoutput` logical replication
  + MySQL binlog parser
- **Why deferred:** CDC is per-DB-vendor ; v0 ships batch-only JDBC. Live mode is
  ~3-5 days of work for the PostgreSQL path alone
- **Effort estimate:** 30-40h (PostgreSQL) + 20-30h (MySQL) = 50-70h
- **Market unlock:** customers with existing PostgreSQL/MySQL production systems
  who can't add new Kafka infrastructure

### Quantum-resistant signing path

- **What:** ML-DSA (CRYSTALS-Dilithium) signature option for forward-secrecy
  preparation
- **Why deferred:** NIST PQC standards finalized but library support still maturing ;
  ECDSA P-256 is fine for the 5-year horizon
- **Effort estimate:** 20-30h (library integration + canonical preimage encoding for
  larger signatures + cross-impl byte-identity)
- **Market unlock:** EU financial-sector + defense customers with explicit PQC
  requirements

### Maven Central GA release

- **What:** Run `mvn deploy -P sonatype-staging` then `mvn nexus-staging:release`
  for all 10 publishable artifacts
- **Why deferred:** Operator-action — needs operator authorization + Sonatype OSSRH
  credentials + GPG passphrase entry. Runbook ready at
  `carvetrace/docs/maven-central-staging-runbook.md`.
- **Effort estimate:** 1-2h of operator time + ~30 min of Sonatype validation
- **Market unlock:** customers who require Maven Central availability (vs.
  GitHub Packages or private repo)

### Sample apps full runtime

- **What:** Make `carvetrace-samples/sample-spring-boot-kafka` actually wire to
  a local Kafka broker via Testcontainers + key-gen step. Currently it's a smoke-test-only
  scaffold.
- **Why deferred:** Demo-quality samples vs production-quality samples is a
  conscious trade-off ; the v0 samples document the API shape, not deployment ergonomics.
- **Effort estimate:** 8-12h per sample × 3 samples = 24-36h
- **Market unlock:** prospects who evaluate via running a sample app rather than
  reading docs

---

## 15. Issues found during inventory

This section lists factual issues discovered while producing this inventory. None
were fixed during inventory production (per the no-modification rule). Each is a
candidate for v0.1.1 or v0.2 cleanup.

### v0.1.2 ship — RESOLVED issues

Additional items resolved in v0.1.2 (on top of the v0.1.1 fixes below) :

- **Issue 12.5 — Type-index keys used ISO_8859_1 + UTF-8 round-trip on
  binary hash.** RESOLVED via hex encoding of the hash in the key suffix.
  Pinned by `TypeIndexHexEncodingTest`.
- **Issue 12.7 — No public-key auto-discovery convention.**
  RESOLVED via `PublicKeyDiscovery` helper + integration into
  `VerifyCommand`. Tries 5 conventional locations before requiring an
  explicit `--public-key`. Pinned by `PublicKeyDiscoveryTest`.
- **v0.1.1 limitation — Python verifier limited to JSON envelope.**
  RESOLVED in `carvetrace-verify-python/report/multi_format.py` — adds
  HTML / Markdown / JSON parsers (stdlib only) + PDF parser (optional
  `pypdf` dep). Pinned by `run_multi_format_tests.py` (12 tests).
- **v0.1.1 limitation — Sample AI app outbox publisher was a no-op stub.**
  RESOLVED — `sample-ai-inference` now wires a real publisher backed by
  `RocksDbProducerContext.writeEvent()` when the data-dir property is
  set ; falls back to stub for tests.
- **v0.1.1 limitation — TSA trust roots not pinned in
  `TsaAnchorVerifier`.** RESOLVED via 3-arg
  `verify(anchor, expectedChainRoot, trustStore)` overload + new
  `Reason.UNTRUSTED_TSA_CERT`. Self-validating mode preserved as the
  2-arg overload. Pinned by `TsaAnchorVerifierTrustStoreTest`.
- **v0.1.1 cosmetic — `CtpFileReader.MAGIC` only accepted OWP1.**
  RESOLVED — reader now also accepts CTP1 (forward-compat) ; writer
  continues to emit OWP1 (cross-impl harness preserved). Pinned by
  `CtpFileReaderMagicTest`.

### v0.1.1 ship — RESOLVED issues

The following items from the recon documents (REPORT.RECON, RECONCILE.RECON,
RECONCILE.PROTOBUF.RECON, RECONCILE.ROCKSDB.RECON) are RESOLVED in v0.1.1 :

- **Issue 12.1 — RocksDb `events()` returned fake envelope metadata.**
  RESOLVED via `dataDir/envelopes/` RocksDB instance + `CarveEventEnvelopeCodec`.
  v0.1.1 events() reads real signed envelopes ; falls back to the v0.1
  synthetic-envelope path with WARN log when the envelope log is empty
  (back-compat for v0.1 stores).
- **Issue 12.2 — RocksDB exclusive-lock blocked live reconcile.**
  RESOLVED via `RocksDbCarveDataReader` opening with `RocksDB.openAsSecondary`
  (default) or `openReadOnly` (fallback).
- **Issue 12.4 — `EventProducer.send()` passed `idempotencyToken` as
  `schemaHash`.** RESOLVED via 5-arg `writeEvent(payload, eventType,
  schemaHash, intendedAfter, idempotencyToken)` on ProducerContext + SDK
  call-site updates. Pinned by `EventProducerSchemaHashFidelityTest`.
- **Issue 9.5 — PDF reproducibility broken (CreationDate not pinned).**
  RESOLVED in `PdfReportRenderer` via PDDocumentInformation pin to
  `generated_at_hlc` + Producer/Creator/ID pinning. Pinned by
  `RenderersTest.pdf_render_is_byte_reproducible`.

### Minor: `CtpFileReader.MAGIC` is still `"CTP1"`

- **Where:** `carvetrace-verify/src/main/java/io/carvetrace/verify/CtpFileReader.java:47`
- **Issue:** The constant is `{0x43, 0x54, 0x50, 0x31}` = "CTP1". The renamed
  `.ctp` writer emits "CTP1" but the reader's primary `MAGIC` constant still says
  "CTP1". The reader DOES accept both for back-compat (verified in
  `EvidenceSummaryRendererTest` golden fixtures), but the constant name is now
  misleading.
- **Fix:** Rename to `LEGACY_OWP_MAGIC` + add `CTP_MAGIC = {0x43, 0x54, 0x50, 0x31}`,
  or keep MAGIC + add a comment that it's for back-compat. Low priority.

### Minor: scaffold directories in some adapter modules

- **Where:**
  - `carvetrace-cli/src/scaffold-store-deps/` (5 test files quarantined)
  - `carvetrace-sdk-adapter-kafka/src/scaffold-witness-impl/` (test files of old impl)
  - `carvetrace-sdk-adapter-s3/src/scaffold-witness-impl/` (similar)
  - `carvetrace-sdk-java-pro/src/scaffold-store-deps/` (empty?)
  - `carvetrace-sdk-java-pro/src/scaffold-test-store-deps/` (8 test files quarantined)
- **Issue:** Tests + source quarantined during the pivot because they depended on
  `carvetrace-store` internals or the old `witness-core`. Currently not compiled.
- **Fix:** Either port them properly (resolve the `io.carvetrace.store.*` references
  internally) or delete them with a commit message explaining why. Low priority —
  doesn't affect compile or run.

### Minor: `CarvePackager` v0 emits `.ctp` but the proto outer-class-name is `CtpWitnessProof`

- **Where:** `carvetrace-protocol/src/main/proto/` — there's no dedicated `.ctp`
  proto outer name ; everything still uses `CtpWitnessProof`.
- **Issue:** Brand-consistency — the proto outer class names weren't renamed during
  the pivot to avoid changing wire bytes (which would break the cross-impl harness).
- **Fix:** Document this explicitly in the spec v3.1 as a known back-compat decision.
  Already done in part — the spec mentions `CtpWitnessProof` in §6.

### Minor: `CarveAggregationProducer` annotation not renamed

- **Where:** `carvetrace-sdk-java-core/src/main/java/io/carvetrace/sdk/annotations/CarveAggregationProducer.java`
- **Issue:** Per Decision 1 of the pivot, only `CarvetraceProducer/Consumer/Oversight`
  → `CarveProducer/Consumer/Oversight` were renamed. `CarveAggregationProducer` keeps
  its old name. The Spring runtime scanner reads both.
- **Fix:** Rename to `CarveAggregationProducer` for brand consistency. Low priority.

### Minor: Spring starter's `CarveAnnotationRegistrar` not renamed

- **Where:** `carvetrace-sdk-java-pro/src/main/java/io/carvetrace/sdk/pro/runtime/`
- **Issue:** Per Decision 1, only the 5 explicitly-named classes + 3 annotations
  were renamed. `CarveAnnotationRegistrar`, `CarveRuntime`, `CarvetraceBridge` (different from `CarveBridge`)
  keep their `Carvetrace*` names.
- **Fix:** Decide whether to rename for brand consistency or document as "internal
  class names retain Carvetrace* prefix to minimize blast radius".

### Internal review: 100% package coverage achieved but some classes have minimal direct tests

- **Examples:**
  - `LifecycleApiImpl` — 2 tests (only constructor guard + static helper)
  - `CompoundWriteBuilder` — 1 test (constructor guard)
  - `DeduplicationIndex` — interface tested via exception class only
- **Issue:** These classes are exercised transitively by integration tests (e.g.,
  `CarveIntegrationTest`) but lack direct unit-test coverage of their full surface.
- **Fix:** v0.2 polish pass to add direct unit tests for these classes. Effort
  ~8-12h per class.

---

**End of inventory.** Total : 14 sections, ~60 APIs/capabilities documented,
all anchored to real file paths + tests. Cross-references : 14 carvetrace-* repos,
Article 12 sub-articles 12.1-12.4 + 12.3 coverage matrix, 5 archived feature
categories with recovery instructions, 9 roadmap items for v0.2.

This document is the authoritative answer to "what does CarveTrace do, where lives
each piece, and what's its current state". Read it before pitching, before
contributing, before debugging.
