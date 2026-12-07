-- Waymark backend schema draft (DESIGN ONLY)
-- Status: 2026-12-04. No migration/apply without Sir's explicit approval.
-- Target: Postgres (Supabase-compatible). Deterministic, provenance-first, auditable.

begin;

create type milestone_confidence as enum ('verified', 'typical', 'estimate');
create type source_type as enum ('official', 'advisory', 'institution', 'derived');
create type content_status as enum ('draft', 'reviewed', 'published', 'deprecated');
create type event_status as enum ('pending', 'processing', 'done', 'failed');

create table catalog_countries (
  code text primary key,
  name text not null,
  admission_model text not null check (admission_model in ('rolling', 'fixed')),
  active boolean not null default true,
  notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table catalog_intakes (
  id text primary key,
  country_code text not null references catalog_countries(code),
  label text not null,
  start_date date not null,
  active boolean not null default true,
  source_url text,
  source_type source_type,
  last_checked_at date,
  verified_by text,
  verification_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table ruleset_versions (
  id bigserial primary key,
  country_code text references catalog_countries(code),
  version integer not null check (version > 0),
  status content_status not null default 'draft',
  change_summary text not null default '',
  published_at timestamptz,
  published_by uuid,
  created_at timestamptz not null default now(),
  unique (country_code, version)
);

create table milestone_templates (
  id text primary key,
  country_code text not null references catalog_countries(code),
  phase text not null,
  title text not null,
  summary text not null,
  offset_days integer not null,
  hard_deadline boolean not null default false,
  tasks jsonb not null default '[]'::jsonb,
  source_url text not null,
  confidence milestone_confidence not null,
  source_type source_type,
  last_checked_at date,
  verified_by text,
  verification_note text,
  status content_status not null default 'draft',
  ruleset_version bigint not null references ruleset_versions(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table milestone_dependencies (
  milestone_id text not null references milestone_templates(id) on delete cascade,
  depends_on_milestone_id text not null references milestone_templates(id) on delete cascade,
  primary key (milestone_id, depends_on_milestone_id),
  check (milestone_id <> depends_on_milestone_id)
);

create table source_checks (
  id uuid primary key default gen_random_uuid(),
  entity_type text not null check (entity_type in ('milestone', 'intake', 'guide', 'ruleset')),
  entity_id text not null,
  source_url text not null,
  checked_at timestamptz not null default now(),
  checked_by text,
  result text not null check (result in ('ok', 'changed', 'broken', 'needs_review')),
  evidence_note text,
  snapshot_hash text
);

create table plan_snapshots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid,
  country_code text not null references catalog_countries(code),
  intake_id text not null references catalog_intakes(id),
  stage text not null,
  ruleset_version bigint not null references ruleset_versions(id),
  as_of_date date not null,
  snapshot_hash text not null,
  payload jsonb not null,
  created_at timestamptz not null default now(),
  unique (country_code, intake_id, stage, ruleset_version, as_of_date, user_id)
);

create table user_plan_state (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  country_code text not null references catalog_countries(code),
  intake_id text not null references catalog_intakes(id),
  stage text not null,
  completed_milestone_ids jsonb not null default '[]'::jsonb,
  version integer not null default 0,
  updated_at timestamptz not null default now(),
  unique (user_id)
);

create table domain_events_outbox (
  id uuid primary key default gen_random_uuid(),
  event_type text not null,
  aggregate_type text not null,
  aggregate_id text not null,
  payload jsonb not null,
  status event_status not null default 'pending',
  attempts integer not null default 0,
  next_attempt_at timestamptz not null default now(),
  last_error text,
  created_at timestamptz not null default now(),
  processed_at timestamptz
);

create table audit_log (
  id uuid primary key default gen_random_uuid(),
  actor_user_id uuid,
  action text not null,
  entity_type text not null,
  entity_id text not null,
  before jsonb,
  after jsonb,
  request_id text,
  created_at timestamptz not null default now()
);

create index idx_milestone_templates_country on milestone_templates(country_code);
create index idx_milestone_templates_status on milestone_templates(status);
create index idx_source_checks_entity on source_checks(entity_type, entity_id, checked_at desc);
create index idx_outbox_pending on domain_events_outbox(status, next_attempt_at);
create index idx_audit_entity on audit_log(entity_type, entity_id, created_at desc);

-- RLS policies, triggers (updated_at), and publication workflows to be added in reviewed migration.
-- DO NOT APPLY without Sir's explicit approval.

commit;
