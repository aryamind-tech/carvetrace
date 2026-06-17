# CarveTrace case-study template

**Use this template once we have a first lighthouse customer who has consented
to a public case study (named or anonymized).** Designed to read as a credible
trust artifact for the next 50 prospects, not as marketing.

The template lives here ; the actual filled-in case study should be written
back to `/sales/case-studies/<short-slug>.md` and a corresponding
`/case-studies/<short-slug>/` page on carvetrace-site when ready.

---

# {{Customer name}} — {{one-line value statement}}

**One-paragraph header :** {{Customer}}, a {{vertical}} {{size}} headquartered
in {{location}}, deployed CarveTrace to evidence {{number}} high-risk AI
{{workflows / systems}} ahead of the EU AI Act August 2026 deadline. After a
{{N}}-week pilot, the {{customer's compliance / audit / risk}} team verified
{{number}} evidence bundles independently in their browser without involving
CarveTrace.

## Industry & context

{{Customer}} operates in the {{vertical}} industry. The specific workflow
brought under CarveTrace evidence in this engagement is a {{description of the
workflow}} — relevant under EU AI Act Annex III §{{N}} ({{reason for being
high-risk}}).

Before CarveTrace, {{Customer}} relied on {{prior approach}} for AI Act
record-keeping. The pressure that triggered the search :

- {{specific compliance deadline / regulator inquiry / customer ask / audit
  finding}}
- {{specific concern they had with the prior approach}}
- {{external trigger — PLD, Schrems II, internal audit, etc.}}

## The selection process

{{Customer}} evaluated {{N}} alternative vendors over {{weeks}} before
selecting CarveTrace. The decision criteria, ranked by their AI governance
program owner :

1. {{criterion 1, e.g. "evidence that survives the vendor"}}
2. {{criterion 2, e.g. "EU-domiciled processor, French SARL"}}
3. {{criterion 3, e.g. "no per-seat pricing trap"}}
4. {{criterion N}}

The pilot was scoped during a {{N}}-minute discovery call and started
{{N}} business days after the Order Form was signed.

## What was instrumented

{{Customer}}'s technical lead describes the integration footprint :

> "{{quote from customer's technical lead about how easy / non-disruptive the
> SDK drop-in was}}"

Specific integration changes :

- **{{language}} SDK** added to {{N}} services. Roughly {{N}} lines of code
  per service. No changes to the AI model, the inference pipeline, or the
  reviewer workflow tooling.
- **Producer signing key** generated and stored in {{HSM / KMS / Vault}}.
  Aryamind never had access to the key material.
- **Operator UI** deployed at {{ui.customer.internal-domain}} behind their
  existing reverse proxy + SSO.
- **TSA cadence** : {{customer's chosen cadence, e.g. hourly RFC 3161 anchors
  via {{TSA provider}}}}.
- **Retention policy** : {{N}} years, declared on chain.

## The pilot

The {{N}}-week pilot ran from {{start month}} to {{end month}} {{year}}. The
deliverables at each milestone :

- **End of Week 2** : first signed inference event landed on the chain.
  Verified together with {{Customer}}'s engineering team.
- **End of Week 4** : first evidence coverage report generated against
  {{N}} production decisions ; walked dossier-by-dossier with {{Customer}}'s
  AI Act program owner.
- **End of Week 6** : tamper test conducted. {{Customer}}'s internal audit
  team verified both the valid + tampered bundles in their browser. Both
  verdicts matched expectation.
- **End of Week 8** : auditor-sign-off bundle delivered. {{Customer}}'s
  Head of {{Internal Audit / Compliance}} signed the pilot acceptance form.

## The outcome

{{Customer}} converted to a {{tier}} annual subscription on {{date}}. The
pilot fee credited back against year 1.

Quantitative outcomes in the first 90 days after pilot completion :

- **{{N}} evidence bundles** generated covering {{period}}.
- **{{N}} independent verifications** by {{Customer}}'s internal audit team
  + {{N}} external audits where a regulator-side or claimant-side verifier
  produced a matching verdict.
- **{{N}} hours** saved per evidence retrieval request, vs prior approach.
- **{{N}}% reduction** in {{specific operational metric — e.g. evidence-
  retrieval cycle time, audit-response email volume}}.

Qualitative outcomes (from {{Customer}}'s AI Act program owner) :

> "{{quote about the strategic impact — e.g. shifted from defensive evidence
> production to offensive evidence-of-compliance posture}}"

> "{{quote about the auditor experience — e.g. external auditor accepted the
> bundle without follow-up evidence requests}}"

## What CarveTrace would do differently

(This section is unusual for a marketing case study. We include it because
it builds the kind of trust we want to be known for.)

- {{specific thing that went less than perfectly during the pilot}}
- {{specific thing the customer would have liked earlier}}
- {{specific feature request that came from the pilot — and that we are
  shipping in [version]}}

## Technical detail (for the technical reader)

- **Bundle structure** : the pilot generated {{N}} bundles, each containing
  {{N}} signed events. Average bundle size {{N}} MB.
- **Cryptographic posture** : ECDSA P-256 with RFC 6979 deterministic nonces,
  SHA-256 hash chain, RFC 3161 TSA anchoring via {{TSA provider}}, optional
  OpenTimestamps anchoring on a {{weekly / monthly}} cadence.
- **Verification times** : the {{N}}-event quarterly bundle verifies in
  under {{N}} seconds in the auditor's browser (WASM, single-threaded).
- **Storage footprint** : {{N}} GB at end of pilot ; projected {{N}} TB at
  end of year 1.
- **Performance impact** on the production AI workflow : {{N}} ms median
  latency added per inference (measured at the SDK call site).

## What the auditor said

(Optional section — only if the customer's internal audit function consents
to a quote.)

> "{{quote from the customer's internal auditor about the experience of
> verifying a CarveTrace bundle independently}}"

## What the regulator said

(Optional section — only if an external regulator has engaged with the
bundle and consented to quote.)

> "{{quote, if any}}"

## Links

- {{Customer's public AI policy / responsible AI report, if any.}}
- {{Customer's public CarveTrace mention, if any.}}
- Live verifier : <https://verify.carvetrace.com>.
- Pricing : <https://carvetrace.com/pricing>.

---

## Pre-publication checklist

Before publishing this case study :

- [ ] Customer's marketing function has signed off on the EN version.
- [ ] Customer's legal function has signed off on the EN version.
- [ ] Customer's compliance function has signed off on the EN version.
- [ ] No personal data appears (named individuals only with explicit
      consent ; no decision-subject data in any form).
- [ ] No competitive intelligence about {{Customer}} appears (their internal
      AI strategy, their AI vendor stack, their procurement timelines).
- [ ] Numbers are accurate (cross-checked with {{Customer}}'s technical lead).
- [ ] Quotes are verbatim and have been signed off by the quoted individual
      where named.
- [ ] The "What CarveTrace would do differently" section is honest and
      non-negative-toward-customer.
- [ ] Final version reviewed by Aryamind legal.

## FR translation (when applicable)

If {{Customer}} is in France or DACH, ship an FR version at the same URL with
`?lang=fr` or `/fr/case-studies/<slug>/`. Translation by a native French
speaker, not Google Translate.
