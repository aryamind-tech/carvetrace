# Onde decommissioning runbook

**Effective date**: 2026-05-15.
**Status**: code-side decommissioning complete; operator-side deployed-asset takedown queued.

## Why

The Onde product line was renamed to CarveTrace between 2026-05-13 and
2026-05-14. The functionality survives in the `carvetrace-*` repo family
under `/home/othman/projects/`. Onde and CarveTrace are the same product
under different brands; the rename was a commercial decision, not a
technical fork.

## Migration mapping

| Onde repo | CarveTrace successor | Disposition |
|---|---|---|
| `onde-cli` | `carvetrace-cli` | ARCHIVED |
| `onde-protocol` | `carvetrace-protocol` | ARCHIVED |
| `onde-sdk-java` | `carvetrace-sdk-java-core` | ARCHIVED |
| `onde-sdk-java-pro` | `carvetrace-sdk-java-pro` | ARCHIVED |
| `onde-sdk-java-pro-spring-boot-starter` | `carvetrace-sdk-spring-boot-starter` | ARCHIVED |
| `onde-verify` | `carvetrace-verify` | ARCHIVED |
| `onde-verify-python` | `carvetrace-verify-python` | ARCHIVED |
| `onde-verify-wasm` | `carvetrace-verify-wasm` | MIGRATED (forked + rebranded + tests green) |
| `onde-adapters` | `carvetrace-sdk-adapter-{file,jdbc,kafka,rocksdb,s3}` | ARCHIVED (pre-2026-05-15) |
| `onde-witness` | none — server-side product, not part of CarveTrace's library/embedded model | ARCHIVED (pre-2026-05-15) |
| `onde-store` | none — server-side product | ARCHIVED (pre-2026-05-15) |
| `onde-connect` | none — connector framework, retired | ARCHIVED (pre-2026-05-15) |
| `onde-contracts` | none — commercial legal artefacts, retained out of repo | ARCHIVED (pre-2026-05-15) |
| `onde` (meta-repo) | `carvetrace/` (partial mirror) | ARCHIVED 2026-05-15 (V021.CLEANUP Phase 5) — see `/home/othman/projects/onde/ARCHIVE.md` |
| `onde-license-issuer` | none yet | PENDING OPERATOR DECISION — CarveTrace commercial licensing model is TBD |

## Repo-archive convention

Each archived repo carries an `ARCHIVE.md` marker file at the root that:
- Declares the archive date
- Names the CarveTrace successor (if any)
- Surfaces the operator queue for the eventual remote-side takedown

The Onde repos remain on disk for git-history reference. **Do not delete
them.** They are read-only artefacts and may be needed for:
- Reconstructing the pre-rebrand state for forensic / legal reasons
- Re-issuing artefacts under their old artifact coordinates if required
- Comparing implementation behaviour during the no-back-compat window

## Wire-format break (no back-compat)

The CARVETRACE.REBRAND.SHIP work order (2026-05-15) dropped the legacy
`OWP1` file magic in favour of `CTP1`. **Onde-era `.owp` files no longer
verify under the CarveTrace readers.** The Java + Python + Rust verifiers
all reject the legacy magic with a clear error message. Producers that
emitted Onde-era proofs must re-issue them under CarveTrace producers
to make them verifiable again.

In addition to the magic flip:
- Proto package: `onde.witness.v1` → `carvetrace.witness.v1`
- Top-level proto message: `OndeWitnessProof` → `CtpWitnessProof`
- CBOR header content-type: `application/onde.witness.v1` →
  `application/carvetrace.witness.v1`
- File extension convention: `.owp` → `.ctp` (the readers ignore the
  filename and check magic bytes only, but the convention applies)

## Operator-side decommissioning queue

These actions require operator credentials and explicit authorization;
they were NOT performed by the ONDE.MIGRATE work order.

### Cloudflare Pages
- `verify.onde.io` deployment (if registered) — take down or 301 to
  `verify.carvetrace.com` (TODO_OPERATOR_DOMAIN — that hostname is not
  registered yet).
- `verify.aryamind.ma` (the interim host used during the Onde Stage B
  push) — same disposition.
