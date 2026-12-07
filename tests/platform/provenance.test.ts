import { test } from "node:test";
import assert from "node:assert/strict";
import { buildPlan } from "../../src/lib/engine/plan";

test("plan steps carry milestone provenance fields when present", () => {
  const plan = buildPlan({
    stage: "exploring",
    countryCode: "DE",
    intakeId: "de-summer-2027",
  });

  const health = plan.steps.find((step) => step.id === "de-health-insurance");
  assert.ok(health, "de-health-insurance should exist in DE plan");
  assert.equal(health.sourceType, "official");
  assert.equal(health.lastCheckedAt, "2026-12-04");
  assert.match(health.verifiedBy ?? "", /web fetch review/i);
  assert.match(health.verificationNote ?? "", /FFO/i);

  const housing = plan.steps.find((step) => step.id === "de-housing");
  assert.ok(housing);
  assert.equal(housing.sourceType, "official");
  assert.equal(housing.lastCheckedAt, "2026-12-04");
});
