# CarveTrace — cold outbound playbook (founder use)

**Authored 2026-06-17. Three named-account sequences, three touches each.
Founder-led ABM ; no SDR layer. Use these as scripts, personalize per account.**

## Ground rules (read before sending any of these)

1. **Personalize the first line.** Never send a touch where the first sentence
   could apply to any prospect. Spend 30 seconds on their LinkedIn / a recent
   announcement / a public RFP. Show you read it.
2. **Sign with your full name + the company line + the verifier URL.** Compliance
   buyers verify (heh) that you exist. The verifier URL is the credibility play.
3. **Three touches max in each sequence.** If they don't reply by touch 3, mark
   the account no-response in the CRM and come back in 90 days.
4. **Subject lines stay under 60 characters.** Outlook truncates around 70.
5. **EU prospects : send between 09:00 and 11:00 CET on Tuesday / Wednesday /
   Thursday.** Avoid Mondays (drowned in weekend backlog) and Fridays (already
   in weekend mode).
6. **Never claim certifications you don't hold** (ISO 27001 / SOC 2 / ISO 42001).
   The `/security` page tells the truth — when a prospect challenges, link there.
7. **If they reply "interesting, send me your deck"** — reply within 4 hours
   with the PDF from `carvetrace.com/deck` (Ctrl-P → Save as PDF) + a Calendly /
   Cal.com link to 30 min. Don't make them work to schedule.
8. **Reply window = 1 business day.** Faster than them is a feature.

---

# Sequence A — EU banking AI Governance Lead

**Target ICP** : Head of AI Governance / Head of Responsible AI / Model Risk
Management Lead at top-50 EU banks. Public companies, AI deployed in credit
decisioning + KYC + customer-service AI. Often new role (created 2024–2025
post-AI Act announcement).

**Why they buy** : public reporting + ECB / EBA + national regulator pressure
+ Article 12 + 14 are explicit asks in their internal AI Act program plans.

## Touch A1 — Day 0, Tuesday morning

**Subject** : `{{Bank}}'s Article 12 evidence — re-verifiable in 5 minutes`

```
Hi {{First name}},

{{Open with one personalized sentence — e.g. "Saw your team's October
AI risk-management update at {{public event}} — the Article 12 evidence-
retention point landed hard."}}

Two questions most {{country}} banks are working through right now :

1. When the regulator asks "show me Article 12 evidence for this credit
   decision", can you hand them something they can verify themselves
   without trusting your vendor's database ?
2. Is your Article 14 human-oversight log cryptographically bound to
   the AI inference it reviewed — or just sitting in the same database
   somewhere ?

CarveTrace is the only AI Act evidence layer where the answer to both
is yes — and the only one whose verifier runs in the auditor's browser,
WASM, no account, Apache 2.0.

We have a real bundle at verify.carvetrace.com you can drag in for
30 seconds. Seven CV-screening decisions, three reviewers, one override
where the AI was wrong. VERIFIED in your browser.

Worth a 30-minute conversation before the August deadline ?

— Othman
   Founder, Aryamind SARL (carvetrace.com)
   verify.carvetrace.com
```

## Touch A2 — Day 4, Thursday morning

**Subject** : `Quick follow-up on {{Bank}}'s Article 12 evidence`

```
Hi {{First name}},

Following up on the note from Tuesday — I know AI-governance inboxes
are buried right now.

One concrete thing I can do for you in 15 minutes : I'll take any
production AI workflow you'd list under your Article 16 inventory,
and walk you through what a CarveTrace evidence bundle would look
like for it. No commitment, no demo deck — just the bundle, your
auditor's view of it, and the failure mode when someone tampers.

If you'd rather skim, here's the one-pager :
  carvetrace.com/why  (prints to a single page for the file)

— Othman
```

## Touch A3 — Day 12, Tuesday morning

**Subject** : `Last note — PLD applies Dec 9, 2026`

```
Hi {{First name}},

Last note on this for now ; happy to revisit closer to the Q4.

One thing that's underrated by most AI governance programs at the
moment : the Product Liability Directive 2024/2853 starts applying
9 December 2026 and shifts the burden of disclosure to the producer
when a claimant alleges harm.

If your AI Act evidence requires {{Bank}} to be the sole custodian
to defend it — that's an exposure the PLD doesn't forgive.
CarveTrace closes it because the evidence stays verifiable without us.

If this becomes relevant later this year, you know where to find me.

— Othman
   contact@carvetrace.com  ·  carvetrace.com/why
```

