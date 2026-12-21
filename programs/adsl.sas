/*=====================================================================
  Program : adsl.sas
  Project : CDISC Pilot 01 (CDISCPILOT01) SAS Portfolio Project
  Purpose : Derive the ADaM Subject-Level Analysis Dataset (ADSL)
            from SDTM DM, EX and DS
  Author  : Ada Tuguldur
=====================================================================*/

libname sdtm "/home/u64588614/cdisc/sdtm_sas";
libname adam "/home/u64588614/cdisc/adam_sas";


/*=====================================================================
  PART 1: Demographics and Treatment Variables (from DM)
  New variables: TRT01P, TRT01PN, TRT01A, TRT01AN, AGEGR1, AGEGR1N, ITTFL
=====================================================================*/

/* Derive planned and actual treatment, age group and ITT flag.
   Screen failures are excluded by keeping only randomized arms. */
data adam.adsl;
    set sdtm.dm;
    where armcd in ("Pbo", "Xan_Lo", "Xan_Hi");
    length TRT01P AGEGR1 TRT01A $30;
    drop domain;
    ITTFL="Y";

    /* Planned treatment from ARM */
    if arm = "Placebo" then do;
        TRT01P = "Placebo";
        TRT01PN=0;
    end;
    else if arm = "Xanomeline High Dose" then do;
        TRT01P = "Xanomeline High Dose";
        TRT01PN=81;
    end;
    else if arm = "Xanomeline Low Dose" then do;
        TRT01P = "Xanomeline Low Dose";
        TRT01PN=54;
    end;

    /* Age group (missing age checked first, since missing sorts lowest) */
    if age = . then do;
        AGEGR1 = " ";
        AGEGR1N = .;
    end;
    else if age < 65 then do;
        AGEGR1 = "<65";
        AGEGR1N = 1;
    end;
    else if age >=65 and age <= 80 then do;
        AGEGR1 = "65-80";
        AGEGR1N = 2;
    end;
    else if age > 80 then do;
        AGEGR1 = ">80";
        AGEGR1N = 3;
    end;

    /* Actual treatment from ACTARM */
    if actarm = "Placebo" then do;
        TRT01A = "Placebo";
        TRT01AN = 0;
    end;
    else if actarm = "Xanomeline High Dose" then do;
        TRT01A = "Xanomeline High Dose";
        TRT01AN = 81;
    end;
    else if actarm = "Xanomeline Low Dose" then do;
        TRT01A = "Xanomeline Low Dose";
        TRT01AN = 54;
    end;

    label TRT01P = "Planned Treatment for Period 01"
        TRT01PN = "Planned Treatment for Period 01 (N)"
        TRT01A = "Actual Treatment for Period 01"
        TRT01AN = "Actual Treatment for Period 01 (N)"
        AGEGR1 = "Pooled Age Group 1"
        AGEGR1N = "Pooled Age Group 1 (N)"
        ITTFL = "Intent-to-Treat Population Flag";
run;

/* P1 QC 1 (Logic): Cross-tabs to confirm each derivation.
   - ARM vs ACTARM: do planned and actual arms match?
   - TRT01P vs TRT01PN: does each treatment get the right number?
   - AGEGR1 by TRT01P, and AGE vs AGEGR1: are age groups assigned correctly?
   - TRT01PN vs TRT01AN: planned vs actual treatment numbers */
title "P1 QC 1: Treatment and Age Group Derivation Checks";
proc freq data=adam.adsl;
    tables arm*actarm / nopercent norow nocol list missing;
    tables TRT01P * TRT01PN /nocol norow nopercent list missing;
    tables agegr1 * TRT01P / nocol norow nopercent list missing;
    tables age * agegr1 / list missing;
    tables trt01pn * trt01an / list missing;
run;

/* P1 QC 2 (Exploratory): List subjects whose planned arm differs from actual arm.
   Result: 12 subjects planned for High Dose received Low Dose. */
title "P1 QC 2: Subjects Whose Planned Arm Differs from Actual Arm";
proc print data=adam.adsl;
    where arm ne actarm;
    var usubjid arm actarm;
run;

/* P1 QC 3 (Completeness): Confirm one row per subject.
   Result: 254 rows = 254 distinct USUBJIDs. */
title "P1 QC 3: ADSL Row and Subject Counts";
proc sql;
    select count(*) as row_num,
           count (distinct usubjid) as subj_num
    from adam.adsl;
quit;


/*=====================================================================
  PART 2: Treatment Exposure Variables (from EX)
  New variables: TRTSDT, TRTEDT, TRTDURD, SAFFL
=====================================================================*/

/* Convert character ISO dates to numeric SAS dates */
data work.ex_dates;
    set sdtm.ex;
    exstdt=input(exstdtc, yymmdd10.);
    exendt=input(exendtc, yymmdd10.);
    format exstdt exendt date9.;
run;

/* P2 QC 1 (Logic): Spot-check that converted dates match the original character dates. */
title "P2 QC 1: EX Date Conversion Check (First 10 Records)";
proc print data=work.ex_dates (obs=10);
    var usubjid exstdt exstdtc exendt exendtc;
