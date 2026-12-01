# Test Results - Periodic Access Certification (Lab 3)

**Cycle:** November 2026 (instances 2026-11-29 to 2026-12-02, stopped early after all decisions)
**Change:** CHG0030001 - CTASK0010002 (R01, R02), CTASK0010003 (R03), CTASK0010004 (validation)
**Reviewer:** KRS-AR-Reviewer (no self-review; reviewer holds no reviewed access)

## Acceptance tests

| # | Test | Expected | Result |
|---|------|----------|--------|
| T1 | FinanceStay retains KRS-AR-Finance and KRS-AR-FinanceApp | Present | Pass |
| T2 | FinanceMover removed from KRS-AR-Finance (R01) | Absent | Pass |
| T3 | FinanceMover removed from KRS-AR-FinanceApp (R02) | Absent | Pass |
| T4 | FinanceMover retains KRS-AR-IT (outside review scope, R05) | Present | Pass |
| T5 | ITStay unchanged | Present | Pass |
| T6 | GuestActive retains KRS-AR-Guests | Present | Pass |
| T7 | GuestFormer removed from KRS-AR-Guests; guest account retained (R03) | Membership absent, account present | Pass |
| T8 | No unexpected changes in pre/post delta | 3 removals, 0 additions | Pass |
| T9 | Each denied decision reports applyResult = AppliedSuccessfully | 3/3 | Pass |
| T10 | Entra audit log records decisions, apply and removals | Present | Pass |
| T11 | Rollback: removed access can be restored from snapshot and re-removed | Restore True, re-remove False | Pass |

## Control metrics

| Metric | Value |
|--------|-------|
| Decisions assigned | 6 |
| Review completion rate | 6/6 = 100% |
| Decisions with justification | 6/6 = 100% |
| Deny decisions (excess access found) | 3 |
| Remediation success (applied / denied) | 3/3 = 100% |
| Independently verified removals | 3 |
| Unexpected changes | 0 |
| Time from last decision to remediation | 1h 49m |

## Remediation methods demonstrated

| Review | Method | Applied |
|--------|--------|---------|
| KRS-AR-Finance-Monthly | Entra portal - Apply results | 2026-11-29 20:59 |
| KRS-AR-FinanceApp-Monthly | Entra portal - Apply results | 2026-11-29 20:59 |
| KRS-AR-Guests-Monthly | Microsoft Graph `applyDecisions` behind ticket + typed confirmation gate | Requested 20:01, completed 20:59 |

## Observations

- Stopping a recurring instance immediately schedules the next one (Dec 29, NotStarted). Scripts must target the latest **Completed/Applied** instance, not the newest instance. Fixed in `Get-LabCompletedInstance`.
- Graph rewrites application review scopes to `principalResourceMembershipsScope` (principals = users/groups, resource = the service principal). Scope validation must read `resourceScopes`.
- `applyResult` is only populated for decisions that change access; approved decisions remain `New`.
- Apply jobs ran ~1 hour in a dev tenant; status lagged the actual removals, so outcomes were verified independently against snapshots.
- In Graph, "no change on non-response" is `defaultDecisionEnabled = false`; `defaultDecision` accepts only Approve, Deny or Recommendation.
