# Aryamind SARL — HSM Recovery Procedure

**Authored 2026-06-17. Owner : Information Security Officer. Reference : Risk
Register R-002 (Signing-key compromise).**

This procedure governs recovery from a loss-of-availability event on the
production signing-key custody hardware (YubiHSM / equivalent) used to sign
CarveTrace release artifacts.

It does NOT cover :

- Customer-side signing key recovery — customers own their HSMs and run
  their own recovery procedure (we provide guidance in
  `docs/security-overview.md`).
- Signing-key compromise via adversarial extraction — that triggers the
  Compromise Response Procedure (separate doc, planned Q4 2026, currently
  inlined in INCIDENT_RUNBOOK §"verify compromise" + Risk Register R-002).

## 1. Scope

The Aryamind production signing key is used to :

- Sign GitHub Releases artifacts (PGP-signed tags + signed checksums on
  release tarballs) for every commercial software release.
- Sign Docker container manifests pushed to ghcr.io/aryamind-tech/carvetrace
  via cosign keyless (the cosign workflow signs via GitHub Actions OIDC ;
  Aryamind's PGP key is the human-touchable identity).
- Sign Maven release artifacts before publishing to Maven Central (target
  Q1 2027 once we publish first release there).

The custody device is a hardware token (YubiHSM 2 or equivalent FIPS-140-2
Level-3 device) kept on the founder's primary workstation in a tamper-
evident enclosure. A backup device kept in a separate physical safe holds
a key share for recovery purposes (see §3 below).

## 2. Recovery scenarios

| Scenario | Trigger | Recovery path |
|---|---|---|
| A | Primary HSM device lost or physically damaged | Recover from backup HSM token + share-restore |
| B | Workstation lost / stolen with HSM | A + revoke + reissue procedure |
| C | Backup token lost or damaged | Recompute backup share from primary ; re-establish two-of-N quorum |
| D | Both primary + backup lost | Catastrophic — full key rotation (see §6) |
| E | Suspected adversarial extraction | Treat as D ; rotate immediately |

The procedures are layered : every scenario above includes the steps from
the lower-letter scenario.

## 3. Key-share architecture

Production signing key is split into N=3 shares using Shamir Secret Sharing
with a threshold of K=2. The shares are :

- **Share 1** — on the primary HSM (always available, used during normal
  signing operations).
- **Share 2** — on the backup HSM token, physically stored in an off-site
  safe (currently : a bank safe-deposit box in the founder's name).
- **Share 3** — sealed in a paper print-out (BIP-39 word list, qrcoded),
  stored in a fire-resistant box at a separate physical location (currently :
  a trusted lawyer's office under sealed instructions).

Recovery requires any 2 of the 3 shares. No single share is sufficient to
reconstruct the signing key.

The share boundaries are documented in a sealed envelope at the lawyer's
office, opened only on recovery.

## 4. Scenario A — Primary HSM device lost or damaged

Triggers : the HSM is reported missing, has visible physical damage, fails
self-test, or is otherwise unrecoverable on the primary workstation.

### 4.1 Stop signing operations

1. Immediately suspend every CI/CD path that touches the production signing
   key. In practice :
   - Disable the `docker-publish.yml` workflow on
     `aryamind-tech/carvetrace-cli` (Settings → Actions → Disable).
   - Disable any other workflows that invoke release-signing.
2. Post a Sev-2 update on `carvetrace.com/status` : "Production release
   signing temporarily suspended pending key-custody recovery."
3. Email all active customers : the suspension affects new releases only.
   Existing artifacts already verifying continue to verify ; the recovery
   does not invalidate previously-signed assets.

### 4.2 Acquire a fresh HSM device

1. Order a new YubiHSM 2 from Yubico (or equivalent). Lead time : 5-7
   business days in EU.
2. While waiting, gather :
   - The backup HSM token (off-site safe). Retrieve in person.
   - The paper share (lawyer's office). Retrieve in person, with the
     sealed-envelope identification.
3. Both shares now in hand at the recovery workstation (a freshly-prepared
   air-gapped laptop ; NOT the founder's primary workstation).

### 4.3 Reconstruct the signing key

1. Boot the recovery workstation from a verified Tails or Qubes USB.
2. Use `ssss-combine` (or the SSS tooling documented in the sealed
   envelope) to reconstruct the private key from shares 2 + 3.
3. Verify the reconstructed key by signing a test message + verifying
   against the published public key.

### 4.4 Provision the new HSM

1. Initialize the new HSM with new admin credentials, recorded in 1Password.
2. Import the reconstructed key. Set policy : sign-only, no extraction.
3. Verify the new HSM signs a test message + verification succeeds.
4. The new HSM becomes the new primary.

### 4.5 Re-establish backup

1. Generate fresh share splits using SSS (K=2, N=3) on the recovery
   workstation.
2. Distribute :
   - Share 1 → new primary HSM (load).
   - Share 2 → fresh backup HSM token (load).
   - Share 3 → fresh paper print-out, stored at lawyer's office.
3. Destroy the old paper share by shredding + burning.
4. Update the sealed envelope at the lawyer's office with the new SSS
   parameters.

### 4.6 Resume operations

1. Destroy the recovery workstation : reformat the USB, securely wipe the
   workstation drive.
2. Re-enable signing workflows on GitHub Actions.
3. Update status page : "Production release signing restored. No customer
   action required."
4. Issue a customer email confirming recovery completion.
5. Open a post-mortem ticket within 5 business days per INCIDENT_RUNBOOK.

### 4.7 Time budget

- Stop signing : 30 minutes.
- Acquire new HSM : 5-7 business days (lead time).
- Reconstruct key + provision new HSM : 4 hours of focused work.
- Re-establish backup + resume : 4 hours.
- Total wall-clock : 7-10 business days for a smooth recovery.

The 5-7 business-day HSM-acquisition lead time is the rate-limiter. To
shorten future recoveries, the operator may pre-stage a 3rd HSM device
in storage for emergency provisioning.

## 5. Scenario B — Workstation lost with HSM

Adds these steps to Scenario A :

### 5.1 Assume key may be compromised

The HSM is hardware-tamper-resistant + has PIN-locked unlock. However, on
the precautionary principle :

- Treat the lost HSM as if the key material may eventually be extracted.
- Plan key rotation in parallel with recovery (per Scenario D).

### 5.2 Revoke the public key

1. Publish a "key revocation notice" at carvetrace.com/security and on
   the verify.carvetrace.com release notes.
2. Update any customers with the new public key fingerprint via direct
   email.
3. Mark every release signed by the old key as "trustworthy at time of
   release but key custody event 2026-XX-YY — verify with the
   rotation-bridge proof published 2026-XX-YY."

### 5.3 Bridge proof

When the new key is in place, sign a public statement with the old key
that "this Aryamind SARL is the same custodian transitioning to public
key fingerprint $NEW." Publish the statement and its signature on
carvetrace.com/security so customers can verify both keys vouch for the
same custodian.

(The bridge proof is only valid if the old key is recoverable from the
backup shares ; if both copies are gone, fall back to Scenario D's
fresh-identity rotation.)

## 6. Scenario D — Total key loss (catastrophic)

Triggers : both primary and backup HSMs are unrecoverable, OR adversarial
extraction confirmed.

### 6.1 Stop signing

Same as 4.1.

### 6.2 Generate fresh key from scratch

1. On a fresh air-gapped recovery workstation, generate a new EC P-256
   key pair using `openssl ecparam -name prime256v1 -genkey`.
2. Verify the new key with a test sign + verify.
3. Initialize a fresh HSM with the new key.

### 6.3 Public communication

1. Publish a "key rotation event" notice on carvetrace.com/security :
   - Old key fingerprint.
   - New key fingerprint.
   - Date of rotation.
   - Rationale (lost custody / suspected compromise).
2. Email every active customer + every prospect under NDA the new
   fingerprint within 24 hours.
3. Update GitHub release pages : releases prior to the rotation event are
   marked "signed by the prior key (fingerprint X) ; cannot be re-verified
   by the new key."

### 6.4 Customer-side action

For each active customer :

- Update the verifier asset bundle's `verification/public-key.pem` to the
  new key.
- Re-issue any signed customer-facing artifacts (release notes, support
  PGP-signed messages) under the new key.

### 6.5 Build the new backup

Same as 4.5.

### 6.6 Total time budget

- 1-2 weeks wall-clock for a clean rotation, dominated by customer
  communication + verifying the rotation reached every active customer.

## 7. Pre-positioning + readiness drills

To minimize recovery time, the following should be in place at all times :

- **Primary HSM** : on the founder's workstation, in tamper-evident
  enclosure, PIN-locked.
- **Backup HSM token** : in a secure off-site location (currently : safe
  deposit box). Verified annually by physical retrieval + remount + test
  signing.
- **Paper share** : at a lawyer's office, sealed. Verified annually by
  retrieval + visual inspection (no opening).
- **Sealed envelope** : at the lawyer's office, containing SSS parameters,
  documented recovery procedure (this document), and contact details.
  Refreshed on every rotation event.
- **Annual recovery drill** : every June, conduct a tabletop exercise
  walking through the recovery procedure end-to-end without actually
  rotating. Document any gaps.

## 8. Operator action items (carry to Session 8+)

The procedure above is the target state. Current state on 2026-06-17 :

- **Primary HSM** : ✅ in place.
- **Backup HSM token** : 🔴 not in place. **Founder TODO :** procure a
  second YubiHSM 2 and store in a safe location. Target : Q3 2026.
- **Paper share** : 🔴 not in place. **Founder TODO :** establish the
  paper-share storage relationship with a lawyer's office, sealed-envelope
  procedure documented. Target : Q3 2026.
- **Sealed envelope** : 🔴 not in place. **Founder TODO :** package this
  document + SSS parameters + emergency contacts into a sealed envelope.
  Target : Q3 2026.
- **First recovery drill** : not yet conducted. Target : June 2027.

These gaps are tracked in ISMS-05 R-002 ("Production signing-key
compromise") with target completion Q3 2026.