---

# Sequence B — EU insurance DPO / Compliance Officer

**Target ICP** : DPO + Head of Compliance + Solvency II programme leads at EU
insurers (life + health + auto + cyber). Often dual-hat with the Head of Legal.
AI in claims triage, fraud detection, underwriting, customer churn prediction.

**Why they buy** : EIOPA AI guidelines + Solvency II governance + dual-burden
of GDPR + AI Act + DORA. Especially DPOs already exhausted by Schrems II
documentation are receptive to "EU-domiciled, self-hosted, verifier you run
yourself" as a relief story.

## Touch B1 — Day 0, Wednesday morning

**Subject** : `For {{Insurer}}'s DPO : an AI Act story without a new sub-processor`

```
Hi {{First name}},

{{Personalized line — e.g. "Saw {{Insurer}}'s 2026 ESG report
mention AI claims-triage as an emerging risk area. The Art-12
evidence story for that workflow is where most of my conversations
start."}}

Most AI Act compliance vendors expand your sub-processor list and
your transfer-impact-assessment count. CarveTrace doesn't — we are
self-hosted on your infrastructure. The signing keys, the chain, the
bundles stay with you. We are an Aryamind SARL — French company, EU
residency by default.

Two things insurance compliance teams keep flagging when we talk :
- AI Act Article 14 evidence is the bottleneck (oversight decisions
  in spreadsheets / Slack, not cryptographically bound to the
  inference they reviewed).
- DORA's ICT third-party register is a separate fire ; self-hosted
  means we are rarely a Critical ICT Third-Party.

Want a 30-minute walkthrough on the bundle structure ? I can show
how a claims-triage workflow looks once it's emitting.

— Othman
   Founder, Aryamind SARL (carvetrace.com)
   verify.carvetrace.com (try it now — no signup)
```

## Touch B2 — Day 5, Wednesday morning

**Subject** : `One bundle, one auditor, one 5-minute test`

```
Hi {{First name}},

Following up on last week. I'll keep this short.

verify.carvetrace.com hosts a real CarveTrace evidence bundle right
now. Open it. Drag the bundle on the page. Read VERIFIED. Drag the
tampered version on the page. Read FAILED. That's the entire
auditor experience.

If your internal audit team would find that valuable — for any
production AI workflow at {{Insurer}} — I'd love 30 minutes.

DPA + sub-processor list are pre-published at carvetrace.com/legal/dpa
so your team can pre-empt the procurement review.

— Othman
```

## Touch B3 — Day 14, Tuesday morning

**Subject** : `Wrapping up — staying in your inbox for the rest of 2026`

```
Hi {{First name}},

I won't keep nudging — but two dates that I think will matter to
{{Insurer}}'s 2026 plan :

  · Aug 2, 2026 — AI Act high-risk obligations bind.
  · Dec 9, 2026 — PLD strict liability + presumption of defect for AI.

If either of those triggers a re-think of how {{Insurer}}'s
evidence layer is structured, the door is open.

  carvetrace.com/why         (the one-pager)
  carvetrace.com/pricing     (concrete EUR, no "contact sales")
  verify.carvetrace.com      (try the verifier)

— Othman
   contact@carvetrace.com
```

---

# Sequence C — EU HR-tech Head of AI

**Target ICP** : Head of AI / CTO / Head of Product at EU HR-tech firms (ATS
vendors, sourcing platforms, video-interview AI, skills-assessment platforms,
recruitment-marketing) — 50–500 employee scale. AI is the product, not an
internal tool ; their customers (employers) are about to be deployers under
the AI Act and will push compliance back upstream.

**Why they buy** : their large enterprise customers are about to ask "give us
your Article 12 + 14 evidence pipeline as part of vendor onboarding". HR-tech
firms that can answer "yes, here's a bundle the auditor can verify" win the
RFP ; those that can't lose it. They are the deployers' deployers.

## Touch C1 — Day 0, Thursday morning

**Subject** : `When {{HR-tech firm}}'s enterprise customers ask about Article 12`

