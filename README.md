# CDISC Pilot 01: Clinical Trial Programming in SAS

An end-to-end clinical trial programming project using the public **CDISC Pilot 01** study data, following the industry-standard workflow used at CROs and pharmaceutical companies:

**SDTM (raw trial data) → ADaM (analysis datasets) → TLFs (tables, listings, figures)**

## About the Study
CDISC Pilot 01 is based on a randomized, placebo-controlled trial of a **xanomeline transdermal patch in patients with mild to moderate Alzheimer's disease**. 254 subjects were randomized to one of three arms:

| Arm | Subjects |
|---|---|
| Placebo | 86 |
| Xanomeline Low Dose (54 mg) | 84 |
| Xanomeline High Dose (81 mg) | 84 |

**Data source:** [cdisc-org/sdtm-adam-pilot-project](https://github.com/cdisc-org/sdtm-adam-pilot-project) (SDTM datasets in SAS transport/XPT format). Data files are not included in this repository.

## Project Progress
| Step | Program | Status |
|---|---|---|
| Import SDTM XPT files | — | Done |
| ADSL Part 1: treatment variables, age groups, ITT flag | `programs/adsl.sas` | Done |
| ADSL Part 2: treatment dates, duration, safety flag (from EX) | `programs/adsl.sas` | In progress |
| ADSL Part 3: study completion and discontinuation (from DS) | `programs/adsl.sas` | Planned |
| Demographics table | — | Planned |
| ADAE + adverse events summary table | — | Planned |

## Key Finding from QC
While validating ADSL, I found **12 subjects randomized to Xanomeline High Dose whose actual treatment (ACTARM) was Xanomeline Low Dose**. I derived actual treatment variables (`TRT01A`/`TRT01AN`) from ACTARM, separately from planned treatment (`TRT01P`/`TRT01PN`), so that:
- **efficacy analyses** use planned treatment (intent-to-treat), and
- **safety analyses** reflect the treatment subjects actually received.

## Quality Control
Each program ends with independent QC checks, including:
- Record counts and one-row-per-subject verification (254 rows / 254 unique subjects)
- Frequency cross-tabulations confirming every derived variable maps correctly
- Boundary checks on derived age groups (ages 65 and 80)
- Planned vs. actual treatment reconciliation

## Tools
SAS 9.4 (SAS OnDemand for Academics) · CDISC SDTM & ADaM standards

## Author
**Altjin (Ada) Tuguldur**, SAS Certified Specialist: Base Programming Using SAS 9.4
https://www.linkedin.com/in/altjin-tuguldur-61a41b288/ 
