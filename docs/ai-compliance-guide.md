# AI Compliance Guide — EU AI Act Article 12 with CarveTrace v0.1.1

**Status:** v0.1.1 GA. Apache 2.0 (open source) + proprietary (commercial wiring).

## Why CarveTrace for AI Act compliance

EU AI Act Article 12 ("Record-keeping") requires high-risk AI providers to
log decisions in a way that supports post-hoc investigation. The Article does
not prescribe a format — but it does demand that logs be :

- Immutable (or tamper-evident)
- Accessible to providers and competent authorities (Art. 12.3)
- Kept at least 6 months (Art. 12.4)
- Capture process + outcome (Art. 12.2(a))
- Reference the input data (Art. 12.2(c))
- Document human oversight (Art. 12.2(d))

CarveTrace gives AI teams a turnkey way to satisfy all of these with
cryptographic evidence — not just metadata logs. Each model decision
becomes a signed event in an append-only chain ; oversight reviews chain
back to the inferences they reviewed ; periodic reports + spotlight proofs
are auditor-ready PDFs verifiable offline.

## Sub-article mapping

| Sub-article | What it requires | CarveTrace primitive |
|---|---|---|
| 12.1 | Logging exists for the system's lifetime | Persistent chain (RocksDB envelopes/) |
| 12.2(a) | Inference process + outcome | `AiInferenceEvent` proto (model_id, input_data_reference, decision, confidence) signed via `@CarveProducer` / `@CarveOutboxProducer` |
| 12.2(b) | Reference period of operation | Chain HLC bounds + period filtering on reports |
| 12.2(c) | Input data sources | `input_data_reference` field in AiInferenceEvent (URI / hash) |
| 12.2(d) | Human oversight | `HumanOversightEvent` chained via `intended_after` to the inference |
| 12.3 | Accessible to authorities | `carvetrace report` / `prove-event` outputs PDF / HTML / MD / JSON |
| 12.4 | Retention >= 6 months | RocksDB durability + TSA anchors prove the chain existed at time T |

## Pattern : Java AI service with `@CarveOutboxProducer`

```java
@RestController
public class InferenceController {

    private final InferenceService service;

    @PostMapping("/infer")
    public ResponseEntity<InferenceResponse> infer(@RequestBody InferenceRequest req) {
        return ResponseEntity.ok(service.run(req));
    }
}

@Service
public class InferenceService {

    @Autowired AiModel model;

    @CarveOutboxProducer(producerId = "ai-inference", eventType = "ai.inference")
    @Transactional
    public byte[] runAndSign(InferenceRequest req) {
        Decision d = model.infer(req);
        AiInferenceEvent ev = AiInferenceEvent.newBuilder()
                .setModelId(model.id())
                .setModelVersionHash(ByteString.copyFrom(model.versionHash()))
                .setInputDataReference(req.dataRef())   // URI or hash
                .setDecision(d.label())
                .setConfidence(d.confidence())
                .setInferenceHlc(System.currentTimeMillis())
                .build();
        // The aspect persists this byte[] in carvetrace_outbox in the same
        // transaction as any other DB writes the service did. The scheduler
        // picks it up + chains it asynchronously.
        return ev.toByteArray();
    }
}
```

Key points :
- `@CarveOutboxProducer` + `@Transactional` ensures the chain write is
  atomic with the DB write — no half-states where the DB committed but the
  chain didn't see the event.
- The aspect requires the method to return `byte[]` (the canonical
  payload). A future v0.2 will support POJOs with `@PII` annotations.

## Pattern : human oversight chained to inference

```java
@CarveOutboxProducer(producerId = "ai-inference", eventType = "human.oversight")
@Transactional
public byte[] reviewDecision(String inferenceEventHash, OversightAction action, String reviewer) {
    HumanOversightEvent ev = HumanOversightEvent.newBuilder()
            .setReviewedEventHash(ByteString.copyFromHex(inferenceEventHash))
            .setAction(action)               // APPROVE / OVERRIDE / ESCALATE
            .setReviewerId(reviewer)
            .setReviewedAtHlc(System.currentTimeMillis())
            .build();
    return ev.toByteArray();
}
```

