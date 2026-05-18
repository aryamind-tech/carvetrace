# Feature — Report search & history (F2)

> Page : `/reports/history`
>
> Backend : `GET /api/v1/reports/history` (existing) + UI client-side
> filters (server-side filter params deferred to v0.3.1)

## What it shows

Three sections :

1. **Filters** — format (PDF/HTML/MD/JSON), date range (from / until),
   text filter on job ID
2. **Results table** — every report the embedded server has tracked.
   Columns : format badge, submitted timestamp, status, size, job ID,
   download link
3. **Detail panel** — slide-over on row click, with
   `<CryptoProofPanel />` and explicit download button

## Empty state

When no reports match the filters, an inline message + link to
`/reports` (the generator page).

## Backend authoritative state

The v0.3 implementation uses the in-memory `ReportJobService.history()`
that the existing report generator populates. **The
`ReportEmittedEvent` lifecycle event** (Phase 1 of
PROD_GRADE_ESSENTIAL) is the long-term authoritative source — once the
emission hooks are wired across all subcommands and chain-walk indexing
lands, F2 will read directly from chain instead of in-memory.

Status of the wiring :

- ✅ `ReportEmittedEvent` proto + `LifecycleSchemaHashes.REPORT_EMITTED`
- ✅ `ReportEmissionTracker` helper
- ✅ `--track-emission` flag on `ai-act-report` + `tamper-report`
- 🗎 Server-side `Article12AuditService` emission (requires writable
  producer-context bean in the Spring app — v0.3.1)
- 🗎 Server-side `/reports/history` filter params
  (`?type=`, `?from_hlc=`, `?to_hlc=`, `?generated_by=`) — v0.3.1

## Architectural-rule conformance

Every entry in the table corresponds to a generated, signed report.
The `<CryptoProofPanel />` in the detail slide-over shows the
report's canonical hash and (when wired) the
`ReportEmittedEvent.event_hash` proving the report was chain-tracked.

The text-search filter on `jobId` is a UI convenience over an
on-chain identifier — not a synthetic claim.

## Workflow this serves

Moment 3 of the compliance officer's calendar — *"Multi-report
retrieval for a quarter"*. See `compliance-officer-workflow.md`.
