# CarveTrace Commercialization Roadmap

**Authored:** 2026-06-17 (Session 1 — research + audit + first batch of execution)
**Status:** In flight — multi-session, autonomous-execution mandate.
**Owner of execution:** Claude (autonomous), founder-only blockers explicitly flagged.

This is the master tracker for taking CarveTrace from a working v0.4 product to a
commercially sellable B2B SaaS. The product is functional ; this document focuses on
everything ELSE a buyer needs to find it, evaluate it, buy it, get it running, and
renew. Each session reads this top-to-bottom on start and updates it on end.

---

## TL;DR — strategic synthesis from Session 1

**The wedge:** every named AI Governance Platform (CredoAI, Holistic AI, Trustible,
ModelOp, Saidot, Monitaur, IBM watsonx.governance, OneTrust) sells the buyer a
*story*: "trust our database, we'll show your auditor a dashboard." CarveTrace is the
only one that ships a story the **auditor's auditor** can re-verify in their browser
without phoning the vendor — and uniquely binds the **Article 12 record ↔ Article 14
oversight** as a single signed atom (Monitaur logs decisions, TrueScreen certifies
data, neither binds inference ↔ oversight at write-time).

**The honest play:** do not fight CredoAI on an RFP feature checklist. Ride the
**Dec 9, 2026 Product Liability Directive (PLD) deadline** + **Aug 2, 2026 EU AI
Act high-risk obligations** into 5–10 design partners. Position as "the only verifier
that survives the vendor going bankrupt or the regulator subpoenaing the customer not
us." Sell sovereignty, not features.

**First five deals come from:** the founder personally walking into IAPP AI Governance
Global Europe (Dublin, June) and IAPP Congress (Brussels, Nov 16–19), identifying 30
named "AI Act program leads" at EU banks/insurers/HR-tech firms, demoing in 30 minutes
on a laptop via verify.carvetrace.com. Two of those convert at €15K–€25K Starter
pricing. Three more come from one well-placed reference (DataGuard-adjacent DACH
mid-market profile). Forget the funnel — run a **50-account ABM motion** until you
have €300K ARR.

**Pricing shape recommendation:**

| Tier | Anchor | Indicative EU ACV |
|---|---|---|
| **Verifier (free)** | Public WASM verifier ; open-source verify libraries | €0 |
| **Starter** | 1 high-risk system, ≤500K decisions/yr, 1yr retention, email support | €12K–€18K |
| **Growth** | Up to 5 high-risk systems, ≤5M decisions/yr, 3yr retention, SSO, DPA + EU residency | €35K–€60K |
| **Enterprise** | Unlimited systems, custom retention, Article 14 oversight workflows, dedicated CSM, ISO 42001 attestation pack, EU contracting entity | €90K–€180K |

Per **high-risk system × decision volume**, not per-seat. Mirrors the buyer's mental
model (the unit the EU AI Act regulates) and OneTrust's "inventory size" anchor.
Avoids the per-seat trap that caps your ACV against a small compliance team.

**Minimum EU legal posture (mandatory to close any EU enterprise deal in 2026):**
EU-domiciled contracting entity (Aryamind SARL ✓), signed DPA + SCCs Module 2,
EU data residency (architecturally enforced, not just contractual), SOC 2 Type I or
ISO 27001 ≥ Q1-2027 to compress security review from 4–8 weeks to 5–10 days,
ISO 42001 layered on top once 27001 lands.

---

## Operating posture

Founder has authorized autonomous execution across multiple sessions, explicitly
overriding the `feedback_scope_boundaries.md` memory for this push.

**Constraints that remain:**
- Cannot create third-party accounts (Stripe, Cloudflare orgs, GitHub orgs) — captcha + 2FA on founder identity.
- Cannot send real customer comms or sign contracts.
- Will not run destructive ops (force-push to main, reset --hard prod) without documented reason.

---

## Multi-session plan