Wire `intended_after` so the chain encodes the causal link :
"this oversight event reviewed THAT inference event". The `EventProducer`
fluent builder supports this via `.intendedAfter(EventHash...)` ; for the
outbox path the `OutboxEntry.intendedAfter` BLOB carries the predecessor
hashes.

## Pattern : PII pseudonymization

For inference events that carry PII (candidate names in HR screening, patient
IDs in medical AI), use the `@PII` annotation + `Pseudonymizer` to replace
raw values with deterministic pseudonyms BEFORE bytes hit the chain :

```java
class CandidateScreeningRequest {
    @PII String candidateName;
    @PII String email;
    String roleApplied;
    int yearsExperience;
}

// At inference time :
piiAware.applyTo(request);   // walks @PII fields, swaps with pseudonyms
return request.toCanonicalBytes();
```

The chain stores ONLY pseudonyms ; the original PII never reaches the chain
(RGPD Article 32 compliance). Reconcile / report flows handle the
re-pseudonymization automatically when `--pii-columns` is supplied.

See `carvetrace-sdk-java-core` :

- `com.carvetrace.sdk.pii.Pseudonymizer` (interface)
- `com.carvetrace.sdk.pii.HmacPseudonymizer` (default impl)
- `com.carvetrace.sdk.pii.JcaPseudonymKeyStore` / `EnvPseudonymKeyStore`

## Pattern : Python AI bridge via Kafka

For Python-based AI (PyTorch / TensorFlow inference servers), the recommended
pattern is :

1. Python service emits inference results to a Kafka topic (e.g.,
   `ai-inferences`).
2. A Java `CarveBridge` consumes the topic + signs each event into a
   CarveTrace chain :

```java
@Bean
CarveBridge inferenceBridge(EventProducer producer,
                            KafkaConsumer<String, byte[]> consumer) {
    EventSource src = new KafkaEventSource(consumer, "ai-inferences");
    EventSink sink = ...; // optional downstream
    return new CarveBridge(src, sink, producer);
}
```

The Java bridge handles the SDK signing path ; Python only needs to publish
canonical bytes. This isolation keeps Python services dependency-light + lets
them switch from inference to pure batch without touching the chain code.

## Generating compliance reports

Monthly Article 12 audit :

```bash
carvetrace report \
    --carve-data /var/lib/carvetrace/ai-inference \
    --since 2026-05-01T00:00:00Z --until 2026-05-31T23:59:59Z \
    --signing-key /etc/carvetrace/operator.pem \
    --output may-2026.pdf \
    --format pdf \
    --tsa-anchors-dir /var/lib/carvetrace/tsa-anchors
```

Customer dispute (single decision audit) :

```bash
carvetrace prove-event \
    --carve-data /var/lib/carvetrace/ai-inference \
    --tx-id case-2026-09-001 \
    --tx-id-field caseId \
    --output dispute-evidence.pdf \
    --format pdf
```

Hand the PDF to the auditor / regulator / customer. They verify with
`carvetrace verify` (no internet, no CarveTrace install required beyond
the verify CLI).

## Compliance checklist per sub-article

For each high-risk AI system, verify :

- [ ] **12.1** — RocksDB envelopes/ exists + has events
- [ ] **12.2(a)** — `AiInferenceEvent` schema in use ; reports show
  events with model_id + decision + confidence
- [ ] **12.2(b)** — Reports cover the period of operation
- [ ] **12.2(c)** — Every AiInferenceEvent has a non-empty
  `input_data_reference`
- [ ] **12.2(d)** — `HumanOversightEvent`s chained via `intended_after`
  to the inferences they reviewed (verifiable by walking the chain)
- [ ] **12.3** — Operator can produce a PDF report on demand for any period
- [ ] **12.4** — RocksDB backup strategy in place ; TSA anchors document
  the chain existed at periodic checkpoints

## See also

- `evidence-report-guide.md` — full report flow
- `reconcile-guide.md` — reconcile against external sources
- `tsa-anchoring-guide.md` — time witness configuration
- carvetrace-protocol/.../ai_event.proto — schema definitions
