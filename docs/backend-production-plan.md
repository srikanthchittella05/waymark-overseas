# Waymark Backend Production Plan

_Status: Draft, 2026-12-04. No production deploy/migration without Sir’s explicit approval._

## Goal

Make Waymark production-grade: verified data, deterministic planning, backend-heavy where it matters, event-driven/real-time efficient, auditable, and secure. Waymark remains isolated from ThinkPlus.

## Current state (code-inspected)

- Public planner with 7 destination cycles, 104 milestones in `src/lib/engine/country-cycles.ts`.
- Deterministic plan engine in `src/lib/engine/plan.ts`.
- Optional accounts/admin layer exists but is not production-ready.
- Data provenance fields added locally; manual verification incomplete.

## Step 1 — Data correctness (in progress)

- Verify all 104 milestones manually/browser.
- Fix mismatched/weak sources; add `lastCheckedAt`, `verifiedBy`, `sourceType`, `verificationNote`.
- Add DE health-insurance and clarify uni-assist branching.
- Human review queue; no auto-publish.
- Rule: “Verified” requires checked date + verifier/process + source.

## Step 2 — Backend domain model

### Core entities

- `destinations` - country/program metadata, active status.
- `intakes` - intake labels/start dates, source/provenance.
- `milestones` - canonical milestone templates (phase, offset, dependencies, tasks, confidence, source, provenance).
- `rulesets` / `ruleset_versions` - versioned planning rules; immutable published versions.
- `sources` - URL, publisher, type, last seen, last checked, status.
- `milestone_verifications` - verification events, reviewer, notes, evidence.
- `plans` - generated plan snapshot for profile+ruleset+asOf date.
- `user_plan_state` - saved target, completed steps, overrides, optimistic version.
- `events_outbox` - domain events for recalc/notifications/audit.
- `audit_log` - actor, action, target, before/after, request id, timestamp.

### Design rules

- Postgres as source of truth; migrations versioned and reversible where possible.
- Typed schema validation (Zod) at API boundaries.
- Idempotent writes; optimistic concurrency/version checks.
- RLS/ownership for user data; admin actions audited.
- No client-trusted privileged state.

## Step 3 — Services / APIs

- **PlanService**: pure deterministic plan generation from `(profile, rulesetVersion, asOfDate)`.
- **SourceService**: source checks, review queue, publish/unpublish, diff.
- **UserStateService**: target/progress CRUD with versioning.
- **NotificationService**: due/overdue/change notifications.
- **AuditService**: append-only audit records.

API style: versioned server routes/actions, explicit error contracts, rate limiting, request IDs.

## Step 4 — Real-time/event-driven efficiency

- Event-driven invalidation: rule/source change -> affected plans marked stale -> recalc job -> cache invalidate -> notify.
- Use SSE/WebSocket only for live user/admin updates; otherwise revalidate/background jobs.
- Queue jobs: source checks, recalc, reminders, digest notifications; retries/backoff/dead-letter.
- Cache: plan snapshots by `(country,intake,stage,rulesetVersion,asOfDate)`.
- Perf budgets: API p95, DB query budgets, Core Web Vitals.

## Step 5 — Production ops

- Environments: local/dev/staging/prod; no prod data/code deploy without Sir approval.
- CI: lint, typecheck, unit, integration, E2E smoke, migration checks, build.
- Observability: Sentry (`@sentry/nextjs`), structured logs, uptime `/api/health`, alerts.
- Security: secret management, dependency scanning, CSRF/session hardening, rate limiting, audit logs.
- Data safety: backups, PITR, restore drills, retention/deletion policy.
- Next.js security upgrade handled in controlled worktree after approval.

## Immediate next implementation slice

1. Complete milestone verification backlog (P0/P1).
2. Add provenance UI everywhere + verification metadata admin flow.
3. Draft SQL/Prisma schema proposal (design only, no migration apply).
4. Add tests for provenance fields and source rendering.
5. After Sir approval: staging DB + migrations + feature-flagged backend rollout.
