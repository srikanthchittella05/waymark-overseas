# Waymark Backend Schema Draft (Design Only)

_Status: Draft 2026-12-04. No migration/DB apply without Sir’s explicit approval._

## Principles

- Postgres source of truth; versioned migrations.
- Deterministic planning: plan output derived from versioned rules + profile + asOf date.
- Provenance first: every published fact has source, check date, verifier, status.
- Immutable published rulesets; edits create drafts/revisions.
- Idempotent writes, optimistic concurrency, audit log, RLS/ownership.

## Core tables (proposed)

### `catalog_countries`
- `code` text PK
- `name` text not null
- `admission_model` text check in (`rolling`,`fixed`)
- `active` bool default true
- `notes` text
- timestamps

### `catalog_intakes`
- `id` text PK
- `country_code` text FK catalog_countries
- `label` text not null
- `start_date` date not null
- `active` bool default true
- provenance: `source_url`, `source_type`, `last_checked_at`, `verified_by`, `verification_note`
- timestamps

### `milestone_templates`
- `id` text PK
- `country_code` text FK
- `phase` text not null
- `title` text not null
- `summary` text not null
- `offset_days` int not null
- `hard_deadline` bool not null
- `tasks` jsonb not null
- `source_url` text not null
- `confidence` text check in (`verified`,`typical`,`estimate`)
- `source_type` text check in (`official`,`advisory`,`institution`,`derived`)
- `last_checked_at` date
- `verified_by` text
- `verification_note` text
- `status` text check in (`draft`,`reviewed`,`published`,`deprecated`) default `draft`
- `ruleset_version` int not null
- timestamps

### `milestone_dependencies`
- `milestone_id` text FK
- `depends_on_milestone_id` text FK
- PK (`milestone_id`,`depends_on_milestone_id`)

### `ruleset_versions`
- `id` bigserial PK
- `country_code` text FK nullable (null=global)
- `version` int not null
- `status` text check in (`draft`,`review`,`published`,`archived`)
- `published_at` timestamptz
- `published_by` uuid FK users nullable
- `change_summary` text
- unique (`country_code`,`version`)

### `source_checks`
- `id` uuid PK
- `source_url` text not null
- `entity_type` text not null (`milestone`,`intake`,`guide`,`rule`)
- `entity_id` text not null
- `checked_at` timestamptz not null
- `checked_by` uuid/text
- `result` text check in (`ok`,`changed`,`broken`,`needs_review`)
- `evidence_note` text
- `snapshot_hash` text

### `plan_snapshots`
- `id` uuid PK
- `user_id` uuid FK nullable (guest snapshots optional/separate)
- `country_code` text not null
- `intake_id` text not null
- `stage` text not null
- `ruleset_version` int not null
- `as_of_date` date not null
- `snapshot_hash` text not null
- `payload` jsonb not null
- `created_at` timestamptz not null
- unique/index for cache lookup

### `user_plan_state`
- `id` uuid PK
- `user_id` uuid FK not null
- `country_code` text not null
- `intake_id` text not null
- `stage` text not null
- `completed_milestone_ids` jsonb not null default '[]'
- `version` int not null default 0
- `updated_at` timestamptz not null
- unique (`user_id`)

### `domain_events_outbox`
- `id` uuid PK
- `event_type` text not null (`milestone.updated`,`ruleset.published`,`plan.recalc_needed`,`notification.due`)
- `aggregate_type` text not null
- `aggregate_id` text not null
- `payload` jsonb not null
- `status` text check in (`pending`,`processing`,`done`,`failed`) default `pending`
- `attempts` int default 0
- `next_attempt_at` timestamptz
- `created_at` timestamptz

### `audit_log`
- `id` uuid PK
- `actor_user_id` uuid nullable
- `action` text not null
- `entity_type` text not null
- `entity_id` text not null
- `before` jsonb
- `after` jsonb
- `request_id` text
- `created_at` timestamptz not null

## API contracts (draft)

- `GET /api/plan?country=&intake=&stage=&asOf=` - deterministic plan snapshot (cacheable).
- `POST /api/plan/state` - idempotent save with `expectedVersion`.
- `POST /api/admin/milestones/:id/review` - review decision, requires audit.
- `POST /api/admin/rulesets/publish` - publish immutable version, emits outbox events.
- `POST /internal/jobs/source-check` - scheduled, idempotent, writes `source_checks`.
- `POST /internal/jobs/recalc-plans` - consumes outbox events, invalidates snapshots.

## Realtime strategy

- Default: revalidation + polling/SWR for non-critical views.
- SSE/WebSocket for: admin review status, notification inbox, live plan state sync.
- Event-driven: ruleset publish/source change -> outbox -> recalc -> cache invalidate.

## Migration/rollout (when approved)

1. Design review + schema approval.
2. Staging migration.
3. Backfill canonical 106 milestones/intakes/countries with provenance fields.
4. Feature-flag backend reads; dual-run parity checks against TS engine.
5. Cutover after parity + tests + Sir approval.
