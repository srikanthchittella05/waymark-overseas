# Waymark Backend Contracts Draft (Design Only)

_Status: 2026-12-04. No implementation/migration without Sir's explicit approval._

## Domain contracts

### MilestoneTemplate (canonical, versioned)
```ts
type SourceType = "official" | "advisory" | "institution" | "derived";
type Confidence = "verified" | "typical" | "estimate";
type ContentStatus = "draft" | "reviewed" | "published" | "deprecated";

interface MilestoneTemplate {
  id: string;
  countryCode: string;
  phase: string;
  title: string;
  summary: string;
  offsetDays: number;
  hardDeadline: boolean;
  dependsOn: string[];
  tasks: string[];
  sourceUrl: string;
  confidence: Confidence;
  sourceType?: SourceType;
  lastCheckedAt?: string; // ISO date
  verifiedBy?: string;
  verificationNote?: string;
  status: ContentStatus;
  rulesetVersion: number;
}
```

### Plan generation (deterministic)
```ts
interface PlanRequest {
  countryCode: string;
  intakeId: string;
  stage: "exploring" | "shortlisting" | "applying" | "offer" | "visa" | "departure";
  asOfDate: string; // ISO date
  rulesetVersion?: number; // default: latest published
}

interface PlanSnapshot {
  id: string;
  snapshotHash: string; // hash of canonical inputs+ruleset
  rulesetVersion: number;
  asOfDate: string;
  generatedAt: string;
  milestones: Array<{
    milestoneId: string;
    dueDate: string;
    status: "done" | "active" | "locked" | "upcoming";
    confidence: Confidence;
    sourceUrl: string;
    lastCheckedAt?: string;
  }>;
}
```

## API contracts (draft)

All mutating endpoints require idempotency key, request ID, authz, audit log.

- `GET /api/v1/plan?countryCode=&intakeId=&stage=&asOfDate=&rulesetVersion=`
  - 200: `PlanSnapshot`
  - 400: validation error; 404: unknown country/intake/ruleset
  - Cache key: `countryCode,intakeId,stage,asOfDate,rulesetVersion`

- `PUT /api/v1/plan/state`
  - body: `{ userId, countryCode, intakeId, stage, completedMilestoneIds, expectedVersion }`
  - 200: `{ version, updatedAt }`
  - 409: version conflict (no silent overwrite)

- `POST /api/v1/admin/milestones/:id/review`
  - body: `{ decision: "reviewed"|"published"|"rejected", note, sourceCheckId? }`
  - writes `audit_log`, may emit outbox event

- `POST /api/v1/admin/rulesets/:id/publish`
  - immutable publish; emits `ruleset.published` outbox event
  - triggers async plan recalc/cache invalidation

## Event/outbox contracts

```ts
type DomainEvent =
  | { type: "ruleset.published"; rulesetVersion: number; countryCode: string }
  | { type: "milestone.source_changed"; milestoneId: string; sourceCheckId: string }
  | { type: "plan.recalc_needed"; countryCode: string; intakeId: string; rulesetVersion: number }
  | { type: "notification.due"; userId: string; planId: string; milestoneId: string; dueDate: string };
```

## Invariants
- Deterministic: same inputs + same published ruleset = same plan.
- No client-trusted privileged state.
- “Verified” means checked date + verifier/process + source; not just non-empty URL.
- Published rulesets immutable; changes create new versions.
- Every admin mutation audited with request ID and before/after.
