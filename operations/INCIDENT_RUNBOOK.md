# CarveTrace incident runbook

**Authored 2026-06-17. Internal operations doc. Public-surface excerpt is
mirrored at carvetrace.com/status §"Incident communication".**

This runbook covers the public surface we operate (the marketing site, the
verifier, sample bundles, source mirror, docs). It does **not** cover any
customer's self-hosted CarveTrace deployment — those have their own runbooks
in the Customer's environment, with our Onboarding deliverables as a starting
point.

## Severity ladder

| Sev | Trigger | Customer email | Status page update | Engineering page |
|---|---|---|---|---|
| 1 | Total public-surface outage > 15 min ; or verifier broken for > 1 hour ; or signed-release artifact corruption ; or active exploit in production. | Yes — within 60 min, all active customers. | Within 15 min. | Immediate, founder on-call. |
| 2 | Degraded verifier UX > 1 hour (e.g. > 10 s page load) ; marketing-site / docs page-load > 5 s ; sample bundle 404 ; deploy pipeline broken > 4 h. | Yes — within 4 hours, all active customers. | Within 30 min. | Within 1 hour. |
| 3 | Documentation broken link ; stale dependency advisory with no exploit path ; visual regression with no functional impact. | No (logged in next monthly digest). | Within 24 h. | Next-business-day fix. |

## Detection

Until we have a paying customer pushing real volume, detection is :

- **Synthetic checks** : the cross-implementation conformance canary runs on
  every push to master in carvetrace-verify-wasm. A failed canary blocks the
  deploy ; we are notified by GitHub Actions email.
- **Visitor reports** : `security@aryamind.com` and `contact@carvetrace.com`.
  Watch both inboxes during EU business hours.
- **Manual smoke** : the founder runs a weekly smoke test (every Monday
  09:00 CET) — open each public URL, drop a bundle into the verifier, click
  through the demo arc, verify a green badge. Takes 5 minutes.
- **Sev-1 indicators we accept downtime for** : Cloudflare's own incidents
  (cloudflarestatus.com), GitHub Actions / Pages incidents, BGP-level
  routing issues. We track but don't escalate.

When we have one paying customer, we add :

- **HTTP probes from an EU-resident probe service** (UptimeRobot Free / Better
  Uptime / Uptime Kuma self-hosted) hitting verify.carvetrace.com and
  carvetrace.com every 60 seconds. Alert via email + SMS to the founder.

When we have three paying customers, we add :

- **A second on-call** — a contractor on retainer, EU time zone, with
  documented response targets.

## Response

For Sev-1 :

1. **Acknowledge to internal log** within 15 minutes. Open a markdown file
   under `operations/incidents/YYYY-MM-DD-short-name.md` capturing :
   - First detection signal + time.
   - Affected component(s).
   - Initial hypothesis.
   - Workaround status.
2. **Update carvetrace.com/status** within 15 minutes. Change the component
   `state` field in src/pages/status.astro, commit, push. Cloudflare Pages
   redeploys within ~5 minutes ; the badge color flips.
3. **Email all active customers** within 60 minutes from
   `security@aryamind.com` :
   - One-paragraph summary.
   - Workaround if any.
   - Next update time (commit to one).
4. **Investigate + remediate**. Document every action in the incident file
   in real time — it's the post-mortem material.
5. **Status update every 4 hours during business hours** until resolved.

For Sev-2 :

Same shape, longer clock. 30-min status, 4-hour customer email, next-update
commit every 8 hours during business hours.

For Sev-3 :

Log on /status under ChangeLog, next-business-day fix.

## Post-mortem

Within 5 business days of incident resolution, every Sev-1 and Sev-2 gets a
post-mortem published at `operations/incidents/YYYY-MM-DD-short-name.md`
following this template :

```markdown
# Incident — {{short name}}

## Date + duration
- Detected : YYYY-MM-DD HH:MM CET
- Mitigated : YYYY-MM-DD HH:MM CET
- Resolved : YYYY-MM-DD HH:MM CET
- Total duration : HHh MMm
- Severity : 1 / 2

## Impact
- Components affected :
- Customer impact :
- Number of affected users (estimate) :

## Timeline
| Time (CET) | Event |
|---|---|
| HH:MM | First detection signal. |
| HH:MM | ... |

## Root cause
A clear, unambiguous statement of what went wrong, written so a non-engineer
can understand it. No "human error" without specifics — name the process or
tooling gap that allowed the error.

## Mitigations + remediations
- Immediate :
- Short-term (within 30 days) :
- Long-term (within 90 days) :

## Customer-facing follow-up
- Status updates :
- Email digests :
- Any direct customer outreach :

## What went well
- ...

## What didn't
- ...

## Action items
- [ ] Owner — what — by when
- [ ] ...
```

Post-mortems for Sev-1 incidents are also summarized in the next monthly
customer ChangeLog email.

## Disaster scenarios — pre-decided

### Scenario : Cloudflare Pages account is suspended

Probability : very low. Impact : marketing site + verifier offline.

Mitigation : the static-site source is in the carvetrace-site repo on
GitHub. Failover deploy targets in priority order :
1. Netlify (free tier, no DPA renegotiation since they are also EU-resident).
2. Vercel (paid tier, deeper relationship, but US-resident).
3. Self-hosted on an OVHcloud VPS (already paying for business email there).

Time-to-recover : 4 hours for option 1, 8 hours for option 2, 24 hours for
option 3.

### Scenario : verify.carvetrace.com is compromised

Probability : low (static site, no backend, no auth). Impact : Sev-1 — the
verifier is the customer's trust handle.

Mitigation : immediately serve a static notice from a different origin
saying "we are investigating an integrity issue, here are the SHA-256
hashes of the legitimate verifier asset bundle, here is a temporary
trustworthy URL." The legitimate verifier hashes are published in
verify-wasm's release page on GitHub.

Customer impact : minimal because customers can verify locally with the
open-source verifier (Apache 2.0, runnable from a local clone) and the
asset bundle SHA-256.

### Scenario : the founder is unavailable for > 7 days

Probability : low-medium (illness, family). Impact : everything slows down.

Mitigation : a documented on-call rotation contract with a single EU-time
contractor, activated for the duration. Contractor has read-only access to
the operations folder and the legal/contractual templates ; can answer
support emails and triage incidents but not sign contracts.

Action item : the contractor relationship is **not yet in place**. Track as
a Session 5+ TODO when funded.

### Scenario : the customer alleges their bundle does not verify

Probability : low (cross-impl harness catches verdict-divergence before
release). Impact : reputational + commercial.

Mitigation :
1. Get the bundle from the customer (with their consent, under DPA).
2. Run the CLI verifier and the WASM verifier locally against the bundle.
   Both should return the same verdict.
3. If both say VERIFIED but customer's auditor says FAILED, investigate
   whether the auditor's WASM verifier load is the legitimate one (compare
   SHA-256 of `pkg/carvetrace_verify_wasm_bg.wasm`).
4. If both say FAILED but customer's bundle was generated by their
   producer chain, walk the chain integrity (`carvetrace integrity`)
   and identify the broken link.
5. Document and post-mortem regardless of root cause.

## Standing on-call status

**As of 2026-06-17 :**

- Primary on-call : Othman (founder).
- Secondary on-call : not yet engaged.
- Detection : weekly manual smoke + GitHub Actions email + customer inbox.
- Response targets : per the severity ladder above.
- Customer base : pre-revenue, design-partner conversations only.

This status will be updated as the company grows.