run;

/* Sort EX by subject and start date so first/last records are in date order */
proc sort data=work.ex_dates;
    by usubjid exstdt;
run;

/* Collapse EX to one row per subject:
   TRTSDT = start date of the first exposure record
   LASTEXENDT = end date of the last exposure record (helper variable) */
data work.ex_1row;
    set work.ex_dates;
    by usubjid;
    retain trtsdt;
    if first.usubjid then trtsdt=exstdt;
    if last.usubjid then do;
        lastexendt=exendt;
        output;
    end;
    keep usubjid trtsdt lastexendt;
    format trtsdt lastexendt date9.;
run;

/* P2 QC 2 (Completeness): List subjects whose last exposure record has no end date.
   Result: 6 subjects, each on a different subject's final record. */
title "P2 QC 2: Subjects with Missing Last Exposure End Date";
proc print data=work.ex_1row;
    where lastexendt eq .;
run;

/* P2 QC 3 (Completeness): Confirm one row per subject and that subject counts match EX. */
title "P2 QC 3: EX Row and Subject Counts";
proc sql;
    select count(*) as n_rows,
           count(distinct usubjid) as n_subj
    from work.ex_1row;

    select count(distinct usubjid) as n_subj_in_ex
    from sdtm.ex;
quit;

/* Sort ADSL by subject before merging, in case it is not already sorted */
proc sort data=adam.adsl;
    by usubjid;
run;

/* Merge exposure dates onto ADSL and derive treatment variables.
   TRTEDT = LASTEXENDT; if missing, imputed from RFXENDT, then RFENDT (in order of priority).
   TRTDURD = TRTEDT - TRTSDT + 1.
   SAFFL = Y if the subject received at least one dose (TRTSDT not missing). */
data adam.adsl;
    merge work.ex_1row adam.adsl (in=inA);
    by usubjid;

    rfxendt=input(rfxendtc, yymmdd10.);
    rfendt=input(rfendtc, yymmdd10.);

    trtedt=lastexendt;
    if trtedt=. then trtedt=rfxendt;
    if trtedt=. then trtedt=rfendt;

    if inA;

    trtdurd=trtedt-trtsdt+1;

    format rfxendt rfendt trtedt date9.;

    if trtsdt ne . then SAFFL = 'Y';
        else SAFFL = 'N';

    label trtsdt='Date of First Exposure to Treatment'
          trtedt='Date of Last Exposure to Treatment'
          trtdurd='Total Treatment Duration'
          saffl='Safety Population Flag';

    /* Drop helper variables */
    drop lastexendt rfxendt rfendt;
run;

/* P2 QC 4 (Structure): Confirm TRTSDT, TRTEDT, TRTDURD and SAFFL exist with labels,
   and that helper variables were dropped. */
title "P2 QC 4: ADSL Dataset Structure After Part 2";
proc contents data=adam.adsl varnum;
run;

/* P2 QC 5 (Reasonableness): Safety population by actual treatment.
   Expected: all SAFFL = Y. Result: all 254 subjects are in the safety population. */
title "P2 QC 5: Safety Population by Actual Treatment";
title2 "Expected: all SAFFL = Y";
proc freq data=adam.adsl;
    tables trt01a*saffl / list missing;
run;

/* P2 QC 6 (Logic): No subject should have a start date after their end date.
   Expected: no observations (check the log). */
title "P2 QC 6: Subjects with Treatment Start Date After End Date";
title2 "Expected: no observations";
proc print data=adam.adsl;
    where trtsdt > trtedt;
run;

/* P2 QC (Imputation, kept for reference): Verify imputed TRTEDT for the 6 subjects
   whose final EX record had a missing end date. Expected: 4 match RFXENDT, 2 match RFENDT.
   This check was run before the DROP statement, since it uses helper variables. */
/* proc print data=adam.adsl;
       var usubjid lastexendt rfxendt rfendt trtedt;
       where lastexendt = .;
   run; */

/* P2 QC 7 (Reasonableness): Summary of treatment duration.
   Expected: no missing or negative values; planned treatment was about 26 weeks. */
title "P2 QC 7: Treatment Duration Summary (Days)";
proc means data=adam.adsl nmiss n mean min max;
    var trtdurd;
run;

/* P2 QC 8 (Reasonableness): Investigate durations over 200 days.
   Result: 2 subjects (210 and 212 days), neither imputed, last dose consistent
   with RFXENDT. No changes made. */
title "P2 QC 8: Subjects with Treatment Duration Over 200 Days";
proc print data=adam.adsl;
    where trtdurd > 200;
    var usubjid trt01a trtsdt trtedt trtdurd rfxendtc rfendtc;
run;


/*=====================================================================
  PART 3: End of Study Variables (from DS)
  New variables: EOSSTT, DCSREAS, EOSDT
=====================================================================*/

/* P3 QC 1 (Profiling): Count DS records by category.
   DS mixes end-of-study records (DISPOSITION EVENT) with other events.
   Result: 306 DISPOSITION EVENT rows, 290 OTHER EVENT rows. */
title "P3 QC 1: DS Records by Category";
proc freq data=sdtm.ds;
    tables dscat;
