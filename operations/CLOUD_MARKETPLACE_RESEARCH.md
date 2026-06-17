# Cloud Marketplace research — AWS, Azure, GCP

**Authored 2026-06-17. Decision document for whether and when to list
CarveTrace on AWS Marketplace, Azure Marketplace, and Google Cloud
Marketplace. Working answer at the bottom : DEFER until we have €300K ARR.**

## Why marketplaces matter to AI Act buyers

Per the Session 1 GTM research brief :

- **19% of all enterprise software purchasing** in 2026 flows through cloud
  marketplaces.
- **MACC / EDP draw-down** (multi-year customer commitments to AWS / Azure /
  GCP) is a procurement compression accelerator — buyers can spend committed
  cloud budget on marketplace SaaS in days instead of months.
- For **EU regulated buyers** specifically, AWS Marketplace EU + Azure
  Marketplace EU listings reduce procurement friction more than for US
  buyers, because the marketplace's local-entity contracting can substitute
  for some of the EU-vendor verification work.

The downside : marketplaces take a cut (3-15% depending on tier + contract
type), require transactability engineering work to integrate, and add a
sub-processor to the customer's DPA flow (the marketplace operator itself).

## What it costs to list — for each major marketplace

### AWS Marketplace

**Eligibility :** Any AWS Partner Network seller registered as a SaaS vendor.
Registration is free ; takes ~6 weeks end-to-end.

**Listing options :**
1. **Free trial** — fully free, lead-capture only. No revenue mechanic.
2. **BYOL (Bring Your Own License)** — listing only, customer transacts
   outside AWS. Lowest engineering cost. AWS reduces visibility ranking for
   BYOL.
3. **SaaS Subscription** — pay-as-you-go via AWS billing. **5% transaction
   fee** (reduced to 3% for ISVs in good standing > 1 year). Requires
   metering integration (the customer's usage is reported back to AWS in
   real time).
4. **SaaS Contract** — annual commit, AWS bills the customer once + remits
   to ISV. **3% transaction fee for Channel Partner Private Offers.**
5. **Professional Services** — listing of pilot/implementation services.
   8% fee.

**Engineering work for SaaS Subscription :**
- Customer authentication via AWS SAML federation.
- AWS Marketplace SDK integration for entitlement + metering.
- Per-tenant accounting + reporting.
- Marketplace-billing webhook handlers.
- 2-week certification process before listing goes live.

**Engineering work for SaaS Contract :**
- AWS Marketplace SDK for entitlement.
- Annual contract activation flow.
- Less metering work than Subscription.

**Self-hosted-product caveat :** CarveTrace is self-hosted. The standard
AWS Marketplace SaaS listing assumes the vendor hosts the runtime. For
self-hosted products the path is :
- **AMI listing** : we publish a pre-baked AMI containing the CarveTrace
  CLI + adapters + a startup script. Customer launches it in their VPC.
  Charged per EC2-instance-hour or annual contract.
- **Container listing (ECR Public + Marketplace)** : we publish a container
  image. Customer runs it in their EKS / ECS / Fargate.
- **Helm chart listing** : same as container, packaged for Helm.

