# CarveTrace ABM CRM scaffold

A 50-account ABM tracker schema, designed to live in **Notion** or **Airtable**
without needing a Salesforce / HubSpot license. Build for the first €300K ARR —
graduate when you have it.

## Files in this folder

- `accounts.csv` — 50 seed accounts pre-classified by vertical + sequence + priority.
  Import into Notion (use Database → Import CSV) or Airtable (use "Import a Spreadsheet").
- `account-fields.md` — field definitions and field-level rationale.

## Why not Salesforce / HubSpot

Salesforce is €120-€450/user/mo, designed for an SDR-led pipeline with 10+ reps.
HubSpot Sales Hub Pro is €$100/user/mo, designed for the same. CarveTrace is one
founder + a 50-account ABM list. The overhead doesn't pay back at this stage.

Notion or Airtable cover the actual jobs at this scale :

- Account list with relationship status + sequence position.
- Activity log per account.
- Pipeline view (filtered by status).
- Touch-due-date reminders (Airtable automations or Notion reminders).
- Document attachments per account (their public AI announcements, their
  procurement docs, etc.).

The cost is €0–€20/mo. Graduate to Salesforce or HubSpot when (a) you have 2+
sellers, OR (b) you have €1M+ in pipeline that needs sales-ops reporting.

## Choosing between Notion and Airtable

| If you... | Use |
|---|---|
| Already use Notion for product / engineering docs | Notion |
| Want spreadsheet-style filters + grouped views by default | Airtable |
| Want to write meeting notes inline with the account record | Notion |
| Want strong relationship modeling (Account → Contact → Activity) | Airtable |

Both work. Pick one and don't switch for 6 months.

## Importing

### Notion

1. Create a new page : "CarveTrace ABM".
2. Inside it, create a Database → Import → CSV.
3. Upload `accounts.csv`.
4. Notion will infer column types ; correct **Status** (select), **Vertical**
   (select), **Sequence** (select), **Priority** (select), **Touches sent**
   (number), **Next touch due** (date).
5. Add Views : All accounts (default), Pipeline by status, Touches due this week,
   Replied (sub-filter on Status = Replied).

### Airtable

1. Create a new base : "CarveTrace ABM".
2. Add Table → Import a Spreadsheet → upload `accounts.csv`.
3. Airtable will create a single table ; promote **Status**, **Vertical**,
   **Sequence**, **Priority** to single-select fields. Make **Touches sent**
   a number, **Next touch due** a date.
4. Add Views : Grid (default), Kanban by Status, Calendar by Next touch due.
5. Add Linked tables for Contacts (per-person at each account) and Activities
   (per-touch log) — recommended once you have more than 5 active conversations.

## Daily / weekly rhythm

**Monday morning** (15 min)
- Open the "Touches due this week" view.
- Personalize the first line of each touch by checking the account's LinkedIn /
  news.
- Schedule the sends across Tue / Wed / Thu mornings.

**End of each day** (10 min)
- Log replies in the Activities table (or as a comment on the account in Notion).
- Update Status fields.
- Mark Touches sent counter.

**Friday afternoon** (20 min)
- Pipeline review : count accounts by Status (Cold / Touch 1-3 / Replied /
  Meeting Booked / Pilot / Closed-Won / Closed-Lost / No-Response).
- Move 2-3 No-Response accounts to "Cold (revisit in 90d)".
- Move 2-3 fresh accounts from the backlog to "Cold (active sequence)".

**Monthly** (1 hr)
- Re-prioritize the active 50 based on what's converting.
- Update sequence A/B/C content based on common replies / objections.

## Pipeline stages — keep it simple

```
Cold (backlog)
    ↓
Cold (active sequence)
    ↓
Touch 1 sent
    ↓
Touch 2 sent
    ↓
Touch 3 sent
    ↓
No response (revisit in 90d)
    ↓ OR ↑
Replied — engaged
    ↓
Meeting booked
    ↓
Demo done
    ↓
Pilot scope agreed
    ↓
Pilot active
    ↓
Closed-Won  /  Closed-Lost
```

Don't add stages until you have data telling you to. "Vetting" / "Awareness" /
"Consideration" stages add noise without information at this volume.

## Scoring (don't over-think this)

Use a simple 1–5 priority field. Manual triage. Re-score weekly. Common patterns :

- **Priority 5** : champion engaged, pilot scope discussed, decision-maker named.
- **Priority 4** : meeting booked or demo done, awaiting next step.
- **Priority 3** : replied with interest, no meeting yet.
- **Priority 2** : in active sequence, no reply yet.
- **Priority 1** : cold backlog, fits ICP, not started.

Pipeline conversion math at this stage : assume 20% of cold accounts reply,
30% of replies book a meeting, 40% of meetings convert to pilot, 60% of pilots
convert to paid. That's 50 → 10 → 3 → 1.2 → 0.7 paid customers per 50-account
batch. Round up : expect roughly 1 paid customer per 50 cold accounts at this
stage. The math gets better fast as you refine the sequences and the ICP.
