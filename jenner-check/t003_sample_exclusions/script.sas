/*********************************************************************************************/
title1 'Initial AD Diagnosis and Time to Follow Up';

* Author: PF;
* Purpose: Quantifying sample restrictions from base sample;
* Adapted for Jenner: the originals reads proj.ffs_samp_0414 (yearly Medicare FFS enrollment
*   flags 2008-2014 + a race-exclusion flag) and proj.confirmation_analytical_geo
*   (bene_id/firstadrddt/den2008/den2009), both restricted-claims-derived extracts built
*   earlier in the pipeline and not distributed in this repo. Replaced here with 15
*   fabricated beneficiaries carrying only the fields the merges/arrays/IF logic below
*   touch. Every DATA/PROC UNIVARIATE step is copied unchanged;
* Output: cohort_analysis.xlsx;

options compress=yes nocenter ls=150 ps=200 errors=5 errorcheck=strict mprint merror
	mergenoby=warn varlenchk=error dkricond=error dkrocond=error msglevel=i;
/*********************************************************************************************/

/* mock proj.ffs_samp_0414: yearly FFS enrollment flags + race-exclusion flag */
data ffs_samp_0414;
	length bene_id $10;
	input bene_id $ ffs2yr2008 ffs2yr2009 ffs2yr2010 ffs2yr2011 ffs2yr2012 ffs2yr2013 ffs2yr2014 race_drop;
	datalines;
SYN00001 1 1 1 1 1 0 0 0
SYN00002 1 1 1 0 0 0 0 0
SYN00003 0 1 1 1 1 1 1 0
SYN00004 1 1 0 0 0 0 0 1
SYN00005 1 1 1 1 0 0 0 0
SYN00006 0 1 1 1 1 0 0 0
SYN00007 1 0 0 0 0 0 0 0
SYN00008 1 1 1 1 1 1 0 0
SYN00009 0 1 1 0 0 0 0 0
SYN00010 1 1 1 1 1 1 1 0
SYN00011 1 1 0 0 0 0 0 0
SYN00012 0 1 1 1 0 0 0 1
SYN00013 1 1 1 1 1 0 0 0
SYN00014 0 0 1 1 1 0 0 0
SYN00015 1 1 1 0 0 0 0 0
;
run;

/* mock proj.confirmation_analytical_geo: bene-level dx date + denominator flags */
data confirmation_analytical_geo;
	length bene_id $10;
	input bene_id $ firstadrddt :mmddyy10. den2008 den2009;
	format firstadrddt mmddyy10.;
	datalines;
SYN00001 06/01/2008 1 1
SYN00002 03/15/2007 1 1
SYN00003 09/09/2009 0 1
SYN00004 01/01/2007 1 0
SYN00005 11/11/2008 1 1
SYN00006 07/07/2009 0 1
SYN00007 02/02/2008 1 0
SYN00008 12/12/2009 1 1
SYN00009 04/04/2009 0 1
SYN00010 10/10/2008 1 1
SYN00011 05/05/2008 1 0
SYN00012 08/08/2009 0 1
SYN00013 06/06/2008 1 1
SYN00014 09/09/2009 0 1
SYN00015 01/20/2008 1 0
;
run;

libname proj (work);

* Finding all people who are in sample in 2008 or 2009;
data sample;
	merge ffs_samp_0414 (in=a) confirmation_analytical_geo (in=b keep=bene_id firstadrddt);
	by bene_id;

	array ffs2yr [2008:2014] ffs2yr2008-ffs2yr2014;

	if ffs2yr2008 or ffs2yr2009;
	ffspersonyears=1;

	if ffs2yr2008 then do year=2009 to 2013;
		if ffs2yr[year]=1 then ffspersonyears=year-2008;
	end;
	else if ffs2yr2009 then do year=2010 to 2014;
		if ffs2yr[year]=1 then ffspersonyears=year-2009;
	end;

run;

proc univariate data=sample noprint outtable=ffs_stats; var ffspersonyears; run;

data sample1 drop_race drop_prioradrd;
	set sample;

	if race_drop=1 then output drop_race;
	else if (ffs2yr2008 and .<firstadrddt<mdy(1,1,2008)) or (ffs2yr2008 ne 1 and ffs2yr2009 and .<firstadrddt<mdy(1,1,2009)) then output drop_prioradrd;
	else output sample1;

run;

proc univariate data=drop_race noprint outtable=drop_race_stats; var ffspersonyears; run;
proc univariate data=drop_prioradrd noprint outtable=drop_prioradrd_stats; var ffspersonyears; run;
proc univariate data=sample1 noprint outtable=insamp_stats; var ffspersonyears; run;

data all_personyears;
	set ffs_stats drop_race_stats drop_prioradrd_stats insamp_stats;
run;

proc print data=all_personyears; run;

* Check against den2008 and 2009 in confirmation_analytical_geo;
data check;
	set confirmation_analytical_geo (keep=bene_id den2008 den2009);
	by bene_id;
	if last.bene_id;
	if den2008 or den2009;
run;

* ok. whats going on with people who aren't in den - what's up with this;
data nonmatch;
	merge check (in=a) sample1 (in=b);
	by bene_id;
	if not(a and b);
run;

options obs=200;
proc print data=nonmatch; run;
