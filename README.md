# Enterprise IAM Lab 3: Microsoft Entra ID Periodic Access Reviews

**Enterprise IAM series · Lab 3 of 3** · [Lab 1: Joiner/Mover/Leaver automation](https://github.com/kingsrule50/enterprise-iam-lifecycle-jml-automation) · Lab 2: SSO + SCIM provisioning *(in progress)*

![Microsoft Entra ID](https://img.shields.io/badge/Microsoft%20Entra%20ID-Governance-0078D4)
![PowerShell](https://img.shields.io/badge/PowerShell-7.7-5391FE)
![Microsoft Graph](https://img.shields.io/badge/Microsoft%20Graph%20SDK-2.41-0078D4)
![ServiceNow](https://img.shields.io/badge/ServiceNow-Change%20Management-81B5A1)
![Result](https://img.shields.io/badge/Acceptance%20tests-11%2F11%20passed-2EA44F)

---

## Executive summary

I designed and ran a monthly **access certification** in Microsoft Entra ID Governance that found and removed access that no longer had a business reason. I covered three resource types (a department security group, external guest access and an enterprise application) and ran the whole cycle under a **CAB-approved ServiceNow change**.

A designated reviewer certified 6 access assignments. Three were denied, three were approved, and every decision carried a written justification. I applied the denials through two methods, the Entra portal and the Microsoft Graph API behind an approval gate. I then verified the outcome **independently** against before/after snapshots and the Entra audit log, and proved that a wrong decision could be rolled back.

| Metric | Result |
|---|---|
| Review completion | **100%** (6/6 decisions) |
| Decisions with justification | **100%** (6/6) |
| Excess access found | **3** findings |
| Remediation success | **100%** (3/3 applied successfully) |
| Unexpected changes | **0** |
| Time from last decision to remediation | **1h 49m** |
| Acceptance tests | **11/11 passed** |

---

## The problem

Joiner/Mover/Leaver automation (Lab 1) is a **preventive** control: it acts when HR records a change. In practice:

- **Movers keep old access.** Someone moves from Finance to IT and gets IT access, but nobody removes Finance.
- **Contractors outlive their contracts.** An engagement ends, and the guest account keeps its access.
- **App assignments accumulate** and nobody looks at them again.

Auditors (SOX, ISO 27001, SOC 2) expect a **detective** control that periodically re-certifies who has access, and evidence that excess access was actually removed.

## The solution

I built a recurring, monthly Entra ID access review program with conservative defaults:

- **A named reviewer**, independent of the access being reviewed (no self-review)
- **Justification required** on every decision, approvals included
- **No change on non-response.** Access is never removed without an explicit decision.
- **Auto-apply disabled**, so every removal goes through an approved change
- **Recommendations disabled**, so decisions are based on documented business reasons (HR transfer, contract end), not sign-in activity

---

## Scenario

| Identity | Situation | Access before review | Expected outcome |
|---|---|---|---|
| KRS-AR-FinanceStay | Active Finance analyst | Finance group, Finance app | Approve |
| KRS-AR-FinanceMover | **Transferred Finance → IT**; mover cleanup failed | Finance group, Finance app, **and** IT group | **Deny** Finance group and app; keep IT |
| KRS-AR-ITStay | Active IT analyst | IT group | Out of scope, unchanged |
| KRS-AR-GuestActive | External contractor, engagement active | Guests group | Approve |
| KRS-AR-GuestFormer | External contractor, **engagement ended** | Guests group | **Deny**; keep guest account for audit trail |
| KRS-AR-Reviewer | Access governance reviewer | Owner of the lab groups | Reviewer only |

I documented every finding in a [risk register](docs/risk-register.md) **before** the review ran.

---

## Architecture

```mermaid
flowchart LR
    subgraph ITSM["ServiceNow (PDI)"]
        CHG["CHG0030001<br/>Normal change<br/>CAB approved"]
        T1["CTASK0010002<br/>R01, R02"]
        T2["CTASK0010003<br/>R03"]
        T3["CTASK0010004<br/>Validation"]
    end

    subgraph ENTRA["Microsoft Entra ID"]
        G1["KRS-AR-Finance<br/>security group"]
        G2["KRS-AR-Guests<br/>guest access"]
        APP["KRS-AR-FinanceApp<br/>enterprise app"]
        AR["3 monthly access reviews<br/>No change on non-response<br/>Auto-apply off"]
        AUD["Entra audit log"]
    end

    REV["KRS-AR-Reviewer<br/>My Access portal"]
    ADMIN["Admin<br/>PowerShell 7 + Graph SDK"]
    EVID["Evidence<br/>snapshots, delta, metrics,<br/>history report"]

    CHG --> T1 & T2 & T3
    ADMIN -- "create reviews" --> AR
    AR -- "scope" --> G1 & G2 & APP
    REV -- "6 decisions with justification" --> AR
    ADMIN -- "apply under CTASK<br/>(portal + Graph applyDecisions)" --> AR
    AR -- "remove denied access" --> G1 & G2 & APP
    AR --> AUD
    ADMIN -- "pre/post snapshots,<br/>audit export" --> EVID
    EVID --> T3
```

---

## Technology

| Component | Purpose |
|---|---|
| Microsoft Entra ID Governance | Access reviews: definitions, instances, decisions, apply |
| Microsoft Graph PowerShell SDK 2.41 | Building the lab, creating reviews, exporting decisions, applying via `applyDecisions`, audit log export |
| PowerShell 7.7 on Linux Mint | All automation. A shared helper module keeps object IDs in a private state file. |
| My Access portal | Reviewer experience |
| ServiceNow PDI | Normal change, CAB approval, implementation and validation tasks |
| Git | Version control. Tenant data excluded by `.gitignore`. |

**Licensing:** the lab users were licensed through the tenant's Agent 365 Tier 3 subscription, which includes the **Entra ID P2** and **Entra ID Governance** service plans ([screenshot](screenshots/01c-entra-license-entitlements.png)).

**Least privilege note:** this ran in a shared development tenant where my account holds standing administrator roles. The lab itself only needs **Identity Governance Administrator**, **User Administrator** and **Groups Administrator**. In production I would activate these just-in-time through PIM.

---

## How it worked: the story in 10 screenshots

**1. The problem.** FinanceMover moved to IT but kept Finance group and Finance app access, simulating a failed mover workflow.
![Access creep](screenshots/03-access-creep.png)

**2. Governed from the start.** I raised CHG0030001 and got technical and CAB approval before any review ran.
![Change request](screenshots/03-change-request.png)

**3. Safe review design.** Three monthly reviews (group, guests, app), with no change on non-response and auto-apply off, so nothing is removed without a decision and an approved change.
![Review settings](screenshots/04c-review-settings.png)

**4. An independent reviewer decided.** KRS-AR-Reviewer certified each assignment in My Access, with a justification for every decision.
![Reviewer decisions](screenshots/05b-reviewer-decisions.png)

**5. Decisions matched the risk register.** All 6 decisions matched what I documented before the review ran.
![Decisions vs risk register](screenshots/05d-decisions-vs-risk-register.png)

**6. Change-controlled remediation.** I applied the guest review through Graph `applyDecisions` behind a gate that shows the decisions and requires the correct change task and a typed confirmation. The other two reviews were applied in the portal.
![Graph apply gate](screenshots/06c-apply-graph-gate.png)

**7. The result.** Exactly 3 removals (R01, R02, R03) and 0 unexpected changes, checked against before/after snapshots rather than the review engine's own status.
![Delta](screenshots/07a-delta.png)

**8. Tenant-generated proof.** The Entra audit log shows the full lifecycle. The removals were performed by the access review service, while the rollback drill at 22:31 shows up as a separate administrative change.
![Audit log](screenshots/07b-audit-log.png)

**9. A measurable control.** Completion, justification and remediation all at 100%, with 1h 49m from the last decision to remediation.
![Control metrics](screenshots/07d-control-metrics.png)

**10. Closed out.** CHG0030001 closed as Successful, with all four tasks complete.
![Change closed](screenshots/07f-change-closed.png)

**Full step-by-step build with all 31 screenshots:** [docs/walkthrough.md](docs/walkthrough.md) · **Test results:** [docs/test-results.md](docs/test-results.md) · **Risk register:** [docs/risk-register.md](docs/risk-register.md)

---

## What I learned

- **"No change if reviewers don't respond" in Graph is `defaultDecisionEnabled = false`.** `defaultDecision` only accepts Approve, Deny or Recommendation, so setting it to "NoChange" fails.
- **Stopping a recurring instance immediately schedules the next one.** Scripts that pick "the newest instance" then target an empty future instance. My approval gate caught this before anything was applied, and I added `Get-LabCompletedInstance` to always target the latest Completed or Applied instance.
- **Graph rewrites app review scopes** to `principalResourceMembershipsScope`, so scope validation has to read `resourceScopes`.
- **`applyResult` is only recorded for decisions that change access.** Approved decisions stay `New`.
- **Status lags reality.** Apply jobs ran about an hour in a dev tenant, so I verified the actual removals independently instead of waiting on the status field.
- **Shared tenants need guardrails.** I inventoried and cleaned up everything left from an earlier attempt, kept every object under a `KRS-AR-` prefix, chose attribute values that wouldn't match the tenant's dynamic groups, and checked that no Conditional Access policy referenced the lab groups.

## Limitations

- I stopped the review instances early, after all decisions were in, instead of waiting for the 3-day window to end.
- The CAB approval was simulated in a ServiceNow personal developer instance.
- Inactive-user recommendations were deliberately disabled, because the test accounts have no real sign-in history.
- A privileged role (PIM) review was out of scope. In a shared tenant, a role review covers every assignment of that role.

---

## Repository structure

```
├── README.md
├── docs/
│   ├── risk-register.md      # findings R01-R05, written before the review
│   ├── test-results.md       # 11 acceptance tests, metrics, observations
│   └── walkthrough.md        # full step-by-step build, all 31 screenshots
├── scripts/
│   └── LabHelpers.ps1        # state file, membership/app exports, review creation, completed-instance lookup
└── screenshots/              # sanitized evidence (31 images)
```

Tenant identifiers, raw exports and the state file stay in `private/` and `evidence/`, which are excluded by `.gitignore` and never committed.

---

## Why this matters

Access certification is one of the most heavily audited identity controls, and one of the most often done badly: rubber-stamped approvals, removals nobody verifies, no link to change management. In this lab I showed the full control the way an IAM analyst or engineer would run it in production:

- **Designing** reviews with safe defaults
- **Scoping** them precisely in a shared environment
- **Separating** reviewer and administrator duties
- **Linking** remediation to an approved change
- **Proving** the outcome with independent, tenant-generated evidence

It's the detective control that completes the lifecycle automation from Lab 1.

---

**Chinedu Asuzu** · [LinkedIn](https://www.linkedin.com/in/chinedu-asuzu-cloud) · [GitHub](https://github.com/kingsrule50)
CompTIA Security+ · Microsoft SC-401 · Microsoft AZ-104