The AMI / container / Helm paths are realistic for CarveTrace. The SaaS
Subscription path is not (we'd be lying about hosting).

### Azure Marketplace

**Eligibility :** Microsoft Partner Network membership. ~4 weeks to first
listing.

**Listing options :**
1. **Contact Me** — lead capture, no transaction. Free.
2. **Free Trial** — same.
3. **BYOL** — same as AWS.
4. **Transact (SaaS)** — Azure billing, **3% transaction fee** if integrated
   with Azure Marketplace SaaS Fulfillment API. Drops to flat fee on Private
   Offer above $1M ACV.
5. **Container offer** / **VM image offer** for self-hosted distribution.

**Engineering work :** similar shape to AWS. Container offer is the most
realistic for CarveTrace.

**Microsoft co-sell** : becoming a "Co-sell Ready" partner unlocks
introductions from Microsoft's enterprise sales team. Takes 6-12 months to
qualify ; requires customer references + technical validation.

### Google Cloud Marketplace

**Eligibility :** Google Cloud Partner. ~4 weeks to first listing.

**Listing options :** similar to AWS — SaaS, container (via Kubernetes
Marketplace), VM image, Helm chart.

**Fee structure :** **3% transaction fee** on Marketplace SaaS, similar to
Azure.

**Smallest of the three marketplaces** by EU enterprise consumption ; useful
once we have GCP-resident customers, less of a forcing function for the
first 5 deals.

## Cumulative engineering + commercial cost to list on all three

Pessimistic estimate (founder-led, no marketplace specialist) :

- **Container packaging + Helm chart** : 2 weeks engineering.
- **Marketplace SDK integration** (entitlement + metering, per marketplace) :
  3 weeks engineering, per marketplace.
- **Per-marketplace certification + documentation** : 1 week × 3.
- **Per-marketplace contractual setup** (Partner agreement, banking, tax) :
  2 weeks legal + admin, mostly serial across the three.
- **Marketing material adaptation** (per-marketplace listings, screenshots,
  videos) : 2 weeks.

**Total : ~3-4 months of founder-led work.** Or ~6-8 weeks per marketplace
if we list one at a time.

## When the marketplace play pays off

The marketplaces are a customer-acquisition channel and a procurement-
compression channel. They pay off when :

1. **The customer already prefers marketplace transaction.** EU enterprises
   with a large MACC commit and an internal "use the marketplace" mandate
   benefit immediately.
2. **The customer's procurement cycle without the marketplace would take
   > 3 months.** Marketplace compresses to 5-10 business days.
3. **The customer-side champion has procurement-cycle anxiety.** Even
   without a hard mandate, "let's go through the marketplace" is a way to
   make compliance review go faster.

For our first 5 design partners — IAPP-floor relationships, founder-led
ABM — none of the marketplaces accelerate the deal. The bottleneck on those
deals is product credibility and legal review, not procurement velocity.

The marketplaces become relevant for deal 6-15, where we're being asked
into RFPs we didn't originate.

## Recommendation : defer

**Do not list on any marketplace until €300K ARR.**

Rationale :
- The opportunity cost of 3-4 months of founder engineering work is
  higher than the marketplace acceleration for deals 1-5.
- The marketplaces require a "transactable SaaS" engineering surface that
  is contrary to our self-hosted positioning ; container/AMI listings are
  possible but introduce new operational risk we don't need pre-revenue.
- The 3-5% transaction fee is a real cost that compounds against our
  pricing model.
- AWS specifically requires demonstrable customer traction before
  prioritizing partner support ; we don't have it yet.

## When the gate flips

Activate the marketplace work when **two of three** of the following are
true :

1. **€300K ARR** (3-5 paying customers at Growth / Enterprise tier).
2. **A signed prospect specifically asks for marketplace transactability**
   as a deal-closing condition.
3. **A Microsoft / AWS / Google partner manager initiates contact** because
   our public traction is visible to their PartnerCentral indexing.

At that point :
- Hire or contract a marketplace specialist (a 3-month engagement, ~€30K
  budget) to do the engineering + listing work in parallel across the
  three marketplaces.
- Lead with **Azure Marketplace** (Microsoft enterprise pre-sales overlap
  with our ICP is strongest).
- Follow with **AWS Marketplace** (broader EU enterprise consumption).
- Defer **Google Cloud Marketplace** until a GCP-resident customer
  specifically asks.

## What we can do NOW that helps when the gate flips

Without doing the listing work, we can prep the surface :

1. **Container the commercial software** — even if we don't list it, having
   a `Dockerfile` + Helm chart in the carvetrace-cli repo accelerates the
   container-listing work later. Estimate : 1 week.
2. **Document the cloud-deployment patterns** — already partially done in
   docs/cloud-deployment-guide.md. Add per-cloud sub-pages (AWS /
   Azure / GCP-specific patterns).
3. **Document the metering hook** — even if we don't wire it to AWS APIs,
   define how the CarveTrace chain emits a "billable inference event" so
   it's pluggable.
4. **Maintain a "marketplace-readiness" tracker** in this doc — when AWS
   asks "are you ready", we can answer.

None of these are urgent. They get done as natural product-roadmap items,
not as a marketplace-specific sprint.

## Founder-only decisions surfaced

When the gate flips :

1. Which marketplace specialist firm to engage. **Recommended shortlist :
   Tackle.io, Suger.io, Trader Joe** — all dedicated marketplace-as-a-
   service vendors. Tackle is the safest brand. Suger is the most
   technically capable. Trader Joe is the cheapest.
2. Whether to pursue Co-sell Ready (Microsoft) — meaningful for upmarket,
   requires investing in formal customer references.
3. Pricing strategy on marketplace : do we hold list price (and absorb the
   3-5% fee) or surcharge to maintain margin ? Default recommendation :
   hold list price for the first 12 months as a customer-acquisition
   investment.