```
Hi {{First name}},

{{Personalized line — e.g. "Saw {{HR-tech firm}}'s announcement
about the new {{product}} feature — congrats on the launch."}}

A pattern in HR-tech right now : the moment a large enterprise
customer realizes their AI screening workflow is a high-risk AI
system under the EU AI Act (Annex III §4(b)), they push back on
their HR-tech vendor : "give us the Article 12 evidence pipeline,
and the Article 14 oversight events, in a format our auditor can
verify."

CarveTrace is the layer that lets you answer "yes, here's the
bundle." Self-hosted SDK, drops into your existing API. Your
customer's auditor opens verify.carvetrace.com in their browser
and verifies the bundle without you having to be in the loop.

We have a real CV-screening sample on verify.carvetrace.com you
can try right now. Seven decisions, three reviewers, one override
where the AI was wrong about a candidate's job title and the
human caught it.

Worth 30 min ? If {{HR-tech firm}} hasn't been pushed yet,
you will be — happy to walk through what a typical first-customer
ask looks like and how this maps to your current pipeline.

— Othman
   Founder, Aryamind SARL (carvetrace.com)
   verify.carvetrace.com
```

## Touch C2 — Day 4, Thursday morning

**Subject** : `Three things HR-tech enterprise buyers ask about AI Act`

```
Hi {{First name}},

Quick follow-up. In conversations with EU enterprise HR buyers
this quarter, three asks keep coming back to their HR-tech vendors :

1. "Where is the Article 12 record of every screening decision
   this AI made for our applicants ?"
2. "Where is the Article 14 cryptographic binding to the recruiter
   who reviewed it ?"
3. "How do we verify these records without trusting your platform ?"

The third one is the killer — and the one most HR-tech vendors
answer with "log in to our dashboard." The buyer's compliance team
then says "no, we want to verify without you in the loop."

We solve all three. Verifier runs in the buyer's browser. Bundle is
self-contained. You can hand it to them or let them download it.
No CarveTrace login on their side.

15 minutes ?

— Othman
```

## Touch C3 — Day 12, Tuesday morning

**Subject** : `Last note — {{Competitor}}'s recent customer ask`

```
Hi {{First name}},

Closing the loop on this. A note that might land :

{{One sentence on a public AI Act ask one of their competitors
or customers made — e.g. "Saw HiBob mention they're rolling out
AI Act-evidence APIs in Q3 — that pressure is going to hit every
HR-tech vendor in this space."}}

CarveTrace plugs into an HR-tech vendor's existing SDK in a few
days. Direct engineering access during the pilot. 60-day pilot,
modest fee that credits back if you convert.

If you want to stay one ahead of the procurement asks, the door
is open :

  carvetrace.com/pricing   (Starter is €15K/yr — sized for an
                            HR-tech pilot)
  verify.carvetrace.com    (try the verifier yourself)

— Othman
   contact@carvetrace.com
```

---

# Notes for following up after a positive reply

When a prospect replies with "send me the deck" or "let's talk" :

1. **Reply within 4 hours** with :
   - The deck PDF (export from carvetrace.com/deck via Ctrl-P).
   - A scheduling link with 4–6 EU-business-hours slots in the next 5 business days.
   - A one-sentence next-step ("I'll bring a workflow ready to instrument if you have one in mind, otherwise we can pick one on the call").

2. **Before the call**, look up :
   - Their public AI deployments (any press, blog, conference talks).
   - Their procurement page (security questionnaires, DPA template).
   - Their LinkedIn (champion role, tenure, prior experience).

3. **On the call (30 min)** :
   - First 5 min : their context (workflow, AI Act program state, audit history).
   - Next 10 min : the demo, live, on verify.carvetrace.com.
   - Next 10 min : pilot scope conversation.
   - Last 5 min : concrete next step (calendar another call with the technical lead, send the DPA, send a pilot SoW).

4. **End every call with a written next step** sent within 24h.

## Champion enablement

Once a champion is engaged, give them ammo for their internal sell :

- The `/why` one-pager PDF (print from carvetrace.com/why).
- The DPA pre-published at carvetrace.com/legal/dpa.
- The Security page at carvetrace.com/security.
- The verifier URL — "show your CISO, no signup".

The internal sell at the prospect's side is usually the hardest part. Make the
champion's job easy.
