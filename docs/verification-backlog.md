# Waymark Verification Backlog

_Status: 2026-12-04 (Step 1 in progress, local uncommitted)_

## Completed this pass

- Added optional provenance fields to `Milestone` in `src/lib/engine/country-cycles.ts`: `lastCheckedAt`, `verifiedBy`, `sourceType`, `verificationNote`.
- UI now renders `Last checked` when present (`PlanStory`, `GuideSheet`).
- Source fixes applied after web-fetch review (browser/manual verification still pending):

| Milestone | Old source issue | New source | Status |
|---|---|---|---|
| `au-housing` | Home Affairs visa page, not housing | https://www.studyaustralia.gov.au/en/life-in-australia/accommodation | Review pending |
| `ca-housing` | Generic IRCC study page; overbroad guarantee wording | https://www.educanada.ca/study-plan-etudes/before-avant/housing-logement.aspx?lang=eng | Review pending |
| `gb-housing` | GOV.UK student visa page, not housing | https://www.ukcisa.org.uk/student-advice/life-in-the-uk/accommodation | Review pending |
| `de-visa-decision` | Topic-mismatched recognition page | https://www.make-it-in-germany.com/en/visa-recognition/visa-types/studying | Review pending |
| `de-arrival-registration` | Topic-mismatched recognition page | https://www.make-it-in-germany.com/en/arriving-living/getting-started/housing-registration | Review pending; residence-permit specifics need dedicated source |

## P0 — Pending source verification/fixes

| Milestone | Issue | Action | Status |
|---|---|---|---|
| `us-housing` | SEVP students page was immigration/process-oriented, weak for housing | Replaced with EducationUSA housing URL (official State Dept network); kept estimate + provenance note | Web fetch 403 bot-protected 2026-12-04; **browser/manual verification required** |
| `de-housing` | Prior source returned 404/Radware challenge | Replaced with DAAD renting page; updated tasks/summary; added provenance | Web-fetch verified 2026-12-04; **browser/manual verification still pending** |
| `de-arrival-registration` | Registration/residence permit were combined with weak source fit | Replaced with DAAD registering page (covers Anmeldung + residence permit); summary/tasks updated | Web-fetch verified 2026-12-04; **browser/manual verification still pending** |
| All 106 milestones | Manual verification incomplete | Review every milestone: source relevance, date/offset rationale, confidence, lastCheckedAt, verifiedBy | Human/browser review |

## P1 — Content gaps (source-verify before adding)

| Gap | Current | Proposed | Verification |
|---|---|---|---|
| DE health insurance | Only mentioned in tasks (`de-visa-appointment`, blocked account text) | Add explicit DE health-insurance milestone/checkpoint (travel insurance for visa/entry + student/statutory/private as required) | Verify official German mission/Make it in Germany/DAAD requirements |
| DE uni-assist | Referenced in notes/tasks, no dedicated milestone | Add dedicated milestone or explicit branching in shortlist/app-submit: “if programme requires uni-assist” | Verify uni-assist role by programme; do not imply universal |
| APS timing text | Notes include useful caution but external claims often overstate fixed timing | Keep “no fixed processing time” (APS FAQ). Do not encode fixed 3-4 week promise. | APS India official FAQ/leaflets |
| Blocked account amount | €11,904/€992 present | Keep; recheck annually/when official figures change | German mission/BAföG/official source |

## P2 — Data model / trust

- Populate `lastCheckedAt`, `verifiedBy`, `sourceType` for all milestones as they are reviewed.
- Add “Last checked”/provenance display on all milestone surfaces (route, steps, today, detail, guides) - PlanStory/GuideSheet done.
- Add review workflow: draft -> reviewed -> published; no auto-publish.
- Add source-diff/audit log for content changes.
- Separate “date confidence” from “source confidence” in copy where needed.

## P3 — Production readiness

- Real device/mobile QA.
- Lighthouse/Core Web Vitals on production build.
- Sentry proper setup (`@sentry/nextjs`), uptime monitor on `/api/health`, structured logs/rate limiting.
- Staging/prod env separation, backup/PITR/restore drills.
- Security pass and controlled Next.js upgrade.
- No production deploy without Sir’s explicit approval.
