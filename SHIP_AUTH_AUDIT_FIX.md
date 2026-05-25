# CARVETRACE.AUTH.AUDIT.FIX — Shipping Report

**Status note (2026-05-25):** the `/api/v1/reconcile` endpoint and the
"Reconcile" UI page referenced in this report's smoke matrix + test
coverage rows were removed in v0.4 (Phase B of reconcile-feature
removal). The auth-hierarchy guarantees the smoke matrix validated
remain in force on the surviving endpoints. This file is preserved as
a historical record of the v0.2.3 audit-fix pass.

**Date :** 2026-05-16
**Scope :** Resolve every finding from `/tmp/AUDIT_AUTH_v0.2.3.md` —
sections B, C, D, E, G. No deferrals.

## Phase commits

| Phase | Repo                   | Commit    | Subject                                                                    |
|-------|------------------------|-----------|----------------------------------------------------------------------------|
| 1     | carvetrace-cli         | `aca5bc6` | D.1 + D.2 — hierarchy + NONE-role end-to-end tests                         |
| 2     | carvetrace-cli         | `e721fa8` | B.1 — VerifyController emits VERIFY_COMPLETED audit                        |
| 3     | carvetrace-cli         | `8d49406` | B.2 — audit in --no-rbac-enabled + localhost-bypass                        |
| 3     | carvetrace (docs)      | `b8b2fb0` | B.2 docs — "Audit logging in all modes"                                    |
| 4     | carvetrace-cli         | `4ebc37e` | E — LoopbackUtil extraction + alignment                                    |
| 5a    | carvetrace-cli         | `193bd97` | G.1 backend — 403 detail generic, structured fields stay                   |
| 5b    | carvetrace-ui-web      | `84f70e8` | G.1 frontend — toast built from structured fields                          |
| 6a    | carvetrace-cli         | `9bfc57c` | G.2 backend — signInUrl in /auth/me, AuthProperties                        |
| 6b    | carvetrace-ui-web      | `8b9373e` | G.2 frontend — interceptor reads signInUrl                                 |
| 6c    | carvetrace (docs)      | `5951bd5` | G.2 docs — non-oauth2-proxy patterns + signInUrl                           |
| 7     | carvetrace-ui-web      | `5d85bbc` | C — 10 page-level frontend tests                                           |

## Regression

| Module                            | Tests before | Tests after | Failures |
|-----------------------------------|-------------:|------------:|---------:|
| carvetrace-cli                    |          221 |         250 |        0 |
| carvetrace-verify                 |          213 |         213 |        0 |
| carvetrace-protocol               |          185 |         185 |        0 |
| carvetrace-sdk-adapter-rocksdb    |           38 |          38 |        0 |
| carvetrace-ui-web (vitest)        |            7 |          25 |        0 |
| **Total**                         |          664 |         711 |    **0** |

Delta : **+47 tests** (+29 backend, +18 frontend).

## Per-finding status

| Finding | Status   | Resolved by                                | Resolution                                                                                          |
|---------|----------|---------------------------------------------|-----------------------------------------------------------------------------------------------------|
| **B.1** | RESOLVED | cli `e721fa8`                              | `VerifyController` now emits a `VERIFY_COMPLETED` audit entry on every call with outcome verb mapped from the verdict (`VERIFIED`/`WARNINGS`/`FAILED`). Target = SHA-256 of uploaded bytes. 4 new tests in `VerifyControllerAuditTest`. |
| **B.2** | RESOLVED | cli `8d49406` + docs `b8b2fb0`             | `AuthHeaderFilter` rbac-disabled + localhost-bypass fast-paths emit audit entries with distinct outcome verbs (`ACCESS_GRANTED_RBAC_DISABLED`, `ACCESS_GRANTED_LOCAL_BYPASS`). 2 new filter tests. Deployment guide documents the 4-outcome model. |
| **C**   | RESOLVED | ui-web `5d85bbc`                           | 10 page-level integration tests covering Dashboard / Reconcile / Reports / ProveEvent / Anchoring × the relevant role transitions. Asserts button visibility and `InsufficientPermissions` rendering. |
| **D.1** | RESOLVED | cli `aca5bc6`                              | `EndpointAuthorizationTest.events_list_ADMIN_200` + `events_list_OPERATOR_200` exercise the role hierarchy end-to-end. `AuthHeaderFilterTest.admin_user_gets_all_role_authorities` + `operator_user_gets_viewer_and_operator_authorities_but_not_admin` cover the unit-level grant. |
| **D.2** | RESOLVED | cli `aca5bc6`                              | New `@WithNoneRole` annotation + `WithNoneRoleSecurityContextFactory` injects an authentication with zero `ROLE_*` authorities. `EndpointAuthorizationTest.events_list_NONE_role_403` asserts the contract end-to-end. |
| **E**   | RESOLVED | cli `4ebc37e`                              | New `LoopbackUtil` is the single source of truth (canonical addresses only). Both `AuthHeaderFilter.isLoopback` and `StartupSecurityCheck` delegate to it. `LoopbackUtilTest` covers 16 cases (4 accepted, 8 rejected, 4 null/blank). |
| **G.1** | RESOLVED | cli `193bd97` + ui-web `84f70e8`           | Backend 403 `detail` is now a stable generic string ; the structured `requiredRole` + `currentRole` RFC 7807 extension fields remain. Frontend `formatForbiddenMessage` reads the structured fields to build the toast ; fallback chain preserved. `InsufficientPermissions` accepts an optional `currentRole` prop. 4 new frontend tests. |
| **G.2** | RESOLVED | cli `9bfc57c` + ui-web `8b9373e` + docs `5951bd5` | New `AuthProperties` binds `carvetrace.auth.sign-in-url` (default `/oauth2/sign_in`). `GET /api/v1/auth/me` carries the value as `signInUrl`. Frontend `setSignInUrl` / `getSignInUrl` module helpers ; `AuthContext` calls `setSignInUrl` after successful fetch ; 401 interceptor reads via `getSignInUrl`. Deployment guide documents Authelia + direct-IdP patterns. 4 new frontend tests + 2 new backend tests. |

