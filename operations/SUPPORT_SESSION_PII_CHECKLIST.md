# Aryamind SARL — Support-Session PII Handling Checklist

**Authored 2026-06-17. Owner : Data Protection Officer. Reference : Risk
Register R-009 (PII accidentally shared in support triage).**

This checklist governs every customer-support session — screen-share,
log-share, attached file, debug-tunnel — where customer-personal-data may
be inadvertently disclosed to Aryamind. It enforces the data-minimization
posture committed in the DPA §3.2 and the Privacy Policy §5.

Use this checklist for every support engagement, even if the customer has
not explicitly raised personal-data concerns. The default assumption is
that personal data may surface ; the checklist makes the handling
deliberate.

## Pre-session — before the session starts (within 1 hour of the engagement)

The Aryamind support engineer :

- [ ] Confirms the customer's role + their authority to share the data
      they intend to share. For an enterprise customer this is typically
      the named technical contact on the Order Form ; if the requester is
      not the named contact, escalate to confirm authority before
      proceeding.
- [ ] Reviews the customer's DPA + Order Form for any specific data-
      handling clauses that augment the default policy.
- [ ] Confirms a working channel for the session :
      - Live screen-share : prefer the customer's Jitsi / Whereby / company
        Zoom over Aryamind-side hosting.
      - Asynchronous log share : prefer the customer's encrypted file-
        share platform (SharePoint / Drive / Confluence) with time-
        limited access ; second choice is email with the log inline.
      - Avoid : Slack / messaging that doesn't have a documented retention
        + deletion process.
- [ ] Sends the customer the pre-session reminder template (Section 4
      below) at least 30 minutes before the session.

## During the session — the moment data starts flowing

The Aryamind support engineer :

- [ ] Verifies on screen-share start that no notifications / inboxes /
      browser tabs unrelated to the session are visible on the customer's
      screen.
- [ ] At the first mention of any potentially-personal-data field
      (subject identifier, raw input text, customer-employee name in a
      log), pauses the session and confirms with the customer whether
      the data is intended for sharing.
- [ ] If the data was unintentionally shared, requests the customer redact
      and re-share rather than continuing with the unredacted version.
- [ ] Does not screenshot, copy, or download any customer data unless
      explicitly requested for follow-up troubleshooting AND the customer
      explicitly authorizes retention.
- [ ] If retention is authorized, the engineer states the retention
      period explicitly (default 90 days unless customer specifies
      shorter) and the deletion confirmation method.

## Post-session — within 24 hours of session end

The Aryamind support engineer :

- [ ] Deletes any local copies of customer data within 24 hours unless
      explicit retention was authorized. "Delete" means : `shred` (Linux)
      / `srm` (macOS) / "Secure Delete" (Windows) plus emptying trash.
- [ ] Removes any references to specific customer-data values from the
      session ticket. The ticket may reference patterns ("the input
      contained PII"), not values ("the input contained 'jane@bigco.com'").
- [ ] If a screenshot or recording was made for troubleshooting purposes,
      stores it with the customer reference in a folder labeled
      "RETAIN-UNTIL-YYYY-MM-DD" and adds a calendar event to delete it on
      that date.
- [ ] Confirms with the customer in writing (email reply on the original
      ticket thread) that no customer data has been retained outside the
      explicit retention scope.

## Periodic check — once per month

The DPO :

- [ ] Reviews all open "RETAIN-UNTIL-YYYY-MM-DD" folders. Deletes any
      that have reached or passed their retention date.
- [ ] Reviews the past month's support-session tickets for any pattern
      indicating data-handling gaps (multiple sessions involving the same
      customer's PII, repeated unredacted sharing). Surfaces patterns to
      the ISO for procedure review.
- [ ] Updates this checklist if a support-session edge case reveals a
      gap.

## Annual review

The DPO + ISO :

- [ ] Re-read this checklist against the past year's support-engagement
      patterns.
- [ ] Update sub-process retention assumptions if the support process
      has materially changed.
- [ ] Refresh the customer-facing pre-session reminder template
      (Section 4) if relevant.

## Pre-session customer reminder template

```
Subject: Pre-session note — data handling for our support session at HH:MM

Hi [Customer name],

A quick reminder before our session at [time + date] :

CarveTrace operates a data-minimization posture in support. We don't
need to see raw subject data (CV text, decision details, customer
records) to troubleshoot most issues. Logs, hashes, configuration
snippets, error stack-traces, and synthetic test cases are usually
sufficient.

Before the session, please redact :
- Names, emails, and other direct identifiers of your end users /
  subjects / employees.
- Free-text fields that contain personal commentary.
- Real-CV text or document content (a placeholder works for
  troubleshooting).
- Any data outside the specific issue being investigated.

During the session, if you accidentally share something that contains
unredacted PII, we'll pause and ask you to redact + re-share. No
penalty for honest mistakes ; we just won't continue with the
unredacted version.

After the session, we delete any artifacts we received within 24 hours,
unless you explicitly ask us to retain them for follow-up. If we do
retain anything, we'll confirm the retention period and the deletion
method in writing.

If you'd prefer to share the data via your own encrypted file-share
rather than a live screen-share, that works too — please share a
time-limited link.

Thanks. See you at the session.

— [Engineer name]
```

## Reference

This checklist supports :

- **DPA §3.2** — Aryamind acts as Customer's processor only during
  contracted support sessions ; data deletion after issue closure is
  the documented commitment.
- **Privacy Policy §5** — Customer-confidential data is collected only
  for support-triage purposes, retained per the schedule.
- **ISMS-04 Asset Inventory §1.2** — CUSTOMER-CONFIDENTIAL information
  class.
- **ISMS-05 R-009** — the risk that this checklist treats.
- **ISMS-07 Operational Controls Catalog §7** — Privacy + data handling
  control row.

## Approval

Approved by the DPO (founder, dual-hat), effective 2026-06-17.
Acknowledgment recorded via the Git commit that brings this document into
effect. Every Aryamind engineer who joins after the first hire receives
this checklist on day 1 per ISMS-06 §2.4.
