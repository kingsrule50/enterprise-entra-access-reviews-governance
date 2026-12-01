# Full Walkthrough - Entra ID Periodic Access Reviews (Lab 3)

[← Back to README](../README.md)

This is the step-by-step build with every screenshot from the lab. For the summary, see the [README](../README.md).

## Phase 1: Discovery and workspace
I checked the tenant, the domain, my roles and the licensing **before** building anything, and set up the repository so tenant data could never be committed (`private/`, `evidence/` and CSVs are git-ignored).

![License entitlements](../screenshots/01c-entra-license-entitlements.png)

## Phase 2: Build the lab environment
I created four member users (enabled, licensed, with departments chosen so they wouldn't match the tenant's dynamic groups), invited two external guests, created three assigned security groups with the reviewer as owner, and created an enterprise app with **assignment required** and **no credentials or API permissions**.

![Lab users](../screenshots/02a-test-users.png)
![Groups and owners](../screenshots/02b-groups-owners.png)
![App created with PowerShell](../screenshots/02c-app-assignments.png)
![App users and groups](../screenshots/02c2-app-users-groups.png)
![App properties: assignment required](../screenshots/02c3-app-properties.png)

## Phase 3: Simulate access creep and open the change
FinanceMover was added to IT, but Finance access was **not** removed, simulating a failed mover workflow. I wrote the risk register and raised **CHG0030001**, which went through technical and CAB approval **before** any review ran.

![Access creep](../screenshots/03-access-creep.png)
![Change request](../screenshots/03-change-request.png)
![Change tasks](../screenshots/03b-change-tasks.png)
![Change approvals](../screenshots/03c-change-approvals.png)

## Phase 4: Create the access reviews
I created three monthly reviews with a reusable PowerShell function, then checked that each review was scoped to **only** its KRS-AR object and that each instance contained exactly the expected people.

![Reviews created](../screenshots/04a-reviews-created.png)
![Review instances in scope](../screenshots/04b-review-instances.png)
![Settings: no change, auto-apply off](../screenshots/04c-review-settings.png)
![Schedule](../screenshots/04c2-review-schedule.png)

## Phase 5: Reviewer decisions
The reviewer signed in to My Access and recorded six decisions, each with a justification tied to the HR or contract record. I then checked every decision against the risk register, and all six matched.

![Reviews assigned](../screenshots/05a-myaccess-reviews.png)
![Reviewer decisions](../screenshots/05b-reviewer-decisions.png)
![All reviews decided](../screenshots/05c-reviews-all-decided.png)
![Decisions vs risk register](../screenshots/05d-decisions-vs-risk-register.png)

## Phase 6: Remediation under the approved change
I moved the change to **Implement**, then applied the decisions two ways:
- **Portal:** Apply results for the Finance group and Finance app reviews.
- **Graph API:** `applyDecisions` for the guest review, behind a gate that shows the decisions, requires the correct change task number, and requires a typed confirmation.

I didn't trust "apply requested" on its own. I confirmed `applyResult = AppliedSuccessfully` for each decision and compared live access against the pre-review snapshot.

![Change at Implement](../screenshots/06a-change-implement.png)
![Portal apply results](../screenshots/06b-apply-results-portal.png)
![Graph apply behind approval gate](../screenshots/06c-apply-graph-gate.png)
![Apply results, all reviews](../screenshots/06d-apply-results-all.png)
![Live removal check](../screenshots/06e-live-removal-check.png)
![Implementation tasks closed](../screenshots/06f-ctasks-closed.png)

## Phase 7: Evidence and validation
- **Before/after delta:** exactly 3 removals and 0 additions
- **Entra audit log:** the full lifecycle. The removals were performed by the access review service ("Request Approvals Read Platform"), not by an admin by hand.
- **Access review history report:** the standard auditor artifact
- **Control metrics:** calculated from the exported evidence
- **Rollback drill:** removed access restored from the snapshot, then re-removed, so the approved decision stands. In the audit log, the drill shows up as an administrative change ("Microsoft Graph Command Line Tools"), clearly separate from the review-driven removals.

![Delta](../screenshots/07a-delta.png)
![Audit log](../screenshots/07b-audit-log.png)
![Audit removal detail](../screenshots/07b2-audit-removal-detail.png)
![History report](../screenshots/07c-history-report.png)
![Control metrics](../screenshots/07d-control-metrics.png)
![Rollback drill](../screenshots/07e-rollback-drill.png)
![Change closed](../screenshots/07f-change-closed.png)

Full results: [test-results.md](test-results.md)
