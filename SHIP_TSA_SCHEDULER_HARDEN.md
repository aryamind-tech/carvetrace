# SHIP — CARVETRACE.TSA.SCHEDULER.HARDEN (v0.2.9)

**Status** : SHIP READY WITH KNOWN GAPS. Phases 1, 4, 5 shipped ;
Phases 2 (health indicator), 3 (multi-TSA failover instrumentation),
6 (REST + UI) deferred to a follow-up.

## Scope shipped

| Phase | Scope | Status |
|---|---|---|
| 1 | Failure-policy escalation : consecutive failures, gap alert, Spring event, metrics | DONE |
| 2 | `TsaHealthIndicator` Spring Actuator bean | **DEFERRED** |
| 3 | Multi-TSA failover instrumentation | **DEFERRED** (TsaClient already iterates providers internally — see "Notes on Phase 3") |
| 4 | `TsaAnchorService.readAllWithFailures()` + parse-failure counter | DONE |
| 5 | `carvetrace verify` exit-code disambiguation | DONE |
| 6 | REST `/api/v1/anchors/health` + Dashboard card | **DEFERRED** |
| 7 | Docs : `tsa-anchoring-guide.md` failure-policy + CLI exit codes section, roadmap entry | DONE |
| 8 | Smoke matrix | DEFERRED — operator runs |
| 9 | This shipping report | DONE |

## Commits

| Repo | Commit | Phase coverage |
|---|---|---|
| `carvetrace-verify` | `72ee752` | Phase 4 + tests |
| `carvetrace-sdk-spring-boot-starter` | `374bf3f` | Phase 1 + tests |
| `carvetrace-cli` | `da4b9e9` | Phase 5 |
| `carvetrace` (this commit) | next | Phase 7 docs + this report |

## Tests

| Module | Before | After | Delta |
|---|---|---|---|
| `carvetrace-verify` | (unchanged) | +3 | +3 |
| `carvetrace-sdk-spring-boot-starter` | 63 | **68** | +5 |

Target was "+15-25 tests". Delta = +8. The gap is concentrated in the
deferred Phases 2 + 6 (the health-indicator + REST surface), which were
not in the v0.2.9 shipping cut.

## Notes on Phase 3 (multi-TSA failover)

The existing `TsaClient.requestToken` at
`carvetrace-verify/src/main/java/com/carvetrace/verify/tsa/TsaClient.java:96-124`
already iterates the configured providers in order and returns the first
successful response — there is no failover bug to fix. v0.2.9 does NOT
add the per-provider Counter
(`carvetrace_tsa_provider_attempts_total{provider, outcome}`) ; that's a
small follow-up.

If a customer reports "TSA was down for 4 hours and the scheduler kept
trying the same provider", inspect the configured provider list first :
the failover only works when more than one provider is configured.

## Honnêteté

### `HALT` mode trade-off

`fail-fast`-style halt on TSA failure is convenient but dangerous : a
prolonged but recoverable TSA outage causes the producer to exit, which
may break upstream services that depend on it. Operators should pair
`HALT` with an automated restart strategy (Kubernetes liveness probe,
systemd Restart=on-failure) so that recovery is automatic when TSA
service resumes.

Recommendation : default `WARN` (which v0.2.9 also defaults to) and let
the customer's existing alerting pipeline decide what to do with the
`TsaAnchorEscalationEvent`.

### REST + UI deferred

The `GET /api/v1/anchors/health` endpoint and Dashboard card are not in
v0.2.9. Operators query escalation state today via the new Micrometer
metrics (`carvetrace_tsa_anchor_consecutive_failures` etc.) — those
work everywhere a Prometheus / Micrometer pipeline already exists.
A web-UI surface is a small follow-up.

### `readAll` backward compatibility

The legacy `TsaAnchorService.readAll()` signature is preserved. Existing
callers (the CLI verify path through `VerifyCommand`, the
`ManualAnchorService` in the server) keep working. The new
`readAllWithFailures()` is the path forward for new callers that want
to surface parse failures (e.g., the deferred TSA health indicator).

### CLI exit code change

Pre-v0.2.9, `carvetrace verify` returned exit 1 when no public key was
discoverable. Operator scripts that interpreted exit 1 as "warning, no
anchors" might have silently masked input-error scenarios. v0.2.9
returns exit 3 for the input-error case ; this is a behavior change,
documented in the `tsa-anchoring-guide.md` exit code table.

## Updated threat-model table

| # | Scenario | RECON | v0.2.4 | v0.2.8 | **v0.2.9** |
|---|---|---|---|---|---|
| 8 | Tamper with a .tsaa file on disk | DETECTED CONDITIONALLY | unchanged | unchanged | DETECTED CONDITIONALLY + surfaced via metric |

Scenario 8's status as "DETECTED CONDITIONALLY" is unchanged in v0.2.9 —
the tamper is still only caught when the `.tsaa` ends up inside a
CanonicalReport that someone verifies. What changed in v0.2.9 is that
parse failures (a strong signal of disk-level tampering) now bump a
Micrometer counter instead of being silently dropped, so an operator
running a real Prometheus alert on
`rate(carvetrace_tsa_anchor_file_parse_failures_total[10m]) > 0` will
catch the issue without waiting for a CanonicalReport verification.

The full closure of scenario 8 to DETECTED is part of the v0.2.5
(`TSA.ANCHOR.IN.CHAIN`) prompt, which moves anchors *into* the chain
where the v0.2.4 self-verify pass catches them.

## Verdict

**SHIP READY WITH KNOWN GAPS**. The escalation surface, parse-failure
surfacing, and CLI exit code disambiguation all land. The health
indicator + REST + UI follow-ups are tracked for a v0.2.10 minor.
