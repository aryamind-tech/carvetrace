# CarveTrace — 10-slide pitch deck (founder use)

**Authored 2026-06-17. Designed for a 5–7 minute IAPP-floor pitch ; expands to 15 min
with the demo slide opened in the browser. Speaker notes are below each slide.**

Two formats ship from this content :

- **This markdown** — slide-by-slide content + speaker notes. Drop into Keynote /
  Google Slides ; one slide per top-level `##` section. Quote the slide-content
  block as the slide body, the notes block as speaker notes.
- **`/deck/` on carvetrace-site** — same content as a print-CSS one-slide-per-page
  HTML deck. `Ctrl-P → Save as PDF` produces a 10-page deck suitable for emailing.

---

## Slide 1 — Title

**Slide content**

```
CarveTrace
Cryptographic AI Act evidence
your auditor can re-verify
without trusting us.

Aryamind SARL · carvetrace.com · 2026
```

**Speaker notes**

> Open with the headline. Pause. "CarveTrace is the only AI Act evidence layer
> whose verdict survives the vendor going bankrupt. That's the one sentence I want
> you to remember." Hand a business card. Move on.

---

## Slide 2 — The problem (Aug 2, 2026)

**Slide content**

```
On August 2, 2026 — 47 days from today —
EU AI Act Article 12 (record-keeping) +
Article 14 (human oversight) bind for
every high-risk AI system.

National regulators get investigative
powers. Fines reach €15M / 3% global
turnover. Penalties up to €35M for the
worst categories.

Most enterprises have a governance
program ; few have evidence
a third party can verify.
```

**Speaker notes**

> If they're at IAPP they know the date. Don't over-explain. The point is to
> distinguish "we have a program" (most have this) from "we have re-verifiable
> evidence" (almost nobody has this). Land the gap, move on.

---

## Slide 3 — The deeper problem (PLD Dec 9, 2026)

**Slide content**

```
December 9, 2026 :
Product Liability Directive 2024/2853
extends strict liability and
presumption of defect to AI software.

When a claimant alleges harm, the
burden of disclosure shifts to
the producer.

If your evidence requires you to be
alive to defend it,
your evidence is not evidence.
```

**Speaker notes**

> This is the slide that turns the deck from compliance to existential. The PLD
> deadline is less famous than Aug 2026 but it's the one that creates demand for
> evidence that "survives the vendor." Watch for the nod ; if they nod, skip to
> slide 5 and double-time. If they squint, take the time to walk slide 4.

---

## Slide 4 — The market answer today (the gap)

**Slide content**

```
What every AI Governance Platform
ships today :

  Trust our database.
  We'll show your auditor a dashboard.

CredoAI · Holistic AI · ModelOp · Saidot ·
OneTrust · IBM watsonx.governance · ServiceNow ·
Vanta · Drata.

All of them : if the vendor disappears,
the regulator subpoenas them, or
their tenant database leaks —
your evidence goes with it.
```

**Speaker notes**

> Name the vendors. People know them. You're not bashing — you're naming the
> common pattern. Vendor-database backed. Verdict depends on vendor cooperation.
> Land it as "this is fine for governance dashboards, it's not fine for evidence."

---

## Slide 5 — The wedge (what we do differently)

**Slide content**

```
CarveTrace ships evidence that
your auditor's auditor can
re-verify in their browser
without phoning us.

Two properties, no competitor ships :

  1. Re-verifiable without trusting CarveTrace.
     WASM verifier, Apache 2.0.
     Auditor opens verify.carvetrace.com.
     Drops your evidence bundle.
     Gets VERIFIED in seconds. No account.

  2. Article 12 ↔ Article 14 bound at write-time.
     Every AI inference is cryptographically bound
     to the human-oversight event that reviewed it.
     A single signed atom.
```

**Speaker notes**

> This is the slide that does the differentiation. Land both pillars. Pillar 1
> is about sovereignty over the verdict. Pillar 2 is about closing the
> Art-12-vs-Art-14 gap nobody else closes. Use the phrase "single signed atom"
> twice — it sticks.

---

## Slide 6 — Show, don't tell

**Slide content**

```
A real CarveTrace bundle is sitting at
verify.carvetrace.com right now.

  Seven AI screening decisions.
  Five working days, three reviewers.
  Two overrides, two escalates, three approves.
  Including one decision where the AI said
  "poor fit (0.34)" and a human overrode
  with rationale.

  Click it. Drag the bundle. Read VERIFIED.
  Flip one byte. Watch FAILED.

  Same verifier your regulator will use.
  Same verdict you'll see.
```

**Speaker notes**

> Open the browser. verify.carvetrace.com. Drop the valid sample. Show VERIFIED.
> Drop the tampered sample. Show FAILED. Read the dossier on the valid bundle
> — point at the cand-delta override with the real-narrative reviewer rationale.
> This is the moment that closes the deal. If they're going to engage, this is
> where they start asking real questions.

---

## Slide 7 — Pricing

**Slide content**

```
Per high-risk AI system × decision volume.
The unit the regulation regulates.
Self-hosted across every tier.
EUR, excluding VAT.

  Verifier   — €0      (free, forever, no account)
  Starter    — €15K/yr (1 system, ≤500K decisions)
  Growth     — €45K/yr (5 systems, ≤5M decisions,
                        SSO, DPA, EU residency)
  Enterprise — from €90K (unlimited, ISO 42001 pack,
                          named CSM, DORA fit)

  2-yr commit : −10%.   3-yr commit : −15%.
```