run;

/* P3 QC 2 (Profiling): Cross-tab category by decoded term to confirm that
   completion and discontinuation reasons sit under DISPOSITION EVENT. */
title "P3 QC 2: Disposition Category by Decoded Term";
proc freq data=sdtm.ds;
    tables dscat*dsdecod / list;
run;

/* P3 QC 3 (Completeness): Confirm exactly one disposition record per subject,
   so the merge does not duplicate anyone.
   Result: 306 rows = 306 distinct USUBJIDs. */
title "P3 QC 3: Disposition Records vs Distinct Subjects";
proc sql;
    select count(*) as rows,
           count(distinct usubjid) as n_subj
    from sdtm.ds
    where dscat='DISPOSITION EVENT';
quit;

/* Keep only disposition event records and the columns needed for derivation */
data ds_derived;
    set sdtm.ds;
    where dscat='DISPOSITION EVENT';
    keep usubjid dsdecod dsstdtc;
run;

/* Sort both datasets by subject before merging */
proc sort data=ds_derived;
    by usubjid;
run;

proc sort data=adam.adsl;
    by usubjid;
run;

/* P3 QC 4 (Completeness): Check that every ADSL subject has a disposition record.
   A missing record would fall into the ELSE branch and be wrongly set to DISCONTINUED.
   Expected: 0. Result: 0. All 254 ADSL subjects have a disposition event record. */
title "P3 QC 4: ADSL Subjects Missing a Disposition Record";
title2 "Expected: 0";
proc sql;
    select count(*) as n_no_ds
    from adam.adsl
    where usubjid not in (select usubjid from ds_derived);
quit;

/* Derive end-of-study variables.
   EOSSTT  = COMPLETED if DSDECOD is COMPLETED, otherwise DISCONTINUED
   DCSREAS = DSDECOD for discontinued subjects; blank for completers
   EOSDT   = numeric version of DSSTDTC (disposition event start date)
   Keep only ADSL subjects (if inA) so screen failures in DS are excluded. */
data adam.adsl;
    length eosstt dcsreas $40;
    merge ds_derived adam.adsl(in=inA);
    by usubjid;
    if inA;

    if dsdecod='COMPLETED' then eosstt='COMPLETED';
    else eosstt='DISCONTINUED';

    if dsdecod ne 'COMPLETED' then dcsreas=dsdecod;

    eosdt=input(dsstdtc, yymmdd10.);
    format eosdt date9.;

    label eosstt='End of Study Status'
          dcsreas='Reason for Discontinuation from Study'
          eosdt='End of Study Date';

    /* Drop helper variables */
    drop dsdecod dsstdtc;
run;

/* P3 QC 5 (Structure): Confirm EOSSTT, DCSREAS and EOSDT exist with correct
   types and labels, and that helper variables (DSDECOD, DSSTDTC) were dropped. */
title "P3 QC 5: ADSL Dataset Structure After Part 3";
proc contents data=adam.adsl varnum;
run;

/* P3 QC 6 (Reasonableness): Completed vs discontinued by actual treatment.
   Totals should match arm sizes (86/96/72).
   Result: Placebo 58/28, High 27/45, Low 25/71. Discontinuations increase with dose. */
title "P3 QC 6: End of Study Status by Actual Treatment";
proc freq data=adam.adsl;
    tables trt01a*eosstt / list missing;
run;

/* P3 QC 7 (Logic): Reasons should appear only for discontinued subjects.
   Result: all 110 COMPLETED subjects have blank DCSREAS.
   Most common discontinuation reason: ADVERSE EVENT (92). */
title "P3 QC 7: End of Study Status by Discontinuation Reason";
proc freq data=adam.adsl;
    tables eosstt*dcsreas / list missing;
run;

/* P3 QC 8 (Consistency): Compare derived EOSDT with DM reference end date (RFENDTC).
   Result: 1 mismatch (EOSDT 01AUG2013 vs RFENDTC 02AUG2013),
   likely a final visit recorded the day after the disposition event. */
title "P3 QC 8: EOSDT vs RFENDTC Mismatches";
proc sql;
    select count(*) as n_mismatch
    from adam.adsl
    where eosdt ne input(rfendtc, yymmdd10.);
quit;

proc print data=adam.adsl;
    where eosdt ne input(rfendtc, yymmdd10.);
    var usubjid eosdt rfendtc;
run;

/* P3 QC 9 (Exploratory): End-of-study status and reasons for the 12 subjects whose
   actual treatment differed from planned (planned High Dose, received Low Dose).
   Finding: all 12 discontinued the study. */
title "P3 QC 9a: End of Study Status for Subjects with Planned vs Actual Treatment Difference";
proc freq data=adam.adsl;
    where trt01p ne trt01a;
    tables trt01p*trt01a*eosstt / list missing;
run;

title "P3 QC 9b: Discontinuation Reasons for Subjects with Planned vs Actual Treatment Difference";
proc freq data=adam.adsl;
    where trt01p ne trt01a;
    tables eosstt*dcsreas / list missing;
run;

/* Clear titles so they do not carry into other programs */
title;
