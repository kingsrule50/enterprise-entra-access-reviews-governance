# Enterprise IAM Periodic Access Reviews: Microsoft Entra ID Governance

**Lab 3 · Monthly access certification across a security group, guest access and an enterprise application, with change-controlled remediation, Microsoft Graph PowerShell and ServiceNow**
Series: [Lab 1: Joiner/Mover/Leaver](https://github.com/kingsrule50/enterprise-iam-lifecycle-jml-automation) · Lab 2: SSO + SCIM provisioning (in progress) · **Lab 3: Periodic access reviews**

![Entra ID Governance](https://img.shields.io/badge/Microsoft%20Entra%20ID-Governance-0078D4?logo=microsoft&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-7.7-5391FE?logo=powershell&logoColor=white)
![Microsoft Graph](https://img.shields.io/badge/Microsoft%20Graph-SDK%202.41-0078D4?logo=microsoft&logoColor=white)
![ServiceNow](https://img.shields.io/badge/ServiceNow-Change%20Management-62D84E?logo=servicenow&logoColor=white)
![Tests](https://img.shields.io/badge/Acceptance%20tests-11%2F11%20passed-2EA44F)

---

## Executive Summary

In this project I designed and ran a monthly **access certification** in **Microsoft Entra ID Governance**. It covered three resource types: a **department security group**, **external guest access** and an **enterprise application**. The whole cycle ran under a **CAB-approved ServiceNow change**. An independent reviewer certified 6 access assignments in My Access, with a written justification for every decision. I applied the denials through both the **Entra portal** and the **Microsoft Graph API** behind an approval gate, and then verified the result **independently** against before/after snapshots and the Entra audit log.

The review found and removed **three access assignments that no longer had a business reason** (see [Findings](#findings)):

1. A **Finance-to-IT mover** still held his **Finance security group** membership.
2. The same mover still held his **Finance enterprise application** assignment.
3. An **external contractor whose engagement had ended** still had guest access.

| Metric | Result |
| --- | --- |
| Review completion | **100%** (6/6 decisions) |
| Decisions with justification | **100%** (6/6) |
| Remediation success | **100%** (3/3 applied) |
| Unexpected changes | **0** |
| Last decision to remediation | **1h 49m** |
| Acceptance tests | **11/11 passed** |

---

## The Problem This Lab Solves

Joiner/Mover/Leaver automation ([Lab 1](https://github.com/kingsrule50/enterprise-iam-lifecycle-jml-automation)) is a **preventive** control: it only acts when HR records a change. Access still drifts:

- **Movers** keep their old access when a mover task fails or is skipped. Over time this becomes *privilege creep*.
- **Contractors** outlive their contracts. The engagement ends, but the guest account keeps its access.
- **App assignments** pile up, and nobody looks at them again.
- **Auditors** (SOX, ISO 27001, SOC 2) ask "who re-certified this access, on what basis, and can you prove the excess access was actually removed?"

I built this lab to show a repeatable, auditable **detective** control that answers all four: **register risk → approve change → review → apply → verify → close**.

---

## Architecture and Workflow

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
    EVID["Evidence<br/>snapshots, delta, metrics"]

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

**Scope boundary:** this ran in a shared Microsoft 365 development tenant using test identities only. The CAB approval was simulated in a ServiceNow Personal Developer Instance. I stopped the review instances early, once every decision was in, instead of waiting for the 3-day window to close. A privileged role (PIM) review was out of scope, because in a shared tenant a role review covers every assignment of that role.

---

## Technology

| Area | What I used |
| --- | --- |
| Identity governance | Microsoft Entra ID Governance access reviews: definitions, instances, decisions, apply |
| Licensing | Agent 365 Tier 3 seats, which include the **Entra ID P2** and **Entra ID Governance** service plans |
| Automation | PowerShell 7.7 on Linux Mint, Microsoft Graph PowerShell SDK 2.41, shared helper module with a private state file |
| Reviewer experience | My Access portal |
| ITSM | ServiceNow Personal Developer Instance: Normal change, CAB approval, change tasks, close codes |
| Evidence | Before/after membership and app-assignment snapshots, delta report, Entra audit log export, control metrics |

**Least privilege note:** my account in the shared tenant holds standing administrator roles. The lab itself only needs **Identity Governance Administrator**, **User Administrator** and **Groups Administrator**. In production I would activate them just-in-time through PIM.

---

## Lab Design

| Item | Value |
| --- | --- |
| Members | `KRS-AR-FinanceStay`, `KRS-AR-FinanceMover`, `KRS-AR-ITStay`, `KRS-AR-Reviewer` |
| Guests | `KRS-AR-GuestActive` (engagement active), `KRS-AR-GuestFormer` (engagement ended) |
| Groups | `KRS-AR-Finance`, `KRS-AR-IT`, `KRS-AR-Guests` (owned by the reviewer) |
| Enterprise app | `KRS-AR-FinanceApp` (assignment required) |
| Access reviews | `KRS-AR-Finance-Monthly`, `KRS-AR-Guests-Monthly`, `KRS-AR-FinanceApp-Monthly` |
| Review settings | Monthly, 3-day window, justification required, **no change on non-response**, **auto-apply off**, recommendations off |
| Change | CHG0030001 (Normal, CAB approved) · CTASK0010002 (R01, R02) · CTASK0010003 (R03) · CTASK0010004 (validation) |

**Safety rules I followed in the shared tenant:**

- I removed every object left over from an earlier attempt before starting, with a backup first.
- I used `KRS-AR-` prefixed test objects only, and kept all object IDs in a private state file.
- I chose attribute values that wouldn't match the tenant's existing dynamic groups.
- I confirmed no Conditional Access policy referenced the lab groups.
- I never changed tenant-wide settings or other people's objects.
- Every removal sat behind an **approved change task** and a typed confirmation.

---

# Implementation

## 1. Build the lab identities and access

I created the four member users, invited two B2B guests, and built the three groups and the enterprise app with PowerShell and Graph. I then took a **baseline snapshot** of every group membership and app assignment.

![Lab test users](screenshots/02a-test-users.png)

## 2. Seed the access creep and register the risk

I simulated a failed mover workflow: FinanceMover moved to IT but kept his Finance group and Finance app access. GuestFormer's engagement ended, but his guest access stayed. I recorded each finding in a [risk register](docs/risk-register.md) **before** any review ran, so the review result could be tested against it.

![Access creep](screenshots/03-access-creep.png)

## 3. Raise and approve the change (CHG0030001)

I raised a Normal change in ServiceNow with change tasks for each finding and for validation, and got technical and CAB approval before anything was created in Entra.

![Change request](screenshots/03-change-request.png)

---

## 4. Create the access reviews

I created three monthly reviews through Graph with a shared `New-LabReview` function: one for the Finance group, one for guests in the Guests group, and one for the Finance app's assignments. The settings are conservative: access is never removed without an explicit decision, and nothing is applied automatically.

![Review settings](screenshots/04c-review-settings.png)

## 5. Reviewer decisions

The reviewer signed in to My Access and decided each of the 6 assignments, with a justification tied to the HR or contract record for every one, approvals included.

![Reviewer decisions](screenshots/05b-reviewer-decisions.png)

I then exported the decisions and compared them with the risk register. All 6 matched what I had documented before the review ran.

![Decisions vs risk register](screenshots/05d-decisions-vs-risk-register.png)

---

## 6. Change-controlled remediation (CTASK0010002, CTASK0010003)

I applied the Finance group and Finance app reviews in the **Entra portal**. I applied the guest review through Graph **`applyDecisions`** behind a gate: it shows the decisions to be applied, requires the correct change task number, and requires a typed confirmation before it calls the API.

![Graph apply gate](screenshots/06c-apply-graph-gate.png)

> **The gate caught a real problem.** Stopping a recurring review instance immediately schedules the next one. My first apply attempt targeted that new, empty instance, and the gate showed zero decisions, so I cancelled. I added `Get-LabCompletedInstance` to always target the latest Completed or Applied instance.

---

## 7. Independent verification

I didn't rely on the review engine's status. I compared the before and after snapshots: exactly **3 removals** (R01, R02, R03) and **0 unexpected changes**.

![Delta](screenshots/07a-delta.png)

The **Entra audit log** shows the removals performed by the access review service. The rollback drill at 22:31 shows up separately as an administrative change.

![Audit log](screenshots/07b-audit-log.png)

**Rollback drill:** I proved a wrong decision could be reversed by restoring one removed membership and then removing it again, all under the change.

![Rollback drill](screenshots/07e-rollback-drill.png)

---

## 8. Metrics and closure (CTASK0010004)

I calculated the control metrics from the exported decisions and snapshots, then closed the validation task and the change.

![Control metrics](screenshots/07d-control-metrics.png)
![Change closed](screenshots/07f-change-closed.png)

Full step-by-step build with all 31 screenshots: [docs/walkthrough.md](docs/walkthrough.md)

---

## Validation Results

| Review | Decisions | Applied by | Result |
| --- | --- | --- | --- |
| KRS-AR-Finance-Monthly | FinanceStay **Approve** · FinanceMover **Deny** | Entra portal | FinanceMover removed from Finance group; IT access kept |
| KRS-AR-FinanceApp-Monthly | FinanceStay **Approve** · FinanceMover **Deny** | Entra portal | FinanceMover's app assignment removed |
| KRS-AR-Guests-Monthly | GuestActive **Approve** · GuestFormer **Deny** | Graph `applyDecisions` behind gate | GuestFormer removed from Guests group; guest account kept for the audit trail |
| All | 6/6 decided, 6/6 justified | | 3 removals, 0 unexpected changes, confirmed in the audit log |

Full test-case results (11 acceptance tests): [docs/test-results.md](docs/test-results.md)

---

## Findings

| # | Finding | Detected | Risk | Remediation |
| --- | --- | --- | --- | --- |
| R01 | FinanceMover transferred to IT but **kept Finance security group** membership | Pre-review snapshot | Medium: access to Finance resources with no business reason | Denied in the group review, removed under CTASK0010002 |
| R02 | FinanceMover **kept the Finance enterprise app** assignment | Pre-review snapshot | Medium: continued access to a finance application | Denied in the app review, removed under CTASK0010002 |
| R03 | GuestFormer's **engagement ended**, but guest access remained | Pre-review snapshot | Medium: an external party keeps access to internal resources | Denied in the guest review, removed through Graph under CTASK0010003 |

The full register, including the items that were kept or out of scope, is in [docs/risk-register.md](docs/risk-register.md).

---

## What I Learned (Troubleshooting)

- **"No change if reviewers don't respond" is `defaultDecisionEnabled = false` in Graph.** `defaultDecision` only accepts Approve, Deny or Recommendation, so setting it to "NoChange" fails.
- **Stopping a recurring instance schedules the next one immediately.** Scripts that pick "the newest instance" end up targeting an empty future instance. My approval gate caught it before anything was applied.
- **Graph rewrites app review scopes** to `principalResourceMembershipsScope`, so my scope check had to read `resourceScopes`.
- **`applyResult` is only recorded for decisions that change access.** Approved decisions stay `New`.
- **Status lags reality.** Apply jobs showed "Applying" for about an hour in the dev tenant, so I verified the actual removals from live snapshots instead of waiting.
- **A printed "OK" isn't proof:** my first guest invite script printed success lines even when the invitation failed. I rewrote it with `try/catch` and `-ErrorAction Stop` so it fails closed.

More detail: [docs/test-results.md](docs/test-results.md)

---

## Repository Structure

```
enterprise-entra-access-reviews-governance/
├── README.md
├── docs/
│   ├── risk-register.md      findings R01–R05, written before the review
│   ├── test-results.md       11 acceptance tests, metrics, observations
│   └── walkthrough.md        full step-by-step build, all 31 screenshots
├── scripts/
│   └── LabHelpers.ps1        state file, membership/app exports, review creation, completed-instance lookup
└── screenshots/              01c … 07f (sanitized)
```

Tenant identifiers, raw exports and the state file stay in `private/` and `evidence/`, which are excluded by `.gitignore` and never committed.

---

## Skills Demonstrated

- **Microsoft Entra ID Governance** access reviews for groups, guest users and enterprise applications
- Safe review design: independent reviewer, required justification, no change on non-response, no auto-apply
- **Microsoft Graph PowerShell** for building the lab, creating reviews, exporting decisions and applying them with `applyDecisions`
- **Change management** in **ServiceNow**: Normal change, CAB approval, change tasks per finding, close codes
- **Independent verification**: before/after snapshots, delta report, Entra audit log, rollback drill
- **Control metrics** an auditor can read: completion, justification, remediation success, time to remediate
- Working safely in a **shared tenant**: cleanup of prior attempts, prefixed objects, dynamic group and Conditional Access checks, private state

---

## Why This Matters

Access certification is one of the most heavily audited identity controls, and one of the most often done badly: rubber-stamped approvals, removals nobody checks, and no link to change management. In this lab I ran it the way it should run in production. I documented the risk before the review, separated the reviewer from the administrator, tied every removal to an approved change task, and proved the result with evidence the tenant generated itself rather than trusting a status field.

Lab 1 showed the preventive side: doing joiner, mover and leaver changes correctly. This lab is the detective side: catching the access that slipped through anyway, and proving it's gone.