**Speaker notes**

> Pricing is on the slide. No "contact sales" theater. The point is to land that
> we price on the unit they're going to be audited against, not per-seat. If
> they ask "what counts as a high-risk system" — point at slide 8.

---

## Slide 8 — What we mean by a "high-risk AI system"

**Slide content**

```
One production AI workflow you would
list under Article 16 as a deployer
or provider :

  · one résumé-screener
  · one credit-decisioning model
  · one biometric matcher
  · one tariff-eligibility classifier
  · one triage-prioritization model

  ↓
  one signed CarveTrace chain
  ↓
  one quarterly evidence bundle
```

**Speaker notes**

> Concrete examples. Walk through one or two ; ask which of their workflows is
> closest. This is where you start finding the pilot scope.

---

## Slide 9 — Pilot path

**Slide content**

```
60-day technical pilot, one workflow.

  Week 1   : SDK drops into your existing code.
             No model change. No data leaves
             your perimeter.
  Week 2-7 : Real chain emitting. One quarter's
             worth of evidence accumulates.
             Direct engineering access.
  Week 8   : Hand a bundle to your internal
             auditor. They verify it in their
             browser. They sign off.

Modest pilot fee. Credits back against
your first annual subscription if you convert.

Talk to me after this session.
```

**Speaker notes**

> Don't apologize for the pilot fee — it's a quality filter, and the convert-and-credit
> mechanic makes it costless if the pilot succeeds. The crucial point : 60 days
> ends with a bundle the auditor verifies and signs off. That is the conversion
> moment.

---

## Slide 10 — Ask + close

**Slide content**

```
We are looking for 5 design-partner
customers across EU banking, insurance,
HR-tech, and public sector — each with
one high-risk workflow live by Aug 2.

If that's you :

  · Demo today, 30 minutes — at any open
    table, or virtually next week.
  · Pilot scope conversation this month.
  · Bundle in their auditor's hands by Sept.

contact@carvetrace.com
verify.carvetrace.com    (try it now)
carvetrace.com/why       (the one-pager)
```

**Speaker notes**

> Always close with a concrete next step. The ask is small (30-min demo) and
> the pilot is bounded. If they say "send me the deck", reply by EOD with the
> PDF + a calendar link. If they say "talk to my CISO" — that's the second-best
> outcome, take the CISO's name, follow up the same day.

---

## Optional Slide 11 — FAQ stack (use only if asked)

Only walk these if the prospect raises them. Otherwise leave them off the printed deck.

| Question | One-line answer |
|---|---|
| "Are you ISO 27001 / SOC 2 / ISO 42001 certified?" | Gap-assessed, not certified. ISO 27001 Stage-1 Q4 2026, certificate Q1 2027 ; ISO 42001 layers on after. Listed honestly on /security. |
| "Where does the data live?" | On your infrastructure. We are self-hosted in every tier. We never host customer data. |
| "What if you go bankrupt?" | Your evidence keeps verifying. The verifier is open-source ; the protocol is open. You can re-build a verifier from the proto definitions in a week if you ever needed to. |
| "Why not OneTrust's AI Governance module?" | OneTrust is great for the governance program. CarveTrace is the evidence layer underneath. Most serious programs need both. We don't compete on the policy-pack feature checklist — we win on cryptographic sovereignty over the verdict. |
| "Do you support [our SDK language]?" | Java + Python SDKs ship today. Spring Boot starter ; RocksDB / JDBC / Kafka / S3 / Filesystem adapters. WASM verifier in Rust. Need something else, name it. |
| "What about DORA?" | Self-hosting means we are rarely a Critical ICT Third-Party in the formal DORA sense. Enterprise tier ships with the DORA-fit pack : risk profile, sub-processor list, exit-plan documentation. |
| "Open-source posture?" | Verifier + protocol = Apache 2.0. Producer SDKs + server + UI = proprietary. Full matrix at LICENSING.md. |
| "Pricing in USD?" | Same prices, paid in EUR. EU AI Act reaches US providers under Art. 2 whose output is used in the EU — we sell internationally on the same card. |

---

## Format guidance for whoever lays this out in Keynote / Slides

- Carve/Trace wordmark on every slide footer (left).
- Page number bottom-right ("3 / 10").
- Use only `#15803d` (emerald) and `#18181b` (zinc) for type. Background `#ffffff`.
  No stock photography. No gradients.
- Use the Carve/Trace font pair : Inter SemiBold for headings, Inter Regular for body.
  JetBrains Mono only for the hash chips on the demo slide.
- Slide 6 (demo) : full-bleed screenshot of verify.carvetrace.com VERIFIED card +
  the dossier excerpt from the cand-delta override.
- Slide 7 (pricing) : table layout, no decorative icons.
- Slide 10 (close) : three QR codes (contact email, verifier URL, /why one-pager).
  Generate via any offline QR generator ; embed as SVG.

The print-CSS HTML deck at `/deck/` on the marketing site renders all of this
automatically — open it, hit Ctrl-P, save as PDF. That PDF is sufficient for
emailing if Keynote isn't available.
