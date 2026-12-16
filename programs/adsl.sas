 Purpose:  Create ADSL (subject-level analysis dataset)
           Part 1: treatment, age group, ITT flag (from DM)
           Part 2: treatment dates, duration, safety flag (from EX)
 Input:    sdtm.dm, sdtm.ex

/******************************************************************* PART 1 *******************************************************************/

libname sdtm "/home/u64588614/cdisc/sdtm_sas";

libname adam "/home/u64588614/cdisc/adam_sas";

data adam.adsl;
	set sdtm.dm;
	where armcd in ("Pbo", "Xan_Lo", "Xan_Hi");
	length TRT01P AGEGR1 TRT01A $30;
	drop domain;
	ITTFL="Y";
	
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

proc freq data=adam.adsl;
	/* checked to see if arm and actarm match */
	tables arm*actarm / nopercent norow nocol list missing;
	/* checked to see if each group got the right num */
	tables TRT01P * TRT01PN /nocol norow nopercent list missing;
	/* checked to see if age groups were correctly assigned */
	tables agegr1 * TRT01P / nocol norow nopercent list missing;
	tables age * agegr1 / list missing;
	tables trt01pn * trt01an / list missing;
run;

proc print data=adam.adsl;
	where arm ne actarm;
	var usubjid arm actarm;
run;

/* counted number of rows and num of subjects */
proc sql;
	select count(*) as row_num,
		   count (distinct usubjid) as subj_num
	from adam.adsl;
quit;

/******************************************************************* PART 2 *******************************************************************/

*formatting char dates to sas dates;
data work.ex_dates;
	set sdtm.ex;
	exstdt=input(exstdtc, yymmdd10.);
	exendt=input(exendtc, yymmdd10.);
	format exstdt exendt date9.;
run;

*checking to see if dates created are accurate;
proc print data=work.ex_dates (obs=10);
	var usubjid exstdt exstdtc exendt exendtc;
run;


*sorting domain ex by usubjid;
proc sort data=work.ex_dates;
	by usubjid exstdt;
run;

*creating a table with only 1 row per usubjid;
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


*checking to see if the rows with missing end date are correct by usubjid;
proc print data=work.ex_1row;
	where lastexendt eq .;
run;

*checking to see if row counts match;
proc sql;
	select count(*) as n_rows,
	       count(distinct usubjid) as n_subj
	from work.ex_1row;

	select count(distinct usubjid) as n_subj_in_ex
	from sdtm.ex;
quit;

*Before merging work.ex_1row with adam.adsl, I will be sorting adam.adsl by usubjid just in case it's not properly sorted;
proc sort data=adam.adsl;
	by usubjid;
run;

*Here, I am merging my phase 1 with phase 2 by usubjid now that each usubjid gets 1 row;
data adam.adsl;
	merge work.ex_1row adam.adsl (in=inA);
	by usubjid;
	
	rfxendt=input(rfxendtc, yymmdd10.);
	rfendt=input(rfendtc, yymmdd10.);
	
	/* missing lastexendt dates were derived from rfxendt and rfendt sequentially */
	/* lastexendt was here used as a helper variable */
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
		  
	/* MAKE SURE TO UNCOMMENT DROP STATEMENT */
	*drop lastexendt rfxendt rfendt;
	
run;

*QC Checks;

*Confirm the 4 new variables TRTSDT, TRTEDT, TRTDURD, SAFFL exist with labels, and helped variables are dropped;
proc contents data=adam.adsl varnum;
	run;

*Safety population by actual treatment. Expect all SAFFL='Y';
proc freq data=adam.adsl;
	tables trt01a*saffl / list missing;
run;

*Date logic check;
proc print data=adam.adsl;
	where trtsdt > trtedt;
run;

*Verify imputed TRTEDT for the 6 subjects whose final EX record had a missing end date. Expect 4 to match RFXENDT and 2 to match RFENDT;
proc print data=adam.adsl;
	var usubjid lastexendt rfxendt rfendt trtedt;
	where lastexendt = .;
run;

*Reasonableness check on treatment duration. Expect no missing or negative values, planned treatment was about 26 weeks;
proc means data=adam.adsl nmiss n mean min max;
	var trtdurd;
run;

*Investigate durations over 200 days. Findings: 2 subjects had more than 200 days, neither imputed, last dose consistent with RFXENDT, no changes made;
proc print data=adam.adsl;
	where trtdurd > 200;
	var usubjid trt01a trtsdt trtedt trtdurd rfxendtc rfendtc;
run;