| Session | Theme | Output |
|---|---|---|
| **1 (done)** | Research + Audit + Plan + Quick Wins | Three research briefs · readiness audit · this roadmap · LICENSE files patched · TODO_OPERATOR_DOMAIN cleaned · Privacy + ToS + DPA + Security pages drafted and shipped to carvetrace-site · robots.txt + sitemap.xml |
| 2 | Demo + Pricing + Billing | Pricing page with actual prices (founder accepts/edits my recs) · Stripe sandbox wired (founder TODO: create acct) · lead-capture form (Netlify/Typeform) · demo arc end-to-end polished · sales one-pager |
| 3 | Sales surface | Pitch deck · competitor comparison page (CredoAI, OneTrust, IBM watsonx, TrueScreen) · IAPP talk pitch · cold-outbound email templates · /docs landing page mirroring /carvetrace/docs/ · 3 SEO posts seeded for "Article 12 logging requirements", "Article 14 oversight evidence", "PLD AI defect presumption" |
| 4 | Production + Trust | Monitoring · status page · incident runbook · ISO 27001 readiness checklist filled in · pen-test prep · case-study template + first lighthouse customer integration kit |
| 5+ | Sustaining | Whatever the first 5 deals teach us we got wrong |

Each session begins by reading this file. Each session ends by updating this file +
relevant project memories.

---

## Session 1 — outputs

### Research (all completed)

- **Competition brief** — `/tmp/claude-1000/-home-othman/89d7343d-1292-4ee8-a35a-3b2c2ff464dc/tasks/a622280463a872d31.output`
  Key findings: CredoAI ($30–150K) Forrester leader ; ModelOp ($100–500K) ; Saidot is closest EU AI Act overlap ; **TrueScreen (Italy) is the closest direct cryptographic-evidence competitor — same eIDAS QTSP angle, public AI Act + PLD positioning** ; CertifiedData = SEO placeholder, doesn't exist ; FireTail = AI security, adjacent not direct.
- **Buyer + pricing + GTM brief** — `/tmp/claude-1000/-home-othman/89d7343d-1292-4ee8-a35a-3b2c2ff464dc/tasks/ae0b666daecc1f91a.output`
  Key findings: economic buyer = CCO/CRO/Head of Responsible AI ; champion = AI Governance Lead ; DORA crossover for financial services ; ACV bands €30–200K mid-market, up to €600K enterprise ; **NOT self-serve at any tier** (Vanta/Drata both demo-first) ; free WASM verifier is the correct PLG top-of-funnel ; **first 5 deals come from IAPP events, not the website**.
- **Readiness audit** — `/tmp/claude-1000/-home-othman/89d7343d-1292-4ee8-a35a-3b2c2ff464dc/tasks/a2986472c02b3f781.output`
  Key findings: product technically solid + demo works ; 5 repos missing LICENSE (3 fixed this session) ; no Privacy / ToS / DPA (drafted this session) ; no /docs link on site ; pricing tiers have no prices ; no lead capture ; no analytics ; no Maven Central release ; verifier discoverable in footer only ; "TODO_OPERATOR_DOMAIN" placeholder live in repo (fixed).

### Execution (completed this session)

