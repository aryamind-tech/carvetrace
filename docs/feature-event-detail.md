# Feature — Event Detail crypto-visible (F1)

> Page : `/events/<event_hash>`
>
> Backend : `GET /api/v1/events/{hash}` (extended in
> `CARVETRACE.UI.PROD_GRADE_ESSENTIAL`)

## What it shows

Four sections :

1. **Business data** — event type, HLC timestamp (with UTC), schema hash
2. **Cryptographic proof** (the `<CryptoProofPanel />` shared component) :
   - Event hash + parent hash + next hash (chain context, all cliquables)
   - Producer key fingerprint + signature (truncated, copy-to-clipboard)
   - Chain position validity badge
   - **Temporal anchoring** — `pre_anchor_utc` and `post_anchor_utc`
     from the nearest `ExternalTimeAnchor` events on either side ;
     human-readable "This event existed between *A* and *B* per
     RFC 3161 timestamps"
3. **Related events** — when `intendedAfter` is non-empty, links to
   each referenced event
4. **Actions** :
   - **Generate spotlight proof** → portable signed PDF the regulator
     can verify offline
   - **Re-verify cryptographically** → refetch + show updated badges
   - **Copy event hash**
   - Navigation to parent / next event

## Backend implementation

`EventQueryService.byHash` does a single chain walk that simultaneously:

- Locates the target event by hash match
- Captures the immediately-following event's hash for `nextHash`
- Tracks the most recent `ExternalTimeAnchor` event before the target (`preAnchorHlc`)
- Tracks the first `ExternalTimeAnchor` event after the target (`postAnchorHlc`)

Identifies TSA events via
`LifecycleSchemaHashes.EXTERNAL_TIME_ANCHOR` schema-hash match.

## Signature validation

Currently Level 1 only — the dto's `signatureValid` field is null
("Level 1 verification — pass --public-key to the CLI verifier for
full check"). Full Level 2 chain-aware signature validation requires
the producer's public key, which the server doesn't have access to in
the embedded mode. The regulator runs `carvetrace verify` offline for
the cryptographic gold-standard.

## Workflow this serves

Moment 2 of the compliance officer's calendar — *"Regulator inquiry
on a specific AI decision"*. See `compliance-officer-workflow.md`.

## Architectural-rule conformance

Every piece of data shown is attributable to the on-chain event :

- Hashes / signature / fingerprint : from the event envelope
- Timestamps : from `pre_anchor` / `post_anchor` *signed* TSA events
- Related events : from the event's signed `intendedAfter` list
- Chain position validity : derived from on-chain parent-hash linkage

No live-computed claim without a signed-artefact backing.
