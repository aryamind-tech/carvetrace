# QTSP Selection Guide

> **Status: stub.** Full vendor comparison is a v0.4.x follow-up that
> requires commercial / legal research outside the technical scope
> of TSA_CADENCE_REFACTOR.

CarveTrace's RFC 3161 timestamping subsystem talks to any compliant
QTSP (Qualified Trust Service Provider). Picking one is an operator
decision — CarveTrace doesn't bundle a default contract.

## What CarveTrace needs from a QTSP

- **RFC 3161 endpoint** : HTTP POST, returns a binary TSA token.
- **eIDAS-qualified status** if you need legal opposability in EU
  courts.
- **Rate limit / quota** matching your configured cadence (see
  [`tsa-cadence-configuration.md`](tsa-cadence-configuration.md)
  for cost-per-cadence math).
- **SHA-256 imprint algorithm support** (CarveTrace hashes chain
  heads with SHA-256).

## Candidates worth evaluating

The names below are common in the EU + US markets ; this is NOT an
endorsement. Validate each against your jurisdictional requirements
+ pricing model + SLA before committing.

| Vendor | Jurisdiction | eIDAS-qualified | Notes |
|---|---|---|---|
| Universign | France | yes | Common in French enterprise procurement |
| GlobalSign | Belgium | yes | Wide CA portfolio ; multiple regional endpoints |
| InfoCert | Italy | yes | Strong in Italian regulated sectors |
| SwissSign | Switzerland | no (non-EU) | Useful for Swiss-resident customers ; check FADP fit |
| DigiCert | US | no (non-eIDAS but RFC 3161 compliant) | Default free public endpoint useful for testing |
| Sectigo | UK | no (post-Brexit) | Default free public endpoint useful for testing |

The two non-eIDAS public endpoints (DigiCert, Sectigo) are valid for
cryptographic timestamping but provide weaker legal opposability in
EU courts than an eIDAS-qualified Italian / French / Belgian QTSP.

## How to configure multiple QTSPs

Failover order is declaration order :

```yaml
carvetrace:
  timestamping:
    tsa:
      providers:
        - { name: Universign, url: https://timestamp.universign.eu/timestampserver }
        - { name: GlobalSign, url: https://timestamp.globalsign.com/tsa/r6advanced1 }
```

The first to return HTTP 200 with a valid token wins. On failure the
scheduler walks the list. Both failing within the timeout window
(`carvetrace.timestamping.tsa.timeout`, default 10 s) marks the tick
as failed and enqueues for retry.

## Quota planning

For Aryamind's deployment templates, the tier-to-cadence mapping
(documented in `tsa-cadence-configuration.md`) determines the
expected token volume. Negotiate volume contracts accordingly :

- Pilot tier : 52 anchors/year per customer (minimal — pay-as-you-go
  acceptable)
- Standard tier : 365 anchors/year per customer (volume bundle of
  ~500 anchors/year/customer recommended)
- Enterprise tier : ~9 000 anchors/year per customer (volume bundle
  of ~10 000 anchors/year/customer ; potentially a dedicated QTSP
  contract)

These numbers grow linearly with deployed customer count ; budget
accordingly.

## What this guide does NOT cover

- Actual price quotes per vendor (commercial negotiation)
- jurisdictional acceptance of timestamps in specific EU courts
  (legal opinion territory)
- Step-by-step setup against a specific QTSP's account portal
  (vendor-specific, changes frequently)

These belong in the operator's procurement + legal review processes.
CarveTrace's role ends at "your QTSP issues RFC 3161 tokens, we'll
fetch + persist + verify them".
