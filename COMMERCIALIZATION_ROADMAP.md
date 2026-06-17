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

## Session 2 plan (next entry point)

1. **Pricing prices live** — assuming founder accepts my recommendations or sends a delta, ship the actual prices to the pricing page.
2. **Lead-capture form on contact + pricing** — Netlify Forms or a self-hosted simple POST handler ; sends to legal@/contact@.
3. **/docs landing page** on the site — mirror the cleanest 6–8 pages from `/carvetrace/docs/` into the marketing site under `/docs/`. Targets: Architecture, Quickstart, AI Act mapping, Cloud deployment, CLI reference, SDK reference.
4. **Sales one-pager** — 1-page PDF + matching `/why-carvetrace` page on the site. Wedge from the synthesis above.
5. **Demo arc dry-run** — walk the verify.carvetrace.com → audit MD → cand-delta override path end-to-end as if a prospect would, and fix any friction.
6. **TD-RECONCILE-REPORT-GHOST cleanup** — clear deal-blocking ghost before first demo.

---

## Decision log

| Date | Decision | Why |
|---|---|---|
| 2026-06-17 | Privacy/ToS/DPA in EN only for v1 — no FR translations | B2B EU procurement accepts English ; FR translation cost is non-trivial and the audit's "DACH/FR site material is recommended" finding applies to marketing copy, not legal docs |
| 2026-06-17 | Security page declares no certs honestly | "We hold what we say we hold" — buyers respect the honest gap-assessed-not-certified line ; misrepresenting in-progress controls is a fast way to lose a deal in due diligence |
| 2026-06-17 | DPA shows 48-hour breach notice (not 72) | Signals seriousness ; if we ever miss 48h we just notify and explain ; 72h is regulator's deadline, not customer's expectation |
| 2026-06-17 | Pricing recommendation = per-high-risk-system × decision volume, NOT per-seat | Matches the unit the AI Act regulates ; matches OneTrust's inventory-size anchor ; avoids the small-compliance-team per-seat ceiling |
| 2026-06-17 | Free WASM verifier stays free | Aligns with the wedge ("third-party re-verifiable without trusting the vendor") and the buyer research's "PLG top-of-funnel" — gating it would kneecap the differentiation |
