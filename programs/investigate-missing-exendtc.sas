/*******************************************************
 Program:  investigate_missing_exendtc.sas
 Purpose:  Investigate missing EXENDTC values in EX and
           decide how to derive TRTEDT in ADSL
 Input:    sdtm.ex, sdtm.dm, sdtm.ds
 Author:   Altjin Tuguldur
 Date:     December 2026
*******************************************************/

proc contents data=sdtm.ex;
run;
  

proc freq data=sdtm.ex nlevels;
	tables usubjid exendtc;
run;
   /* I am seeing 6 missing EXENDTC rows, and 1-4 records per subject */
  

/* So, to investigate, I print all rows with missing EXENDTC aka "End Date/Time of Treatment" */
proc print data=sdtm.ex;
	where exendtc eq " ";
run;

/* to check if end date of treatment is also missing in DM domain for those 6 rows, I ran a proc sql to check 
   DM reference dates */
proc sql;
	select usubjid, rfstdtc, rfendtc, rfxstdtc, rfxendtc, arm
	from sdtm.dm
	where usubjid in (select usubjid
					  from sdtm.ex
					  where exendtc=" ");
quit;
   /*  4 of 6 subjects have RFXENDTC in DM, 2 do not */
  
 
/* Confirming the blank is on each subject's last EX record */
proc sql;
	select e.usubjid, e.visit, e.exstdtc, e.exendtc, d.rfendtc, d.rfxendtc
	from sdtm.ex as e
		inner join sdtm.dm as d
		on e.usubjid = d.usubjid
	where e.usubjid in (select usubjid 
						from sdtm.ex
						where exendtc=" ")
	order by e.usubjid, e.exstdtc;
quit;

   /* For all 6 subjects, the missing EXENDTC is on their final EX record, so it affects TRTEDT */


/* Check DS for the 2 subjects with no RFXENDTC */
proc print data=sdtm.ds;
 	where usubjid in ("01-705-1018", "01-705-1382");
 	var usubjid dscat dsdecod dsterm dsstdtc;
 run;
 
   /* For the 2 subjects imputed from RFENDTC, I confirmed in DS that their disposition event date
     (DSSTDTC, DSCAT='Disposition event') matches RFENDTC. Both subjects discontinued early (one 
     withdrawal by subject, one protocol violation), which likely explains why their last dose date
     was not recorded */
    
   /* Decision: in adsl.sas, TRTEDT will be imputed from RFXENDTC (4 subjects)
   or, if RFXENDTC is missing, from RFENDTC (2 subjects). */
