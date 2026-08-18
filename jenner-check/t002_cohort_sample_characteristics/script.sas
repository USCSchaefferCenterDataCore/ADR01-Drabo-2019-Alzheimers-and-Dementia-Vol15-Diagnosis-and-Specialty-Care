/*********************************************************************************************/
title1 'Initial AD Diagnosis and Time to Follow Up';

* Author: PF;
* Purpose: Analyzing cohort sample characteristics;
* Adapted for Jenner: the original reads cohort.cohort_base, a beneficiary-level extract
*   built earlier in the pipeline from restricted CMS Medicare claims (never distributed in
*   this repo). Replaced here with 20 fabricated beneficiaries (synthetic bene_id values,
*   invented ages/dates) carrying the same six fields the original DATA step touches:
*   bene_id, firstadrddt, birth_date, sex, race_bg, firstadrdspec. The formats
*   ($raceft/$sexft/agegroup/dxcat/followupcat) and every PROC FREQ / PROC MEANS / merge
*   step below are copied unchanged;
* Output: cohort_analysis.xlsx;

options compress=yes nocenter ls=150 ps=200 errors=5 errorcheck=strict mprint merror
	mergenoby=warn varlenchk=error dkricond=error dkrocond=error msglevel=i;
/*********************************************************************************************/

proc format;
	value followupcat
		1="survived w/o followup"
		2="died w/o followup"
		3="survived w/ gen followup"
		4="died w/ gen followup"
		5="survived w/ spec followup"
		6="died w/ spec followup";
	value dxcat
		1="unspec"
		2="nonad"
		3="ad";
	value $raceft
		"0"="Unknown"
		"1"="Non-Hispanic White"
		"2"="Black"
		"3"="Other"
		"4"="Asian/Pacific Islander"
		"5"="Hispanic"
		"6"="American Indian/Alaska Native"
		"7"="All Races";
	value $sexft
		"1"="Male"
		"2"="Female";
	value agegroup
		67-<75 = "1. <75"
		75-<85  = "2. 75-84"
		85-high = "3. 85+";
run;

/* mock cohort.cohort_base: 20 synthetic beneficiaries */
data cohort_base;
	length bene_id $10 sex $1 race_bg $1;
	input bene_id $ birth_date :mmddyy10. firstadrddt :mmddyy10. firstadrdspec sex $ race_bg $;
	format birth_date firstadrddt mmddyy10.;
	datalines;
SYN00001 03/12/1935 06/01/2009 0 1 1
SYN00002 07/22/1930 02/14/2008 1 2 2
SYN00003 11/05/1938 09/09/2009 0 1 5
SYN00004 01/17/1932 04/03/2008 1 2 1
SYN00005 09/30/1940 12/12/2009 0 1 3
SYN00006 05/08/1929 07/19/2008 1 2 4
SYN00007 02/25/1936 03/28/2009 0 2 1
SYN00008 08/14/1933 10/22/2008 0 1 2
SYN00009 04/19/1927 05/05/2008 1 1 1
SYN00010 12/01/1941 11/11/2009 0 2 5
SYN00011 06/06/1934 08/08/2008 1 1 1
SYN00012 10/10/1928 01/30/2009 0 2 6
SYN00013 03/03/1937 06/06/2009 0 1 1
SYN00014 07/07/1931 09/09/2008 1 1 2
SYN00015 11/11/1939 02/02/2009 0 2 1
SYN00016 01/01/1926 03/03/2008 1 1 7
SYN00017 09/09/1935 07/07/2009 0 2 3
SYN00018 05/05/1930 10/10/2008 0 1 1
SYN00019 02/02/1933 04/04/2009 1 2 2
SYN00020 12/12/1938 08/08/2009 0 1 5
;
run;

/************************************ Patient Characteristics *************************************/
* All, First dx by  Gen, First dx by Spec;
* Conditional on follow-up: All, first dx by gen, first dx by spec;

* All;
data base;
	set cohort_base;
	by bene_id;
	agedx=(firstadrddt-birth_date)/365;
	agedx_cat=put(agedx,agegroup.);
	if last.bene_id;
run;

proc freq data=base noprint;
	format sex $sexft. race_bg $raceft.;
	table sex / out=sex_all (rename=(count=count_all percent=pct_all));
	table race_bg / out=race_all (rename=(count=count_all percent=pct_all));
	table agedx_cat / out=agecat_all (rename=(count=count_all percent=pct_all));
run;

proc means data=base noprint;
	output out=age_all mean(agedx)=avgage std(agedx)=stdage;
run;

* chi-square test on race differences by dx spec;
proc freq data=base;
	table race_bg*firstadrdspec / out=byrace_chisq chisq;
	output out=racebg_bydxspec n nmiss pchi;
run;

proc print data=racebg_bydxspec; run;

* Dx by Gen;
proc freq data=base noprint;
	where firstadrdspec=0;
	format sex $sexft. race_bg $raceft.;
	table sex / out=sex_g (rename=(count=count_g percent=pct_g));
	table race_bg / out=race_g (rename=(count=count_g percent=pct_g));
	table agedx_cat / out=agecat_g (rename=(count=count_g percent=pct_g));
run;

proc means data=base noprint;
	where firstadrdspec=0;
	output out=age_g mean(agedx)=avgage std(agedx)=stdage;
run;

* Dx by Spec;
proc freq data=base noprint;
	where firstadrdspec=1;
	format sex $sexft. race_bg $raceft.;
	table sex / out=sex_s (rename=(count=count_s percent=pct_s));
	table race_bg / out=race_s (rename=(count=count_s percent=pct_s));
	table agedx_cat / out=agecat_s (rename=(count=count_s percent=pct_s));
run;

proc means data=base noprint;
	where firstadrdspec=1;
	output out=age_s mean(agedx)=avgage std(agedx)=stdage;
run;

data sample_char_sex;
	merge sex_all sex_g sex_s;
	by sex;
run;

data sample_char_race;
	merge race_all race_g race_s;
	by race_bg;
run;

data sample_char_agecat;
	merge agecat_all agecat_g agecat_s;
	by agedx_cat;
run;

data sample_char_age;
	set age_all (in=a)
			age_g (in=b)
			age_s (in=c);
	if a then cat="all       ";
	if b then cat="g";
	if c then cat="s";
run;

proc print data=sample_char_sex; run;
proc print data=sample_char_race; run;
proc print data=sample_char_agecat; run;
proc print data=sample_char_age; run;
