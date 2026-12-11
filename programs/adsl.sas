/************************************************************ 
Program: adsl.sas
Purpose: Create ADSL (subject-level analysis dataset), Part 1
Input: sdtm.dm
Output: adam.adsl
Author: Altjin Tuguldur
Date: Dec 2026
************************************************************/

libname sdtm "~/cdisc/sdtm_sas";

libname adam "~/cdisc/adam_sas";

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
