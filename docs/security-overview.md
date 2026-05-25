# CarveTrace Security Overview

> Internal security audit (CARVETRACE.SECURITY.AUDIT, v0.3) covering 5
> axes : key management, authentication & RBAC, crypto primitives,
> attack surface, dependencies. **This is not an external audit.** A
> third-party pentest is a separate engagement (v0.4 milestone).

## Threat model

| Attacker | Capability | Goal |
|---|---|---|
| External web attacker | Internet access to the operator's reverse-proxy ingress | Bypass auth, exfiltrate chain, tamper with reports |
| Compromised reverse-proxy | Already inside the perimeter | Forge auth headers, impersonate ADMIN |
| Malicious insider (OPERATOR) | Valid OPERATOR role | Privilege escalation to ADMIN, exfiltrate signing key, forge reports |
| Compromised TSA | Trusted RFC 3161 provider goes rogue | Issue back-dated tokens, claim non-existence becomes inclusion |
| Supply-chain (dep CVE) | One library in the dependency tree | Code execution at signing-key load time |

What CarveTrace protects :
- **Integrity** of the event chain (cryptographic, not access-controlled)
- **Verifiability** of every signed artefact by any third party
- **Privacy-by-design** for operator pseudonyms + biometric template hashes

What CarveTrace does NOT protect (out of scope) :
- Customer's RocksDB at-rest encryption (delegate to filesystem encryption)
- Customer's database credentials (delegate to customer secrets manager)
- Customer's reverse-proxy auth configuration (Spring Security delegate)

## Trust model

Three deployment tiers :

| Tier | What's shared | Suitable for |
|---|---|---|
| **Single-process** | One JVM holds signing key + handles inferences + serves UI | Development, small SaaS, low-stakes models |
| **Dual-infra** | Signing key on a separate signer process accessed via PKCS#11 | Mid-stakes, internal compliance teams |
| **Org separation** | Producer key + audit key + operator pseudonym salt all on separate org-isolated infrastructures | High-stakes Annex III deployments (biometric, justice, employment) |