- Cloudflare Pages projects `verify-onde-io` / `verify-aryamind-ma` —
  retire or rename to `verify-carvetrace-com` once the new domain is
  registered.

### GitHub
- All `aryamind-tech/onde-*` GitHub repos — archive each on GitHub
  (Settings → General → Archive this repository). Read-only afterwards;
  CI workflows won't run. Repos to archive on GitHub:
  - aryamind-tech/onde
  - aryamind-tech/onde-cli
  - aryamind-tech/onde-protocol
  - aryamind-tech/onde-sdk-java
  - aryamind-tech/onde-sdk-java-pro
  - aryamind-tech/onde-sdk-java-pro-spring-boot-starter
  - aryamind-tech/onde-verify
  - aryamind-tech/onde-verify-python
  - aryamind-tech/onde-verify-wasm
  - aryamind-tech/onde-witness
  - aryamind-tech/onde-store
  - aryamind-tech/onde-adapters
  - aryamind-tech/onde-connect
  - aryamind-tech/onde-contracts
  - aryamind-tech/onde-license-issuer (if it was pushed)
- The corresponding `carvetrace-*` GitHub repos may need to be created
  if they aren't already on GitHub.

### Maven Central
- Anything published under `io.onde.*` or `ma.aryamind.onde.*` groupIds
  is no longer maintained. Options: leave in place (rely on Maven's
  immutability semantic), publish a final `-DEPRECATED` artefact with
  a `pom.xml` `<description>` pointing to the CarveTrace counterpart,
  or do nothing and rely on docs to redirect.
- CarveTrace publishes under `ma.aryamind.carvetrace.*`. The
  central-publishing-maven-plugin migration completed during LAUNCH.04
  is unaffected — same Sonatype Central Portal account credentials
  apply.

### DNS
- `onde.io` / `aryamind.ma` apex + subdomain records — operator decides
  retention; the rebrand doesn't require deletion.

### Cloudflare R2 / GHCR
- Any cached `onde-witness` / `onde-store` release artefacts in R2 or
  GHCR — retain for audit window per data-retention policy, then purge.

### SendGrid
- `aryamind.ma` sender remains useful for CarveTrace customer comms.
  No change.

### Documentation / customer comms
- Customer-facing docs at `carvetrace/docs/` are already CarveTrace-
  branded. The `onde/` meta-repo's audit / site / tools content is not
  yet fully ported and may need selective migration (operator decision
  per the DIVERGED entry above).
- Any prior customer comms that pointed at `verify.onde.io` or
  `https://onde.io` should get a redirect / followup once the new
  domain is registered.

## Operator queue items still pending

### `onde-license-issuer/`

Pre-staged tree for Onde's commercial license issuance pipeline. Not
archived because CarveTrace's commercial licensing model is pending
Discovery calls. May be repurposed as `carvetrace-license-issuer/`
after the commercial model is defined, or retired entirely.

Current state: on disk, no git init, no `ARCHIVE.md` marker. Operator
decides fate during commercial planning.

## What WAS done (code-side, no remote impact)

- 7 `onde-*` repos received an `ARCHIVE.md` marker via a final local
  commit (Phase 4 of ONDE.MIGRATE).
- 5 `onde-*` repos were already archived during the pre-2026-05-15 pivot
  (onde-adapters, onde-connect, onde-contracts, onde-store, onde-witness).
- `onde-verify-wasm` was forked + rebranded into `carvetrace-verify-wasm`
  with cross-impl tests green on regenerated fixtures.
- The CARVETRACE.REBRAND.SHIP work order then dropped OWP1 back-compat
  and propagated the Ctp/CarveTrace rename across all carvetrace-*
  source, fixtures, samples, and docs.

## Rollback

If the decommissioning needs to be reversed:
- `git revert` the `chore: archive ...` commit in each onde-* repo.
- Restore the Onde Cloudflare Pages projects (if previously taken down).
- Republish the `io.onde.*` Maven artefacts (if previously deprecated).
- Re-enable the Onde-era `aryamind-tech/onde-*` GitHub repos.

The wire-format break (no OWP1 acceptance) is not trivially reversible
because every verifier has been re-issued with the no-back-compat
constraint baked in. Reverting it would require a corresponding
forward-compat patch to every shipped CarveTrace reader.