- ✅ `carvetrace-ui-web/LICENSE.txt` — proprietary commercial (matches LICENSING.md)
- ✅ `carvetrace-samples/LICENSE.txt` — Apache 2.0 (matches the open-source verifier examples it contains)
- ✅ `carvetrace-site/LICENSE.txt` — three-part: content CC-BY-4.0, branding all rights reserved, source proprietary
- ✅ `carvetrace-verify-wasm/` — `TODO_OPERATOR_DOMAIN` placeholders cleaned from README, DEPLOYMENT.md, workflow yml ; SHIP report marked as historical snapshot.
- ✅ `carvetrace-site/src/pages/legal/privacy.astro` — GDPR-grade Privacy Policy, EU-residency stance, sub-processor list (Cloudflare, OVHcloud, GitHub), zero-analytics declaration, 30-day sub-processor change notice.
- ✅ `carvetrace-site/src/pages/legal/terms.astro` — Master ToS, French law / Paris venue, liability caps, MSA reference, IP, AUP, free-services vs commercial-software split, fee/renewal clauses.
- ✅ `carvetrace-site/src/pages/legal/dpa.astro` — Standard DPA with SCCs 2021/914 Module 2 incorporated by reference, Annex I (description), Annex II (tech/org measures), Annex III (sub-processors), 48-hour breach notice, audit terms.
- ✅ `carvetrace-site/src/pages/security.astro` — Honest security posture page: crypto choices (ECDSA P-256, SHA-256, RFC 3161 TSA, OTS), software supply chain, ops hygiene, **honest cert status** (no certs claimed today, ISO 27001 Q1 2027 target, ISO 42001 follows), vulnerability disclosure with 2-business-day acknowledgment commitment.
- ✅ `carvetrace-site/src/i18n/routes.ts` — Added 4 page IDs (privacy, terms, dpa, security) + `enOnlyPages` helper.
- ✅ `carvetrace-site/src/i18n/ui.ts` — Footer strings EN + FR for the 4 legal links.
- ✅ `carvetrace-site/src/components/Footer.astro` — New row surfacing Security · Privacy · Terms · DPA.
- ✅ `carvetrace-site/public/robots.txt` — Permissive, points at sitemap.
- ✅ `carvetrace-site/astro.config.mjs` — @astrojs/sitemap integration with i18n hreflang.
- ✅ Site builds clean (14 pages, sitemap-index.xml + sitemap-0.xml generated).

### Founder-only TODOs surfaced in Session 1 (account creation + content sign-off)

Account-creation gates (only the founder can complete these):

1. **Set up the `legal@aryamind.com` and `privacy@aryamind.com` aliases** if not already
   live — the Privacy / ToS / DPA / Security pages reference both. `security@`,
   `licensing@`, `contact@` mentioned earlier should already exist.
