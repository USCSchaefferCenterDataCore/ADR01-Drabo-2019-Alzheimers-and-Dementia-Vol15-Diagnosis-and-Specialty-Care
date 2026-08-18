/*********************************************************************************************/
title1 'Initial AD Diagnosis and Time to Follow Up';

* Author: PF;
* Purpose: Cohort analysis - getting ADRD incidence for cohort group - sample 2008-2009;
* Adapted for Jenner: the original reads proj.confirmation_analytical_geo, a beneficiary-level
*   extract built earlier in the pipeline from restricted CMS Medicare claims (not distributed
*   in this repo). Replaced here with 16 fabricated beneficiaries carrying the fields the
*   incidence/missingness logic below reads: bene_id, birth_date, firstadrddt, death_date,
*   insamp2008/2009, inc2008/2009, den2008/2009, level2, level3, race_bg, sex. Every
*   DATA/PROC UNIVARIATE/PROC MEANS step is copied unchanged;
* Output: cohort_adrd_inc.xlsx;

options compress=yes nocenter ls=150 ps=200 errors=5 errorcheck=strict mprint merror
	mergenoby=warn varlenchk=error dkricond=error dkrocond=error msglevel=i;
/*********************************************************************************************/

/* mock proj.confirmation_analytical_geo: bene-level incidence + follow-up-level extract */
data confirmation_analytical_geo;
	length bene_id $10 level2 $20 level3 $20 race_bg $1 sex $1;
	input bene_id $ birth_date :mmddyy10. firstadrddt :mmddyy10. death_date :mmddyy10.
		insamp2008 insamp2009 inc2008 inc2009 den2008 den2009 race_bg $ sex $ level2 $ level3 $;
	format birth_date firstadrddt death_date mmddyy10.;
	datalines;
SYN00001 03/12/1935 06/01/2008 . 1 1 1 0 1 1 1 1 general specialist
SYN00002 07/22/1930 02/14/2009 12/12/2010 0 1 0 1 0 1 2 2 general general
SYN00003 11/05/1938 . . 1 1 0 0 1 1 5 1 . unknown followup
SYN00004 01/17/1932 04/03/2008 09/09/2009 1 0 1 0 1 0 1 2 specialist specialist
SYN00005 09/30/1940 12/12/2009 . 0 1 0 1 0 1 3 1 general general
SYN00006 05/08/1929 07/19/2007 03/03/2011 1 1 0 0 1 1 4 2 . .
SYN00007 02/25/1936 03/28/2008 . 1 0 1 0 1 0 1 1 specialist general
SYN00008 08/14/1933 10/22/2009 06/06/2012 0 1 0 1 0 1 2 1 general specialist
SYN00009 04/19/1927 05/05/2008 01/01/2009 1 0 1 0 1 0 1 2 general general
SYN00010 12/01/1941 11/11/2009 . 0 1 0 1 0 1 5 1 specialist specialist
SYN00011 06/06/1934 08/08/2008 . 1 1 1 1 1 1 1 2 general unknown followup
SYN00012 10/10/1928 . . 1 1 0 0 1 1 6 2 . .
SYN00013 03/03/1937 06/06/2009 12/12/2011 0 1 0 1 0 1 1 1 specialist general
SYN00014 07/07/1931 09/09/2008 . 1 0 1 0 1 0 2 2 general specialist
SYN00015 11/11/1939 02/02/2009 07/07/2013 0 1 0 1 0 1 1 1 general general
SYN00016 01/01/1926 03/03/2008 05/05/2009 1 0 1 0 1 0 7 2 specialist specialist
;
run;

libname proj (work);

* Checking the years on first adrddt;
proc contents data=confirmation_analytical_geo; run;

data confirmation_analytical_geo;
	set confirmation_analytical_geo;

	* Quantyfing how many people are dropped;
	if level2="" then do;
		if inc2008=1 then inc2008_level2miss=1;
		if inc2009=1 then inc2009_level2miss=1;
	end;
	if level3 in("","unknown followup") then do;
		if inc2008=1 then inc2008_level3miss=1;
		if inc2009=1 then inc2009_level3miss=1;
	end;
	inc2008_miss=max(inc2008_level2miss,inc2008_level3miss);
	inc2009_miss=max(inc2009_level2miss,inc2009_level3miss);

	* Getting incidence rate for combined 2008/2009 - total person-years in the denominator;
	if insamp2008 and (firstadrddt>=mdy(1,1,2008) or firstadrddt=.) and (death_date>=mdy(1,1,2008) or death_date=.) then
	inc08_person_year=(min(death_date,firstadrddt,mdy(12,31,2008))-mdy(1,1,2008))/365;
	if insamp2009 and (firstadrddt>=mdy(1,1,2009) or firstadrddt=.) and (death_date>=mdy(1,1,2009) or death_date=.) then
	inc09_person_year=(min(death_date,firstadrddt,mdy(12,31,2009))-mdy(1,1,2009))/365;
	inc0809_person_year=sum(inc08_person_year,inc09_person_year);
		inc0809_num=max(inc2008,inc2009);
		*leaveFFS=0;
		*if .<death_date<=mdy(12,31,2008) then leaveFFS=1;
		*else if insamp2009 ne 1 then leaveFFS=2;

run;

proc univariate data=confirmation_analytical_geo;
	var inc0809_person_year inc08_person_year inc09_person_year;
run;

options obs=100;
proc print data=confirmation_analytical_geo;
	var insamp: death_date firstadrddt inc0809_person_year inc0809_num bene_id birth_date;
	format death_date mmddyy10.;
run;

options obs=max;

proc means data=confirmation_analytical_geo noprint;
	class race_bg sex;
	output out=sum sum(inc2008 inc2009 den2008 den2009 inc2008_level2miss inc2009_level2miss inc2008_level3miss inc2009_level3miss
	inc2008_miss inc2009_miss inc0809_person_year inc0809_num)= mean(inc2008 inc2009)=avg_inc2008 avg_inc2009 lclm(inc2008 inc2009)=lclm_inc2008 lclm_inc2009
	uclm(inc2008 inc2009)=uclm_inc2008 uclm_inc2009;
run;

proc print data=sum; run;
