# CarveTrace — 4-minute demo script (founder use)

**For Loom / OBS / Camtasia / live screen-share.** 4 minutes is the right length
for a cold-prospect intro ; expand to 7–9 minutes for a champion-enabled call by
adding the dossier walkthrough at minute 3.

## Setup before pressing record

1. Browser window : minimum 1280×720, ideally 1920×1080.
2. Tabs ready (in this order, left to right) :
   - `https://carvetrace.com/why`
   - `https://verify.carvetrace.com`
   - `https://carvetrace.com/pricing`
3. Download both sample bundles to your `~/Downloads` folder before recording :
   - `sample-evidence-bundle.zip`
   - `sample-evidence-bundle-tampered.zip`
4. Close every other application. Set "Do Not Disturb" for the duration.
5. Webcam picture-in-picture optional ; if used, bottom-right corner only.
6. Voice : compress to a soft normalization profile (use Krisp or built-in mic
   noise suppression).

## Script (timestamps are spoken-pace targets)

---

### 0:00 — 0:20 · The hook

**(Show /why tab.)**

> "Hi, I'm Othman from CarveTrace. We're a small French SARL building one
> thing very specifically : the cryptographic evidence layer underneath any
> AI governance program in the EU. In the next four minutes I'll show you the
> property no other AI Act tool ships, and why it matters when the Product
> Liability Directive kicks in this December."

Scroll slowly down the /why page so the wedge ("Two properties no competitor
ships") is visible. Don't read it ; just let the reader's eye land on it.

---

### 0:20 — 0:55 · The wedge

**(Stay on /why ; zoom in to "Two properties no competitor ships".)**

> "Every AI governance platform on the market — CredoAI, OneTrust,
> Holistic AI, IBM watsonx.governance — asks your auditor to trust their
> database. Their dashboard says VERIFIED, and your auditor takes it on
> faith.
>
> CarveTrace ships evidence your auditor's auditor can re-verify in their
> browser, without phoning us, without an account, without trusting that
> we are alive next year. The verifier is open-source under Apache 2.0.
> Your evidence outlives the vendor."

Pause for half a second.

---

### 0:55 — 2:30 · The demo (the actual proof)

**(Click into the verify.carvetrace.com tab.)**

> "This is verify.carvetrace.com. It's a static page that loads a WebAssembly
> verifier into your browser. Nothing leaves your machine — the bundle, the
> verdict, none of it. Let me show you."

Drag `sample-evidence-bundle.zip` onto the drop zone.

**(Wait for the VERIFIED badge.)**

> "VERIFIED. That bundle has seven AI screening decisions in it, over five
> working days, with three different reviewers. Three approves, two
> overrides, two escalates. The verifier just walked every event, checked
> every signature, checked the RFC 3161 timestamps, and checked the
> human-oversight binding for every decision."

Optionally : scroll down through the rendered dossier. Stop at the **cand-delta
override** card.

> "This one's worth pausing on. The AI said 'poor fit', 0.34 confidence. A
> human reviewer named alice.recruiter looked at the same CV and overrode
> with the rationale " — read out the rationale verbatim from the dossier —
> 'The AI scored poor fit off the Analyst II job title alone. Actual
> responsibilities — team of six, C-suite KPI ownership — match a senior
> IC role. Overriding to advance.'
>
> That rationale is cryptographically bound to that specific AI inference.
> Not in a database somewhere — by hash, in the signed payload. That's
> Article 14 evidence airtight against Article 12. No competitor ships this."

**(Now drag `sample-evidence-bundle-tampered.zip` onto the page.)**

> "Same bundle. One byte flipped inside the signed report — the kind of
> change someone might make to rewrite history after the fact."

**(Wait for the FAILED badge.)**

> "FAILED. The signature no longer matches. The verifier caught it in
> milliseconds. You cannot change a CarveTrace bundle without leaving a
> trace any third party can see."

---

### 2:30 — 3:15 · The pricing

**(Click into the /pricing tab.)**

> "Pricing is on the page, not behind a 'contact sales' wall. Self-hosted
> across every tier. We never host your data. The verifier you just used
> is free, forever, no account.
>
> Starter is 15K euros a year — one high-risk AI system, up to half a
> million decisions a year, one-year retention. Growth is 45K — five
> systems, five million decisions, three years' retention, SSO, signed
> DPA. Enterprise starts at 90K and includes the ISO 42001 attestation
> pack once we hold it.
>
> The unit is per high-risk system × decision volume — the unit the
> AI Act regulates. Not per seat. Your compliance team can be small ;
> the price doesn't punish you for that."

---

### 3:15 — 3:50 · The pilot path

> "Every commercial relationship starts with a 60-day technical pilot.
> Week one, the SDK drops into your existing AI workflow — typically
> 5 to 15 lines of code, no model change. Weeks two through seven, a real
> chain emits real evidence. Week eight, you hand a bundle to your
> internal auditor and they verify it in their browser. The pilot fee
> is modest and credits back against your first annual subscription if
> you convert."

---

### 3:50 — 4:00 · The close

> "If your team is preparing for August 2026 or December 2026, I'd love
> a 30-minute conversation. Email is contact@carvetrace.com. Everything
> I just showed you is at carvetrace.com. Thanks for the four minutes."

---

## Optional 7–9 minute extension (champion-enabled call)

Between minutes 2:30 and 3:15, insert a deeper dossier walkthrough :

> "Let me open the same bundle as a regulator would read it."

Show the rendered report PDF (it's inside the bundle — extract from the ZIP
into a screen window). Walk :

- **The header** : verdict (PARTIAL / 4 of 8 capabilities), period covered,
  decisions in period (14), oversight coverage rate (100%).
- **The capability summary table** : which AI Act articles passed, which had
  gaps, what the recommended remediation is per gap.
- **The per-decision dossier section** : one card per sampled decision. Point
  at the EXCEPTION badge on the cand-delta override. Point at the "Cryptographic
  link" assertion and the collapsed Mechanics block.
- **The Hash Appendix** : "every truncated hash in the dossier is here with its
  full 64-character hex value, so the auditor can spot-check against the raw
  events.proto in the bundle."

Then continue to the pricing slide.

## After recording

1. Trim head and tail tightly. No dead time.
2. Add chapter markers at the timestamps above so prospects can jump.
3. Export at 1080p / 30fps / H.264. Audio in AAC 128kbps.
4. Host on Loom (preferred) or Vimeo (privacy-respecting hosting). Avoid
   YouTube — the tracking is incompatible with our privacy stance.
5. Embed link goes on `carvetrace.com/demo` as a "Watch the 4-minute version"
   link above the existing narrative. Recording is the asynchronous backup ;
   the live demo on the verifier is still the primary call.
6. Update this script whenever the verifier UI changes or the bundle contents
   change.
