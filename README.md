# CDISC Pilot 01: SAS Clinical Trial Programming Project

An end-to-end clinical trial programming workflow in SAS: raw **SDTM** data → **ADaM** analysis datasets → **TLFs** (tables, listings, figures), built on the public CDISC Pilot 01 study.

## Study

| | |
|---|---|
| **Study** | CDISC Pilot 01 (CDISCPILOT01) |
| **Design** | Randomized, placebo-controlled trial of the xanomeline transdermal patch |
| **Population** | Patients with mild to moderate Alzheimer's disease |
| **Subjects** | 254 randomized (screen failures excluded) |
| **Arms** | Placebo, Xanomeline Low Dose (54 mg), Xanomeline High Dose (81 mg) |

## Progress

| Step | Status |
|---|---|
| Import SDTM datasets (DM, EX, DS) |  Complete |
| ADSL Part 1: Demographics and treatment (DM) |  Complete |
| ADSL Part 2: Treatment exposure (EX) |  Complete |
| ADSL Part 3: End of study (DS) |  Complete |
| Table: Demographics by treatment |  Next |
| Table: Subject disposition |  Planned |
| ADAE and adverse events summary |  Planned |

## Repository Structure

```
programs/
├── adsl.sas                          # Builds ADSL (Parts 1–3) with QC checks
└── investigate_missing_exendtc.sas   # Investigation of missing exposure end dates
```

## ADSL Variables Derived

| Part | Source | Variables |
|---|---|---|
| 1 | DM | TRT01P, TRT01PN, TRT01A, TRT01AN, AGEGR1, AGEGR1N, ITTFL |
| 2 | EX (+ DM) | TRTSDT, TRTEDT, TRTDURD, SAFFL |
| 3 | DS | EOSSTT, DCSREAS, EOSDT |

## Key Findings

- **Planned vs. actual treatment:** 12 subjects randomized to High Dose actually received Low Dose, so planned (TRT01P) and actual (TRT01A) treatment were derived separately. Actual treatment counts: Placebo 86, Low Dose 96, High Dose 72.
- **All 12 of those subjects discontinued the study.**
- **Missing exposure end dates:** 6 subjects had no end date on their final EX record. TRTEDT was imputed from RFXENDTC (4 subjects), then RFENDTC (2 subjects), in order of priority. The 2 RFENDTC dates were confirmed against the DS disposition event date.
- **Treatment duration:** mean of about 114 days vs. about 182 days planned. 2 subjects had over 200 days (210 and 212); both were reviewed and consistent with DM.
- **Discontinuation rises with dose:** Placebo 28 of 86, Low Dose 71 of 96, High Dose 45 of 72. The most common reason was adverse events (92 subjects).

## Quality Control

Every derivation is followed by titled QC checks in four categories:

- **Completeness:** one row per subject, no missing source records
- **Structure:** variables, types and labels confirmed with PROC CONTENTS
- **Logic:** rules applied correctly (e.g., reasons only for discontinued subjects; no start date after end date)
- **Reasonableness and consistency:** counts match arm sizes; derived dates cross-checked across domains (1 EOSDT vs. RFENDTC difference of one day, documented)

## Tools

- SAS 9.4 (SAS OnDemand for Academics)
- CDISC SDTM and ADaM standards

## Author

**Altjin (Ada) Tuguldur**, SAS Certified Specialist: Base Programming Using SAS 9.4
https://www.linkedin.com/in/altjin-tuguldur-61a41b288/ 
