# Session A OTS seed — handoff to Session B

This file records the real OpenTimestamps anchor fired at the end of Session A.
Session B uses it to demonstrate the upgrade path against real Bitcoin.

## Fixture

- **Fired at** : 2026-05-18T05:25:31Z (06:25 local Europe/Paris)
- **Bitcoin tip at fire time** : 949897 (mainnet, queried from `blockstream.info`)
- **OTS calendar** : `https://alice.btc.calendar.opentimestamps.org/digest`
- **Carve-data dir used** : `~/carvetrace-sample/ai-data` (4 events ; pre-existing sample)
- **Signing key used** : `~/carvetrace-sample/keys/producer-key.pem`
- **Public key (for verify)** : `~/carvetrace-sample/keys/producer-pubkey.pem`
- **Report file** : `/tmp/CARVETRACE_OTS_SESSION_A_SEED.json` (also copied to
  `carvetrace/CARVETRACE_OTS_SESSION_A_SEED.json` so it survives `/tmp` cleanup)
- **Producer fingerprint** : `b6c2b33d2faccb42d1f9671ee970ee9695236eec72c5fb051fc01b835557d0a0`

## Initial verification (sanity check that pre-upgrade state is honest)

```
$ ./target/carvetrace verify /tmp/CARVETRACE_OTS_SESSION_A_SEED.json \
    --public-key ~/carvetrace-sample/keys/producer-pubkey.pem
✓ File type           : REPORT
  Schema              : carvetrace.report.v1
  Verdict             : VERIFIED
  Period (HLC)        : 1778819133465 → 1778819172963
  Events              : 4
  Anomalies           : 0
  Producer fingerprint: b6c2b33d2faccb42d1f9671ee970ee9695236eec72c5fb051fc01b835557d0a0
✓ Attestation         : VALID
✓ Range completeness  : VERIFIED (4 events committed by range_merkle_root)
⏳ TSA anchor 1/1    : PENDING_BITCOIN_CONFIRMATION (OpenTimestamps:https://alice.btc.calendar.opentimestamps.org/digest)
                        Partial proof valid ; not yet bundled into a Bitcoin block. Re-run `carvetrace tsa upgrade-ots` after ~1-6h to upgrade.
Overall: VERIFIED ✓
```

The `PENDING_BITCOIN_CONFIRMATION` line is the honest "anchored but not yet in
Bitcoin" state. This is the v0.3 behaviour we want : never claim Bitcoin
confirmation that hasn't happened.

## Expected upgrade window

- **Earliest** : 2026-05-18T05:35Z (~10 min, single Bitcoin block confirmation)
- **Realistic** : ~1-2 hours (typical OTS calendar batching)
- **Latest** : 2026-05-18T11:25Z (6 hours, 6-confirmation comfort window)

## Session B steps

1. Confirm Bitcoin tip moved past block 949897 :

   ```bash
   curl -s https://blockstream.info/api/blocks/tip/height
   ```

2. Run the upgrade :

   ```bash
   cd ~/projects/carvetrace-cli
   ./target/carvetrace tsa-upgrade-ots /tmp/CARVETRACE_OTS_SESSION_A_SEED.json --write
   ```

   Expected output (verbatim sample to look for) :

   ```
   Found 1 TSA anchor(s) ; checking each for OTS upgrade...
     [1/1] OpenTimestamps:https://alice.btc.calendar.opentimestamps.org/digest — UPGRADED ✓ block <NNNNN> (nTime=<unix>, ok via blockstream+mempool)

   Summary: 1 upgraded, 0 pending, 0 failed, 0 skipped.
   Persisted 1 upgrade(s) to /tmp/CARVETRACE_OTS_SESSION_A_SEED.json as proto-binary. NOTE: report signature is now stale ; re-sign via the producer key path to regenerate the Attestation.

   Upgraded anchor chain heads (for explorer cross-check):
     block <NNNNN>  chain-head=<64-hex>
   ```

3. **Operator browser cross-check (B3(a))** : open Blockstream.info, look up
   block `<NNNNN>` reported above, take a screenshot showing the block exists
   on Bitcoin mainnet and was mined around 2026-05-18 ~05:30-11:25Z. Save the
   screenshot for the ship report.

4. Re-run verify to see the Bitcoin-confirmed verdict (note : because
   `--write` rewrote the report as proto-binary in step 2, the verify call
   takes the proto-binary path now ; the Attestation is stale post-upgrade,
   so verify will WARN on attestation — that is expected v0.3 behaviour
   documented in `tsa-upgrade-ots --help`) :

   ```bash
   ./target/carvetrace verify /tmp/CARVETRACE_OTS_SESSION_A_SEED.json \
       --public-key ~/carvetrace-sample/keys/producer-pubkey.pem
   ```

   The `⏳ PENDING_BITCOIN_CONFIRMATION` line should now be replaced by :

   ```
   ✓ TSA anchor 1/1    : OpenTimestamps:...
                         BITCOIN BLOCK <NNNNN> (nTime=<unix>)
                         Cross-checked by java-opentimestamps (2-explorer consensus, see security-known-limitations.md)
   ```

## What this proves

If Session B produces the output above with a real Bitcoin block reference
that can be independently confirmed on Blockstream.info via browser, the
pitch claim *"events anchored in the Bitcoin blockchain via OpenTimestamps"*
is defensible : a third party with no trust in CarveTrace can verify, against
the public Bitcoin chain, that the events in this report existed by the time
that block was mined.
