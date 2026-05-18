# Security — Known Limitations

> Companion to `security-overview.md`. Each entry below is a Medium-
> severity finding from the v0.3 internal security audit. Each has an
> owner, a v0.4 milestone plan, and a workaround the operator can
> deploy today.

## SEC-002 — No refuse-start on public bind without proxy whitelist

**Severity** : Medium

**Description** : The Spring Boot embedded server can be configured
to bind on `0.0.0.0` without enforcing that incoming connections
arrive via a trusted reverse proxy. If the operator binds publicly
without front-proxy auth, anyone on the internet can hit the API.

**Risk** : External attacker can issue API calls without
authentication. RBAC checks still apply (no anonymous data exfil),
but the surface is exposed.

**Workaround today** :
- Keep default bind `127.0.0.1` and front with nginx / Caddy / ALB
- If binding publicly, configure Spring Security to require auth on
  every endpoint regardless of role

**v0.4 plan** : Add `carvetrace.security.trusted-proxy-ips` property
that refuses-start when `server.address=0.0.0.0` and the whitelist is
empty.

## SEC-003 — Merkle tree without CT/RFC 6962 leaf/internal prefix

**Severity** : Medium

**Description** : `MerkleTree.computeRoot` uses raw
`SHA-256(left ‖ right)` for internal nodes and `SHA-256(leaf_bytes)`
for leaves. CT (Certificate Transparency, RFC 6962) prepends `0x00`
to leaves and `0x01` to internal nodes precisely to prevent second-
preimage attacks where a leaf hash happens to equal an internal node
hash.

**Risk** : An attacker that controls a leaf and finds a SHA-256
collision could in principle substitute it for an internal node.
Practically infeasible (would require ~2^128 work) but the defensive
prefix is industry-standard.

**Workaround today** : None — schema change required.

**v0.4 plan** : Schema version bump on `MerkleTree` ; verifier
accepts both v1 (current) and v2 (prefixed) for transition.

## SEC-004 — TSA verifier without explicit weak-algorithm refusal

**Severity** : Medium

**Description** : The RFC 3161 TimeStampToken verifier (BouncyCastle)
accepts the algorithms its built-in cert chain validation accepts.
There is no CarveTrace-side allowlist that explicitly refuses MD5 /
SHA-1 / RIPEMD-160.

**Risk** : A TSA whose certificate chain still uses SHA-1 would be
accepted. SHA-1 is collision-broken (SHAttered 2017) ; a determined
attacker could forge timestamp tokens.

**Workaround today** : Only configure eIDAS-qualified TSA providers
(all reputable QTSPs have moved to SHA-256+ certificate chains).

**v0.4 plan** : `TsaVerifier.ALLOWED_ALGORITHMS` constant ; refuse
any token where signature_algorithm or cert-chain digest is in the
deny-list.

## SEC-005 — CLI args without canonical-path validation

**Severity** : Medium

**Description** : Output file paths supplied via `--output <path>`
are accepted as-is. An attacker who can run `carvetrace report
--output ../../etc/cron.d/evil` against an unconfined process can
write attacker-controlled files outside intended directories.

**Risk** : Local privilege escalation if the CarveTrace CLI runs
under a privileged user.

**Workaround today** : Run CarveTrace CLI under a dedicated unix
user with no write access outside `/var/lib/carvetrace`. Container
the CLI with a read-only root filesystem + a single writable mount.

**v0.4 plan** : `Path.toRealPath()` + allowlist check refusing
writes outside operator-configured output directory.

## SEC-006 — TSA URL without SSRF allowlist

**Severity** : Medium

**Description** : Operator-supplied `tsa-url` is passed to the HTTP
client without validation. Could be pointed at `http://169.254.169.254/`
(AWS metadata service) or other internal targets.

**Risk** : Server-Side Request Forgery — internal network
reconnaissance, cloud metadata credential exfil.

**Workaround today** : Operator's network policy already restricts
the JVM's outbound IPs. Containerization + egress rules.

**v0.4 plan** : `TsaClient.validateUrl(url)` that refuses RFC 1918
private ranges, link-local, loopback unless explicit
`--allow-private-tsa` flag.

## SEC-007 — No filesystem-permission check on producer signing key

**Severity** : Medium

**Description** : When the SDK loads a PEM-encoded ECDSA private key,
it does not check that the file has chmod 600 (or stricter). A PEM
file with chmod 644 would be readable by every local user.

**Risk** : Local privilege escalation if a non-CarveTrace user on
the same machine reads the signing key.

**Workaround today** : Operator MUST chmod 600 (or use PKCS#11
HSM-backed signing, which removes the on-disk key entirely).

**v0.4 plan** : `PemKeyLoader.refuseLoosePermissions(path)` that
checks `Files.getPosixFilePermissions(path)` and refuses load if
group/world readable.

## SEC-008 — No automated CVE scanning in CI

**Severity** : High (process gap, not vulnerability)

**Description** : The pinned dependencies have been manually
reviewed but no automated CVE scan runs on every PR / push.

**Risk** : A new CVE in a transitive dependency lands on `main`
unnoticed until the next manual review.

**Workaround today** : Operator manually re-runs `mvn dependency:tree`
+ `npm audit` periodically.

**v0.4 plan** : GitHub Actions workflow on every push :

```yaml
# .github/workflows/security-scan.yml
on: [push, pull_request, schedule: { cron: '0 0 * * 0' }]
jobs:
  maven:
    steps:
      - run: mvn org.owasp:dependency-check-maven:check
  npm:
    steps:
      - run: npm audit --audit-level=high
  cargo:
    steps:
      - run: cargo audit
```

Fail build on Critical or High findings. Weekly cron run on `main`.

## SEC-009 — OpenTimestamps explorer cross-check is library-provided, not operator-configurable

**Severity:** Low ; **Status:** v0.3 ship-time documented limitation ; **Tracked for:** v0.4 candidate

In v0.3 the OpenTimestamps verification path (`OtsService.verify` → `OpenTimestamps.verify`
from `com.eternitywall:java-opentimestamps:1.20`) trusts the library's internal Bitcoin
block-explorer cross-check. The library documents that it queries two different explorer
endpoints and accepts the result only if both agree (README quote: *"answer from block
explorer is considered only if two different endpoint return the same result"*), which
satisfies the "≥ 2 explorers" requirement in spirit. However :

- The explorer URLs are not documented in the library README and are not exposed as
  operator-configurable settings. Operators cannot point CarveTrace at a private Bitcoin
  full node or a chosen pair of explorers.
- The library's choice of explorers cannot be audited at runtime without reading its
  source — there is no CarveTrace log line that says *"verified against blockstream.info
  and mempool.space"*. The status string `ok via blockstream+mempool` produced by
  `DefaultOtsService` is a CarveTrace-side label, not a cryptographic claim about which
  explorers actually answered.

**Mitigation today** : the signed report carries `btc_block_height` and `btc_block_time_unix`
so an operator can reproduce the cross-check by hand against Blockstream.info / Mempool.space
/ a private full node and confirm the same block.

**Roadmap to closure (v0.4)** : introduce `BitcoinHeaderService` SPI, default impl driven
by `carvetrace.ots.btc-explorers[*]`, refuse to record a verdict on explorer disagreement,
optional `bitcoind` JSON-RPC integration for high-assurance operators.

## See also

- `security-overview.md` — full audit summary + 5 axes
- responsible disclosure : `security@aryamind.com`
