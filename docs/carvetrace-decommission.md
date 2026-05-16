# Carvetrace decommissioning runbook

**Effective date**: 2026-05-15.
**Status**: code-side decommissioning complete; operator-side deployed-asset takedown queued.

## Why

The Carvetrace product line was renamed to CarveTrace between 2026-05-13 and
2026-05-14. The functionality survives in the `carvetrace-*` repo family
under `/home/othman/projects/`. Carvetrace and CarveTrace are the same product
under different brands; the rename was a commercial decision, not a
technical fork.

## Migration mapping

| Carvetrace repo | CarveTrace successor | Disposition |
|---|---|---|
| `carvetrace-cli` | `carvetrace-cli` | ARCHIVED |
| `carvetrace-protocol` | `carvetrace-protocol` | ARCHIVED |
| `carvetrace-sdk-java-core` | `carvetrace-sdk-java-core` | ARCHIVED |
| `carvetrace-sdk-java-pro` | `carvetrace-sdk-java-pro` | ARCHIVED |
| `carvetrace-sdk-java-pro-spring-boot-starter` | `carvetrace-sdk-spring-boot-starter` | ARCHIVED |
| `carvetrace-verify` | `carvetrace-verify` | ARCHIVED |
| `carvetrace-verify-python` | `carvetrace-verify-python` | ARCHIVED |
| `carvetrace-verify-wasm` | `carvetrace-verify-wasm` | MIGRATED (forked + rebranded + tests green) |
| `carvetrace-adapters` | `carvetrace-sdk-adapter-{file,jdbc,kafka,rocksdb,s3}` | ARCHIVED (pre-2026-05-15) |
| `carvetrace-witness` | none — server-side product, not part of CarveTrace's library/embedded model | ARCHIVED (pre-2026-05-15) |
| `carvetrace-store` | none — server-side product | ARCHIVED (pre-2026-05-15) |
| `carvetrace-connect` | none — connector framework, retired | ARCHIVED (pre-2026-05-15) |
| `carvetrace-contracts` | none — commercial legal artefacts, retained out of repo | ARCHIVED (pre-2026-05-15) |
| `carvetrace` (meta-repo) | `carvetrace/` (partial mirror) | ARCHIVED 2026-05-15 (V021.CLEANUP Phase 5) — see `/home/othman/projects/carvetrace/ARCHIVE.md` |
| `carvetrace-license-issuer` | none yet | PENDING OPERATOR DECISION — CarveTrace commercial licensing model is TBD |

## Repo-archive convention

Each archived repo carries an `ARCHIVE.md` marker file at the root that:
- Declares the archive date
- Names the CarveTrace successor (if any)
- Surfaces the operator queue for the eventual remote-side takedown

The Carvetrace repos remain on disk for git-history reference. **Do not delete
them.** They are read-only artefacts and may be needed for:
- Reconstructing the pre-rebrand state for forensic / legal reasons
- Re-issuing artefacts under their old artifact coordinates if required
- Comparing implementation behaviour during the no-back-compat window

## Wire-format break (no back-compat)

The CARVETRACE.REBRAND.SHIP work order (2026-05-15) dropped the legacy
`OWP1` file magic in favour of `CTP1`. **Carvetrace-era `.owp` files no longer
verify under the CarveTrace readers.** The Java + Python + Rust verifiers
all reject the legacy magic with a clear error message. Producers that
emitted Carvetrace-era proofs must re-issue them under CarveTrace producers
to make them verifiable again.

In addition to the magic flip:
- Proto package: `carvetrace.witness.v1` → `carvetrace.witness.v1`
- Top-level proto message: `CarvetraceWitnessProof` → `CtpWitnessProof`
- CBOR header content-type: `application/carvetrace.witness.v1` →
  `application/carvetrace.witness.v1`
- File extension convention: `.owp` → `.ctp` (the readers ignore the
  filename and check magic bytes only, but the convention applies)

## Operator-side decommissioning queue

These actions require operator credentials and explicit authorization;
they were NOT performed by the CARVETRACE.MIGRATE work order.

### Cloudflare Pages
- `verify.carvetrace.com` deployment (if registered) — take down or 301 to
  `verify.carvetrace.com` (apex `carvetrace.com` registered 2026-05-16 ;
  `verify.` subdomain CNAME still pending).
- `verify.aryamind.ma` (the interim host used during the Carvetrace Stage B
  push) — same disposition.
- Cloudflare Pages projects `verify-carvetrace-io` / `verify-aryamind-ma` —
  retire or rename to `verify-carvetrace-com` once the new subdomain is
  configured.

