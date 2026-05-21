# Ingestion semantics — at-least-once + dedup

> Status : adopted 2026-05-21 (SERVICE_MODE Phase 1, decided in Phase 0 RECON).
> Scope : the contract every long-lived CarveTrace ingestion path obeys —
> endpoint-push, the internal buffer, and any future broker-backed source
> (Kafka, RabbitMQ).

## The contract

CarveTrace ingestion is **at-least-once with idempotent dedup**.

The source of truth for "where we are" is the **idempotency index inside the
signed chain** (RocksDB), NOT the broker offset, the endpoint client's
in-flight state, or any external cursor.

Concretely :

- A producer / client / consumer MAY safely retry any write that did not
  return a known result. The retry carries the same `idempotency_token`.
- The chain's dedup gate (`RocksDbProducerContext.writeEvent`) absorbs the
  retry : a second write with a token already in the index returns
  `WriteResult.Deduplicated(existingHash)` without appending. The first
  event's hash is returned.
- Two writes WITHOUT a token are NEVER treated as duplicates of each other.
  Tokenless writes always append.

## Why this works for every source

| Source | Replay trigger | Dedup absorbs it ? |
|---|---|---|
| **REST / gRPC endpoint** | Client retry after timeout / network drop | Yes, if client reuses the same `idempotency_token` |
| **Internal RocksDB buffer** | Service crash mid-drain ; buffer re-delivers buffered item | Yes : the token is set when the item is buffered, preserved through drain |
| **Kafka topic** *(future)* | Consumer crash between chain write and offset commit | Yes : the same Kafka record produces the same token on redelivery |
| **RabbitMQ queue** *(future)* | Consumer crash between chain write and ack | Yes : same record, same token |

The dedup gate is broker-agnostic. The cost of switching the source is the
adapter that converts the source's message into a `(payload, token)` pair —
not a reimplementation of correctness.

## The dual-write window — accepted, not eliminated

For any source where there is an external cursor (broker offset, client
state, buffer offset), two writes must succeed for a hand-off : the chain
extension and the external commit. There is **no two-phase commit** between
the chain and the external system.

The dual-write window between chain write and external commit cannot be
closed atomically. Crash scenarios :

- **Crash after chain write, before external commit** → external side will
  re-deliver → chain dedup absorbs the duplicate. The duplicate becomes a
  no-op append from the chain's perspective.
- **Crash before chain write, after external commit** → chain has no record
  ; external side already advanced. **This is the case the dedup CANNOT
  protect against.** The mitigation is : never advance the external cursor
  until the chain write returned a known result (Written or Deduplicated).
  Equivalently, **chain-first commit order**.

Therefore, every ingestion adapter MUST observe :

1. Receive the event from the source.
2. Write to the chain (this either appends or dedups — both are "ack"
   states).
3. Only after step 2 returns, commit the external cursor (offset, ack,
   buffer-delete).

The window between (2) and (3) is the at-least-once window. If we crash
inside it, step (3) is repeated on restart, but step (2) is dedup'd. Net
effect : zero duplicate events, possibly slow progress.

## Durability of the dedup index

The dedup gate's correctness depends on the idem-index being durable
**before** `writeEvent` returns `Written`. The implementation writes
`(event payload, idem-index entry)` in a single RocksDB `WriteBatch` on the
events column family, with `WriteOptions.setSync(true)` — the WAL is
fsync'd before the call returns.

Consequence : an unclean process kill immediately after `Written` cannot
leave the chain with an event but no idem-index entry. The restart-survival
contract is tested by
`ChainReplayEndToEndTest.dedup_token_survives_crash_restart`.

## The chain head vs the payload — known gap, NOT addressed by dedup

A SEPARATE pre-existing window exists between the chain-head CAS (in
`heads/` RocksDB) and the WriteBatch (in `events/` RocksDB). If the
process is killed between the CAS commit and the WriteBatch flush, the
chain head points at a non-existent event. This is NOT in the dedup-gate
scope and is unchanged by this work. It is its own technical debt.

## What every ingestion adapter MUST do

1. Generate or accept a stable `idempotency_token` per source message. The
   token must be deterministic across redeliveries from the same source
   message (e.g. `sha256(broker_record_key + offset)` or
   `client_supplied_request_id`).
2. Call `writeEvent(payload, eventType, schemaHash, intendedAfter,
   idempotencyToken)`.
3. Inspect the returned `WriteResult` :
   - `Written` → new event appended ; the source cursor may now be
     advanced.
   - `Deduplicated` → the token was already recorded ; the source cursor
     may now be advanced.
   - Any `IOException` → DO NOT advance the source cursor. Retry the
     write on the next loop ; the dedup gate will absorb the retry if a
     prior call had succeeded.

## What every ingestion adapter MUST NOT do

- Bypass the dedup gate by passing `null` or zero-length token. Tokenless
  writes are reserved for ad-hoc / one-shot SDK callers, not for any
  long-lived ingestion path.
- Maintain its own dedup state. The chain's idem-index is the only source
  of truth.
- Advance the source cursor before the chain returned a known result.

## Token retention — see TD-016

The idem-index has no automatic retention today. Long-running ingestion
will accumulate one entry per write forever. The retention window only
needs to cover the realistic replay window of the upstream source (e.g.
Kafka's retention period, the buffer's drain horizon, the endpoint
client's longest retry window). See `TECHNICAL_DEBT.md` § TD-016.
