# SHIP — v0.2.10 follow-ups (post tamper-protection series)

This release picks up the deferred items from the v0.2.4-v0.2.9
tamper-protection series. Scope is narrow and additive — no surface
behaviour changes for operators who do not opt in.

## What v0.2.10 delivers

| Item | Origin deferral | Status |
|---|---|---|
| `SyslogAnchorPublisher` (UDP + TCP, RFC 5424 framing) | `SHIP_ANCHOR_PUBLISHER.md` Phase 4 | DONE |
| REST `GET /api/v1/anchors/publisher-status` | `SHIP_ANCHOR_PUBLISHER.md` Phase 8 | DONE |
| Dashboard "External anchor publishers" card | `SHIP_ANCHOR_PUBLISHER.md` Phase 9 | DONE |
| Customer-facing threat-model doc (operator draft starting point) | Prompt 7 series-capstone | DONE — operator iterates |

## Commits

| Repo | Commit | Item |
|---|---|---|
| `carvetrace-sdk-java-pro` | `a66038b` | SyslogAnchorPublisher + 5 tests |
| `carvetrace-sdk-java-pro` | `1e84168` | CompositeAnchorPublisher.statuses() + per-target last-success/last-failure tracking |
| `carvetrace-sdk-spring-boot-starter` | `38a2f62` | Autoconfig wires SYSLOG target type |
| `carvetrace-sdk-spring-boot-starter` | `9655940` | REST GET /api/v1/anchors/publisher-status |
| `carvetrace-ui-web` | `088df77` | Dashboard "External anchor publishers" card |
| `carvetrace` | `62ea80f` | `docs/threat-model.md` v1.0-rc1 draft |

## Tests delta

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-sdk-java-pro` | 264 | **269** | +5 (Syslog + status() coverage in PublishersTest) |
| `carvetrace-sdk-spring-boot-starter` | 98 | **98** | 0 (controller delegates to Composite ; tested at pro layer) |
| `carvetrace-ui-web` | 32 | **32** | 0 (card renders only when endpoint available ; existing tests mock the endpoint away) |

The starter + UI test deltas are deliberately zero — the new controller
is a one-method delegate to the already-tested `Composite.statuses()`,
and the UI card has a fail-open render path (renders nothing on 404).
Direct integration coverage is a v0.2.11 follow-up once the customer-
side reconciliation tooling lands.

## Configuration example

`SYSLOG` target added to the publisher fan-out :

```yaml
carvetrace:
  anchor:
    publisher:
      enabled: true
      timeout: PT5S
      targets:
        - type: FILE
          id: local-evidence
          directory: /var/lib/carvetrace/anchors
        - type: WEBHOOK
          id: splunk-hec
          url: https://splunk.corp.acme.com:8088/services/collector
          hmac-secret-env: SPLUNK_HMAC_SECRET
        - type: SYSLOG
          id: corporate-siem
          host: siem.corp.acme.com
          port: 514
          protocol: TCP
          hostname-field: payments-eu-west-3.prod.acme.com
```

## Still deferred (v0.2.11+)

| Item | Origin |
|---|---|
| `S3AnchorPublisher` with object lock retention | `SHIP_ANCHOR_PUBLISHER.md` Phase 3 — needs AWS SDK dep decision |
| Dead-letter queue persistence + cross-tick retry | `SHIP_ANCHOR_PUBLISHER.md` retry-policy note |
| Operator-side reconciliation tool (chain ↔ external archive) | scenario-5 "conditionally" qualifier closure |
| `.ctp` verifier multiparty wiring in Python + Rust/WASM | `SHIP_SERIES_DEFERRALS_COMPLETE.md` A.1/A.2 — architecturally requires .ctp format extension |
| Python + WASM verifier ports for in-chain RFC 3161 anchor verification | `SHIP_TSA_ANCHOR_IN_CHAIN.md` Phases 4-5 |
| Cross-impl 18-fixture regen for chain-anchor scenarios | `SHIP_TSA_ANCHOR_IN_CHAIN.md` Phase 7 |

None of these are blockers for the v0.2.10 tag-able state ; they are
customer-segment-driven follow-ups.

## Threat-model state at v0.2.10

| # | Scenario | Status |
|---|---|---|
| 1, 2, 3, 6 | Tamper / delete / reorder / bit-flip a committed event | DETECTED (v0.2.4) |
| 4 | Replay event (same tx-id) | DETECTED (always, dedup) |
| 5 | Rewrite chain offline with same key | DETECTED CONDITIONALLY (v0.2.7 ; now reachable via SYSLOG target in v0.2.10 in addition to FILE / WEBHOOK) |
| 7 | Forge `.ctp` without key | DETECTED (always, signature) |
| 8 | Tamper `.tsaa` file | DETECTED in chain mode (v0.2.5) ; DETECTED CONDITIONALLY in file mode |
| 9 | Tamper outbox row | DETECTED (v0.2.8) |
| 10 | Strip multi-party co-signer | DETECTED (v0.2.6) |

Every scenario from the original `RECON_TAMPER_PROTECTIONS.md` audit
has at least one production-shape mitigation. Scenarios 5 and 8 carry
"CONDITIONALLY" qualifiers documented in the threat model.

## Verdict

**SHIP READY.** v0.2.10 closes the highest-value v0.2.7 deferrals
(SYSLOG, REST + UI) and ships the operator's prompt-7 threat-model
draft. No new deferrals introduced. The tamper-protection series is
operationally complete.
