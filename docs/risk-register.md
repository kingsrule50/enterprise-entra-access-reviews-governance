# Risk Register - Periodic Access Certification (Lab 3)

**Prepared:** before the November 2026 access review cycle
**Scope:** KRS-AR-Finance, KRS-AR-IT (context only), KRS-AR-Guests, KRS-AR-FinanceApp
**Change record:** CHG0030001 (Normal, CAB approved) - CTASK0010002 (R01, R02), CTASK0010003 (R03)

## Findings

| ID | Finding | Identity → Resource | Expected decision | Risk | Planned remediation |
|----|---------|---------------------|-------------------|------|---------------------|
| R01 | Mover retained prior department group access after transfer to IT | KRS-AR-FinanceMover → KRS-AR-Finance | Deny | High | Remove group membership |
| R02 | Mover retained Finance application assignment after transfer | KRS-AR-FinanceMover → KRS-AR-FinanceApp | Deny | High | Remove app role assignment |
| R03 | External contractor engagement ended; access not revoked | KRS-AR-GuestFormer → KRS-AR-Guests | Deny | High | Remove group membership; retain guest account for audit trail |
| R04 | Legitimate access must survive the review unchanged | KRS-AR-FinanceStay → Finance group and app; KRS-AR-GuestActive → Guests | Approve | n/a | No change |
| R05 | Mover's new IT access is legitimate and outside this review's scope | KRS-AR-FinanceMover → KRS-AR-IT; KRS-AR-ITStay → KRS-AR-IT | Not reviewed | n/a | No change |

## Decision principles

- Decisions follow documented business justification (HR transfer record, contract end date), not sign-in inactivity.
- Reviewers must enter a justification for every decision, approvals included.
- Non-response results in **no change**. Access is never removed automatically without a decision.
- Decisions are applied only after the change request is approved, and verified independently afterward.

## Expected outcome

| Metric | Expected |
|--------|----------|
| Group memberships before review | 6 |
| Group memberships after review | 4 (two removals: R01, R03) |
| App assignments before / after | 2 / 1 (one removal: R02) |
| Decisions requiring action | 3 Deny, 3 Approve |