### GitHub
- All `aryamind-tech/carvetrace-*` GitHub repos — archive each on GitHub
  (Settings → General → Archive this repository). Read-only afterwards;
  CI workflows won't run. Repos to archive on GitHub:
  - aryamind-tech/carvetrace
  - aryamind-tech/carvetrace-cli
  - aryamind-tech/carvetrace-protocol
  - aryamind-tech/carvetrace-sdk-java-core
  - aryamind-tech/carvetrace-sdk-java-pro
  - aryamind-tech/carvetrace-sdk-java-pro-spring-boot-starter
  - aryamind-tech/carvetrace-verify
  - aryamind-tech/carvetrace-verify-python
  - aryamind-tech/carvetrace-verify-wasm
  - aryamind-tech/carvetrace-witness
  - aryamind-tech/carvetrace-store
  - aryamind-tech/carvetrace-adapters
  - aryamind-tech/carvetrace-connect
  - aryamind-tech/carvetrace-contracts
  - aryamind-tech/carvetrace-license-issuer (if it was pushed)
- The corresponding `carvetrace-*` GitHub repos may need to be created
  if they aren't already on GitHub.

### Maven Central
- Anything previously published under the legacy `io.carvetrace.*` or
  `ma.aryamind.carvetrace.*` groupIds (both renamed to `com.carvetrace`
  on 2026-05-16) is no longer maintained. Options: leave in place (rely
  on Maven's immutability semantic), publish a final `-DEPRECATED`
  artefact with a `pom.xml` `<description>` pointing to the CarveTrace
  counterpart, or do nothing and rely on docs to redirect.
- CarveTrace publishes under `com.carvetrace.*`. The
  central-publishing-maven-plugin migration completed during LAUNCH.04
  is unaffected — same Sonatype Central Portal account credentials
  apply.

### DNS
- `carvetrace.com` / `aryamind.ma` apex + subdomain records — operator decides
  retention; the rebrand doesn't require deletion.

### Cloudflare R2 / GHCR
- Any cached `carvetrace-witness` / `carvetrace-store` release artefacts in R2 or
  GHCR — retain for audit window per data-retention policy, then purge.

### SendGrid
- `aryamind.ma` sender remains useful for CarveTrace customer comms.
  No change.

### Documentation / customer comms
- Customer-facing docs at `carvetrace/docs/` are already CarveTrace-
  branded. The `carvetrace/` meta-repo's audit / site / tools content is not
  yet fully ported and may need selective migration (operator decision
  per the DIVERGED entry above).
- Any prior customer comms that pointed at `verify.carvetrace.com` or
  `https://carvetrace.com` (the legacy Carvetrace apex) should get a
  redirect / followup. `carvetrace.com` is now the canonical CarveTrace
  apex (registered 2026-05-16).

## Operator queue items still pending

### `carvetrace-license-issuer/`

Pre-staged tree for Carvetrace's commercial license issuance pipeline. Not
archived because CarveTrace's commercial licensing model is pending
Discovery calls. May be repurposed as `carvetrace-license-issuer/`
after the commercial model is defined, or retired entirely.

Current state: on disk, no git init, no `ARCHIVE.md` marker. Operator
decides fate during commercial planning.

## What WAS done (code-side, no remote impact)

- 7 `carvetrace-*` repos received an `ARCHIVE.md` marker via a final local
  commit (Phase 4 of CARVETRACE.MIGRATE).
- 5 `carvetrace-*` repos were already archived during the pre-2026-05-15 pivot
  (carvetrace-adapters, carvetrace-connect, carvetrace-contracts, carvetrace-store, carvetrace-witness).
- `carvetrace-verify-wasm` was forked + rebranded into `carvetrace-verify-wasm`
  with cross-impl tests green on regenerated fixtures.
- The CARVETRACE.REBRAND.SHIP work order then dropped OWP1 back-compat
  and propagated the Ctp/CarveTrace rename across all carvetrace-*
  source, fixtures, samples, and docs.

## Rollback

If the decommissioning needs to be reversed:
- `git revert` the `chore: archive ...` commit in each carvetrace-* repo.
- Restore the Carvetrace Cloudflare Pages projects (if previously taken down).
- Republish the `com.carvetrace.*` Maven artefacts (if previously deprecated).
- Re-enable the Carvetrace-era `aryamind-tech/carvetrace-*` GitHub repos.

The wire-format break (no OWP1 acceptance) is not trivially reversible
because every verifier has been re-issued with the no-back-compat
constraint baked in. Reverting it would require a corresponding
forward-compat patch to every shipped CarveTrace reader.