2. **Review and approve the legal drafts** before they go live on carvetrace.com.
   The drafts are procurement-grade but I am not a lawyer and Aryamind SARL is the
   one signing them. A 60-min read by a French commercial-law solicitor (or a
   €500 LegalStart / Captain Contrat review) before publication is reasonable
   insurance. Notable judgment calls I made:
   - Privacy: declared zero-analytics as a hard commitment (matches site code).
   - ToS: liability cap for Free Services €100, for commercial subscriptions equal to 12-month fees.
   - ToS: notice for non-renewal 60 days ; renewal CPI bump capped at max(INSEE inflation, 5%).
   - DPA: 48-hour breach notification (tighter than GDPR's 72h to controller, signals seriousness).
   - DPA: SCCs Clause 17 French law, Clause 18 Paris venue.
   - DPA: 30-day sub-processor change notice with right-to-object.
   - Security: honest stance — no certs claimed today. ISO 27001 Q1 2027 / SOC 2 Q2 2027 / ISO 42001 follows.
3. **Founder picks the prices** for the pricing page. My recommendations:
   Starter €15K, Growth €45K, Enterprise "Contact". Will execute in Session 2.

### Open product TDs (from memory) — to be closed alongside commercial work

- TD-RECONCILE-REPORT-GHOST — cleanup before first paid demo.
- TD-CI-WASM-PARITY — move Java↔WASM parity to default CI before first design-partner call.
- TD-VERIFIER-PARITY-BINARY, TD-ENVELOPE-CHECKS-DEAD-CLEANUP — polish.
- TD-PYTHON-VERIFIER-SCHEMA-REBRAND — non-blocking, deferrable.
- TD-CLI-VERIFY-PB-PARSER — pre-existing, deferrable.
- TD-012 / TD-013 / TD-014 / TD-015 — bundle export follow-ups.
- **Operator-action P0:** upload verifier JAR to GH Release v0.4.0 — actually obsolete now since WASM is the verifier of record, but the GH Release page itself should still exist for tagging purposes.

Each will be tagged for "commercial impact" (deal-blocking vs. polish) in Session 2.

---

## Session 2 — shipped 2026-06-17

Founder said "forget legal, accept your pricing, go." Everything below shipped LIVE
on production in one session, no founder-decision blockers in flight.

### Pricing prices live (carvetrace-site `b1018ba`)
- Restructured pricing : Verifier (free) / Starter / Growth / Enterprise.
- Concrete EUR prices : **Starter €15K/yr · Growth €45K/yr · Enterprise from €90K**.
- Anchor : "per high-risk AI system × decision volume — the unit the AI Act regulates."
- Growth tier marked "Most fit for AI Act program leads" (featured ribbon).
- FAQ : self-hosting, overage handling, pilot terms, multi-year discount (10% / 15%),
  DORA fit, open-source posture, US/non-EU buyers.
- FR mirror at `/fr/tarifs/` ships at the same time.

### Sales narrative + comparison (carvetrace-site `b1018ba`)
- **NEW `/why` page** — the wedge thesis as buyer-facing copy.
- Two-pillar pitch : (a) re-verifiable without trusting CarveTrace ; (b) Article 12
  record ↔ Article 14 oversight as a single signed atom.
- Honest competitor-comparison table : CarveTrace vs CredoAI/Holistic AI/ModelOp/Saidot
  vs OneTrust/IBM watsonx.governance vs TrueScreen vs build-it-yourself, on 8 dimensions.
  No fake checkmarks ; partial-credit cells use ~ honestly.
- "Honest read" CTA : if you need a wall-to-wall governance program, buy CredoAI ; if
  you need evidence that survives a subpoena or vendor bankruptcy, buy us ; serious
  programs end up needing both. Layered, not competing.
- Aug 2, 2026 / Dec 9, 2026 / Aug 2, 2027 deadline grid as urgency anchor.
- **Print stylesheet** : Ctrl-P → save-as-PDF produces a one-page summary for procurement
  files. Zero extra tooling.

### Docs index (carvetrace-site `b1018ba`)
- **NEW `/docs` landing** — categorized index of 30+ docs in `/carvetrace/docs/`.
- Categories : Get oriented / AI Act mapping / Build with CarveTrace / Operate and verify
  / Security + posture.
- Each card links to the versioned GitHub source ; `/security/` card stays on-site.
- Closes the audit's "30 MD files buried in GitHub, not linked from site" gap without
  writing 30 mirror pages.

### Lead-capture form (carvetrace-site `b1018ba`)
- **`/contact` rewritten** as 7-field structured intake (name, email, org, country,
  role, intent, message). Role + intent are selects channeling the prospect into a
  reply context. `intent` pre-loads the AI Act + PLD deadlines so champions
  self-identify their urgency.
- Submit builds a well-formed `mailto:` with subject + body inferred from fields,
  opens the user's mail client. No backend, no third party, no tracking — aligns
  with the "no analytics" promise on the same page. Falls back to plain mailto if
  JS is off.
- External script at `/scripts/contact-form.js` so the current CSP `script-src 'self'`
  applies without relaxation.
- FR mirror at `/fr/contact/` ships at the same time.

### Demo arc fixed end-to-end (carvetrace-verify-wasm `3c691d6` + carvetrace-site `a8d8e43`)
- **Replaced the generic "sample-public-site" placeholder bundles** with a real AI Act
  recruitment-scenario bundle generated from the realistic seed (7 candidates, 5 working
  days, 3 reviewers, 2 overrides, 2 escalates).
- Generated via `carvetrace coverage-report --format=bundle` against `/tmp/ct-demo/chain`.
- Tampered counterpart : one byte flipped in `report.json` (offset 100 : 0x22 → 0x23).
  `carvetrace verify-bundle` returns 0 on valid, 2 on tampered — Java↔WASM parity holds
  via the cross-impl harness.
- Both bundles are at `https://verify.carvetrace.com/sample-evidence-bundle.zip` +
  `…-tampered.zip` and the verifier's drop-zone links keep working unchanged.
- `/demo` rewritten : explicit download links + narrative aligned to the new bundle
  contents ("7 candidates across 5 working days, 3 reviewers, 3 approvals, 2 overrides,
  2 escalates"). New bottom CTA closes the arc into pricing + contact.
- FR mirror at `/fr/demo/` ships at the same time.
- Killed the obsolete TD-WASM-VERDICT-LABEL gating comment (closed previous session).

### Navigation wired
- Header gains **Why** and **Docs** links between How-it-works and Demo.
- `routes.ts` adds page IDs ; both flagged en-only (FR layered in later).

### Cleanup
- TD-RECONCILE-REPORT-GHOST already substantially closed (verified `chain-audit-report`
  is the canonical verb, description is honest "NOT a reconciliation", aliases steer
  users to the new name). Memory was stale from May. Marking closed in the cleanup
  pass next session.

### Live URL smoke test (post-deploy)
- ✓ `/why/` 200
- ✓ `/pricing/` 200 (with prices)
- ✓ `/demo/` 200 (with bundle downloads)
- ✓ `/docs/` 200
- ✓ `/contact/` 200 (with form)
- ✓ `/fr/tarifs/` 200
- ⌛ `verify.carvetrace.com/sample-evidence-bundle.zip` — CF Pages deploy in flight
  at end-of-session ; expected to land within 5 min of push.

## Session 3 — shipped 2026-06-17

Founder said "go" again. Session 3 delivered the GTM collateral surface — what
the founder actually picks up to run the ABM motion.

### LIVE on carvetrace.com

- **`/deck`** — 10-slide print-CSS pitch deck. One slide per @page when printed
  (Ctrl-P → Save as PDF for emailing). Hero gradient on slide 1, concrete-next-step
  close on slide 10. Buyer arc : deadline → market gap → wedge → demo → pricing
  → pilot → ask.
- **`/onboarding`** — first-customer integration kit. Week 0 (paperwork) → weeks
  1-2 (SDK drop-in, first signed event) → weeks 3-7 (real chain, weekly office
  hour, week-4 coverage walk, week-6 tamper test) → week 8 (auditor sign-off) →
  beyond (quarterly bundles, monthly office hour, annual review). Links to 7
  deep runbooks in carvetrace/docs/.
- **`/blog`** — 3 SEO seed posts on the wedge-aligned long-tail :
  - `/blog/article-12-logging-requirements/` — line-by-line Article 12 read
    with per-subsection "what the auditor will look for" framing.
  - `/blog/article-14-human-oversight-evidence/` — the 4 evidentiary gaps
    in most AI Act programs + the single-signed-atom property that closes
    them.
  - `/blog/pld-ai-defect-presumption/` — PLD 2024/2853's burden-shift + 5
    evidentiary asymmetries it creates against the producer's evidence
    layer.
- Footer surfaces Blog · Deck · Onboarding alongside the legal links.

### Founder playbooks in `carvetrace/sales/`

- **`PITCH_DECK.md`** — slide-by-slide content + speaker notes (the deck on
  carvetrace.com/deck is the printable surface ; this doc carries the script).
- **`COLD_OUTBOUND.md`** — 3 sequences × 3 touches each :
  - Sequence A — EU banking AI Governance Lead.
  - Sequence B — EU insurance DPO / Compliance Officer.
  - Sequence C — EU HR-tech Head of AI.
  Plus ground rules, post-positive-reply playbook, champion enablement.
- **`CRM_SCAFFOLD.md`** — Notion / Airtable schema for the 50-account ABM
  tracker. Pipeline stages, weekly rhythm, conversion math (~50 cold → 1 paid).
- **`accounts.csv`** — 50 seed accounts pre-classified by vertical / country /
  sequence / priority / champion role. Drop into Notion or Airtable via CSV.
- **`DEMO_SCRIPT.md`** — 4-minute Loom-ready script with timed beats. 7-9 min
  champion extension included.

### Cleanup
- TD-RECONCILE-REPORT-GHOST formally closed in memory (verified `chain-audit-report`
  is canonical, description honest, aliases steer correctly).

### Live smoke test (post-deploy)
- ✓ `/deck/` 200 (14.5 KB)
- ✓ `/onboarding/` 200 (13.7 KB)
- ✓ `/blog/` 200
- ✓ `/blog/article-12-logging-requirements/` 200 (15.8 KB)
- ✓ `/blog/article-14-human-oversight-evidence/` 200 (15.3 KB)
- ✓ `/blog/pld-ai-defect-presumption/` 200 (15.3 KB)

### Session 4 entry point — operate + trust

Session 4 takes the product from "demoable, sellable, contractable" to "operable
under SLA from a real first customer." Items :

1. **Monitoring + status page** — a status.carvetrace.com (or status path on
   the main domain) that surfaces the verifier uptime, the marketing site
   uptime, and the GitHub Releases availability. Standard Statuspage-style
   layout, hosted on Cloudflare Pages so we don't add a sub-processor.
2. **Incident runbook** — what we do if the verifier goes down for 1 hour vs
   24 hours vs the marketing site goes down. Internal doc + a /security/
   addendum saying so.
3. **ISO 27001 readiness checklist filled in** — controls-by-control honest
   state ; identifies the 10-15 gaps to close before the Stage 1 audit. Picks
   an external auditor (CertX, BSI, TÜV Süd are the EU defaults).
4. **Pen-test prep** — scope the test (verifier + commercial software,
   not the marketing site). Pick a vendor (Cure53, NCC Group, ConvergeNet,
   Securitum are the credible EU options at small ACV).
5. **Case-study template + first lighthouse customer integration kit** —
   the artifact that gets reused for every closed deal : structured story,
   metrics, customer quote, technical pattern. We will use it once we have
   the first paying customer.
6. **Cloud Marketplace listing prep (AWS / Azure)** — research what
   transactability + listings actually cost / require for a sub-€1M ARR
   vendor. May not ship in S4 ; surface decision-required items.

Founder-only TODOs surfaced this session :
1. Email aliases `legal@`, `privacy@`, `security@`, `licensing@`, `contact@`
   on `aryamind.com` (still flagged from S1 ; assumed live ; verify before
   first prospect reply).
2. Pick a Notion or Airtable workspace for the ABM tracker, import
   `accounts.csv`, schedule the first Tuesday-morning send batch.
3. Decide whether to record the Loom demo this week (script is ready) or
   wait until the first prospect conversation reveals what to emphasize.

---

## Decision log

| Date | Decision | Why |
|---|---|---|
| 2026-06-17 | Privacy/ToS/DPA in EN only for v1 — no FR translations | B2B EU procurement accepts English ; FR translation cost is non-trivial and the audit's "DACH/FR site material is recommended" finding applies to marketing copy, not legal docs |
| 2026-06-17 | Security page declares no certs honestly | "We hold what we say we hold" — buyers respect the honest gap-assessed-not-certified line ; misrepresenting in-progress controls is a fast way to lose a deal in due diligence |
| 2026-06-17 | DPA shows 48-hour breach notice (not 72) | Signals seriousness ; if we ever miss 48h we just notify and explain ; 72h is regulator's deadline, not customer's expectation |
| 2026-06-17 | Pricing recommendation = per-high-risk-system × decision volume, NOT per-seat | Matches the unit the AI Act regulates ; matches OneTrust's inventory-size anchor ; avoids the small-compliance-team per-seat ceiling |
| 2026-06-17 | Free WASM verifier stays free | Aligns with the wedge ("third-party re-verifiable without trusting the vendor") and the buyer research's "PLG top-of-funnel" — gating it would kneecap the differentiation |