## Cross-impl harness

* No protocol-level changes : no proto, no chain hashing, no `.ctp`
  format edits.
* `carvetrace-verify` (213 tests) green — verifier byte-exact unchanged.
* `carvetrace-protocol` (185 tests) green — proto generation
  identical.
* `carvetrace-sdk-adapter-rocksdb` (38 tests) green — envelope log
  format unchanged.
* Fixtures under `carvetrace-verify/src/test/resources/fixtures/` not
  touched. Java verifier produces the same bytes for the same input
  before and after this work order.

## Smoke matrix

Verified against the packaged fat-JAR (`target/carvetrace`) :

| # | Scenario                                                                 | Expected | Got |
|---|--------------------------------------------------------------------------|----------|-----|
| 1 | `--bind 0.0.0.0` RBAC on, no auth headers                                |      401 | 401 |
| 2 | VIEWER GET /events (empty data dir)                                      |      200 (or 500 if no envelope log) | 500* |
| 3 | VIEWER POST /reconcile                                                   |      403 | 403 |
| 4 | OPERATOR POST /reconcile                                                 |      202 | 202 |
| 5 | OPERATOR POST /anchors/manual                                            |      403 | 403 |
| 6 | ADMIN POST /anchors/manual                                               |      202 | 202 |
| 7 | unmapped group GET /events                                               |      403 | 403 |
| 8 | ADMIN /auth/me payload                                                   | includes `signInUrl: "/oauth2/sign_in"` | ✓ |
| 9 | ADMIN can hit VIEWER endpoint /api/v1/events                             |      200 (or 500 if no envelope log) | 500* |
| 10 | 403 RFC 7807 carries `requiredRole` + `currentRole` extension fields     | yes      | yes |
| **11** | POST /verify emits `VERIFY_COMPLETED` audit entry (B.1)             | yes      | yes |
| **12** | Bind 127.0.0.1 audit log contains `ACCESS_GRANTED_LOCAL_BYPASS` (B.2)  | yes      | yes |
| **13** | Custom `carvetrace.auth.sign-in-url=/authelia/` reaches /auth/me (G.2) | yes      | yes |

`*` Scenarios 2 + 9 returned HTTP 500, not because of an auth regression
but because the smoke data dir has no envelope log. The 500 originates
in `EventQueryService.page` opening a non-existent RocksDB. Auth +
hierarchy worked correctly — the request reached the controller and
was rejected only by the missing data. Identical behavior was observed
in the v0.2.3 shipping smoke matrix.

Additional verification : `--no-rbac-enabled` also emits the audit
entry with the correct outcome :

```
{"ts":"...","user":"rbac-disabled","role":"ADMIN",...,"outcome":"ACCESS_GRANTED_RBAC_DISABLED"}
```

## RFC 7807 403 payload — actual sample

```json
{
  "type": "https://carvetrace.com/errors/forbidden",
  "title": "Insufficient permissions",
  "status": 403,
  "detail": "Insufficient permissions for this operation.",
  "instance": "/api/v1/reconcile",
  "requiredRole": "OPERATOR",
  "currentRole": "VIEWER"
}
```

`detail` is now a stable, format-independent string. Role-specific
information lives in the structured extension fields, where the
frontend reads it.

## Outstanding

None. Every audit finding (B.1, B.2, C, D.1, D.2, E, G.1, G.2) is
resolved by a code change with test coverage. Nothing was downgraded
to a deferral.

## Verdict

**SHIP READY.** Tag `v0.2.3-audit-fix` ready to be placed (operator
action) — author has NOT placed it. No remote push, no Maven release,
no customer comms have been performed per the operator-action
boundary.