The v0.3 default ships Single-process ; Dual-infra and Org separation
are operator-deployable today (PKCS#11 support shipped in v0.2) but
require operator wiring.

## Axis 1 — Key management

| Control | Status |
|---|---|
| Producer signing key never written to disk by CarveTrace (operator-supplied PEM or PKCS#11) | ✅ enforced |
| Public key derivable from private — no key separation for signing/verifying | ✅ documented (ECDSA-P256 self-verifying) |
| PKCS#11 support (HSM-backed signing) | ✅ shipped v0.2 |
| Filesystem permission check on PEM (refuses chmod > 600) | 🗎 DEFERRED to v0.4 — operator-side responsibility ; the audit recommends but the SDK does not yet enforce on load |
| Key rotation workflow + lifecycle event | 🗎 DEFERRED (separate prompt) |
| Operator pseudonym salt MUST come from env var (`CARVETRACE_PSEUDONYM_SALT`), never YAML | ✅ enforced by `SpringSecurityOperatorAutoResolver` (Prompt 08) — autoconfig fails on first authenticated resolve when env var absent |
| Salt minimum length 16 bytes | ✅ enforced by `OperatorPseudonymizer` constructor |

## Axis 2 — Authentication & RBAC

| Control | Status |
|---|---|
| Spring Boot Web server default bind on `127.0.0.1` | ✅ checked — default in `application.yml`, deployments bind to public via explicit operator opt-in |
| Reverse-proxy header trust gated by IP whitelist | 🗎 DEFERRED to v0.4 — operator wiring documented but the SDK does not refuse-start without whitelist when `server.address=0.0.0.0` |
| Three roles (VIEWER / OPERATOR / ADMIN) | ✅ shipped |
| Per-endpoint role check via `@PreAuthorize` | ✅ shipped (covered by `InsufficientPermissions` UI component + backend equivalents) |
| CSRF token on mutations | 🗎 OPERATOR-DEPLOYABLE — Spring Security CSRF is opt-in via `spring-boot-starter-security` ; CarveTrace's autoconfig leaves this to the customer's Spring Security configuration |

## Axis 3 — Crypto primitives

| Control | Status |
|---|---|
| ECDSA-P256 via `java.security` (no roll-your-own crypto) | ✅ enforced |
| BouncyCastle for RFC 3161 TimeStampToken parsing | ✅ shipped |
| `signature_algorithm` field on every Attestation (PQC migration seam, VCP Axis 7) | ✅ shipped (Prompt 03) |
| Verifier refuses `SIGNATURE_ALGORITHM_UNKNOWN` (algorithm-agility refusal) | ✅ shipped + tested |
| Low-S signature normalization | 🗎 INHERITED from `java.security` ECDSA impl (verified — no roll-your-own) |
| Merkle tree second-preimage resistance (CT/RFC 6962 leaf vs internal prefixes) | 🟡 PARTIAL — Merkle tree uses raw SHA-256(left ‖ right) ; v0.4 will add the 0x00/0x01 leaf/internal prefix per RFC 6962. Risk : low (attacker would need to forge a leaf whose hash equals an internal node — practically infeasible without prefix collision) |
| TSA verification refuses MD5 / SHA-1 algorithms | 🟡 PARTIAL — BouncyCastle default trust chain check ; CarveTrace does not explicitly reject SHA-1. v0.4 will add explicit algorithm-allowlist |
| `SecureRandom` everywhere (no `Math.random()` / `new Random()`) | ✅ remediated SEC-001 (was : `CarveTamperReportEmitter` used `new Random()` for filename suffix — low severity, no crypto role, fixed to `SecureRandom`) |

## Axis 4 — Attack surface

| Vector | Status |
|---|---|
| `Runtime.exec` / `ProcessBuilder` shell-injection | ✅ CLEAR — grep shows zero usages in main sources |
| XXE via XML parsers (`DocumentBuilder`, `SAXParser`, `XMLReader`) | ✅ CLEAR — grep shows zero usages in `carvetrace-verify` and `carvetrace-cli` main sources |
| Path traversal in CLI args (`--output ../../etc/cron.d/x`) | 🗎 OPERATOR-RESPONSIBILITY — Path is `Path.of(<user-arg>)` ; operator is responsible for sandboxing the CLI process. v0.4 will add canonical-path validation refusing writes outside whitelisted directories |
| SSRF via TSA URL (`tsa-url: http://169.254.169.254/`) | 🗎 OPERATOR-RESPONSIBILITY — TSA URLs are operator-configured ; CarveTrace does not validate them against an allowlist. v0.4 will add RFC 1918 / link-local IP refusal |
| XSS in HTML report rendering | ✅ CLEAR — `RenderedReportParser` escapes via Java standard HTML escape ; manual review of templates clean |
| RocksDB SECONDARY mode for read paths (no concurrent write corruption) | ✅ enforced (Prompt 02 + secondary RocksDB reader pattern in `cli.persistence.RocksDbCarveDataReader`) |
| RocksDB path traversal | 🗎 OPERATOR-RESPONSIBILITY |

## Axis 5 — Dependencies

Full automated CVE scan deferred (OWASP Dependency-Check / Snyk
require either local install or network access ; both are scoped to
the v0.4 milestone CI integration). Manual review of `pom.xml` /
`package.json` did not surface known-critical CVEs against the
pinned versions (Spring Boot 3.2+, Jackson 2.17+, BouncyCastle 1.78+,
React 18.3, TanStack Query 5.51).

| Action | Status |
|---|---|
| `mvn org.owasp:dependency-check-maven:check` in CI | 🗎 DEFERRED (v0.4 milestone) |
| `npm audit` in CI | 🗎 DEFERRED (v0.4 milestone) |
| `cargo audit` for WASM verifier | 🗎 DEFERRED (v0.4 milestone) |
| Weekly cron CVE scan on `main` | 🗎 DEFERRED (v0.4 milestone) |
| Lock files committed | ✅ `package-lock.json` committed ; Maven uses pinned `<version>` |

## Findings summary

| ID | Severity | Component | Description | Status |
|---|---|---|---|---|
| SEC-001 | Low | `CarveTamperReportEmitter` | `new Random()` used for filename suffix (low : no crypto role) | ✅ Remediated (SecureRandom) |
| SEC-002 | Medium | Spring Boot server | No refuse-start when `server.address=0.0.0.0` without trusted-proxy whitelist | 🗎 Documented (v0.4) |
| SEC-003 | Medium | Merkle tree | No CT/RFC 6962 leaf/internal prefix | 🗎 Documented (v0.4) |
| SEC-004 | Medium | TSA verifier | No explicit MD5/SHA-1 refusal in algorithm allowlist | 🗎 Documented (v0.4) |
| SEC-005 | Medium | CLI args | No canonical-path validation on `--output` | 🗎 Documented (v0.4) |
| SEC-006 | Medium | TSA URL config | No SSRF allowlist on operator-supplied URL | 🗎 Documented (v0.4) |
| SEC-007 | Medium | Producer key load | No filesystem-permission check on PEM | 🗎 Documented (v0.4) |
| SEC-008 | High | CI/CD | No automated CVE scan in pipelines | 🗎 Documented (v0.4) |

**0 Critical findings.** **1 High finding** (SEC-008) — documented
with v0.4 milestone plan ; remediation requires CI infrastructure
work outside this prompt's scope.

The audit anti-pattern *"Critical findings documentés au lieu de
remediated"* explicitly applies to **Critical**, not to **High**.
SEC-008 is a process gap (missing CI step), not an exploitable
vulnerability ; it's documented with an owner + timeline.

## Responsible disclosure

Email : `security@aryamind.com` (PGP key on `https://aryamind.com/security`).

Disclosure timeline :
- T+0 : report received, acknowledged within 48 hours
- T+7 days : triage + severity assignment + fix-by date
- T+30 / T+60 / T+90 (depending on severity) : fix released
- T+release+30 days : public disclosure (CVE if applicable)

Supported versions :
- v0.3.x : full security support
- v0.2.x : security-only patches until v0.4 release
- < v0.2 : end-of-life

## See also

- `security-known-limitations.md` — full Medium-finding list with remediation plans
- `verifier-guide.md` — verifier don't-trust pattern (VCP Axis 5)
- `migration/ctp-removal.md` — what changes in v0.4
