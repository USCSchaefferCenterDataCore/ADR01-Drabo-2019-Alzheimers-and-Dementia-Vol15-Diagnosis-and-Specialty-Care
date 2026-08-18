/*********************************************************************************************/
title1 'Initial AD Diagnosis and Time to Follow Up';

* Author: PF;
* Purpose: Merges providers to carrier merged file;
* Adapted for Jenner: the original reads addrugs.adrd_dxprv_car_2002_2016,
*   addrugs.adrd_dxprv_car_r2002_2016 and dementia.adrd_dx_carmrg_2002_2016 -- three
*   restricted-claims-derived carrier-line/header extracts built earlier in the pipeline,
*   not distributed in this repo. Replaced here with three small fabricated tables
*   carrying only the bene_id/year/claim_id/demdx_dt/hcfaspcl/prf_npi/prf_upin/prgrpnpi/
*   rfr_upin/rfr_npi fields the PROC SQL/PROC TRANSPOSE/merge logic below reads. Every
*   %transpose call, merge and PROC FREQ/PROC PRINT step is copied unchanged;
* Output: ad_dx_prov_carmrg_2002_2016;

options compress=yes nocenter ls=150 ps=200 errors=5 errorabend errorcheck=strict mprint merror
	mergenoby=warn varlenchk=error dkricond=error dkrocond=error msglevel=i;
/*********************************************************************************************/

%let maxyr=2016;

/* mock addrugs.adrd_dxprv_car_2002_2016: carrier-line diagnosis + provider extract */
data adrd_dxprv_car_2002_2016;
	length bene_id $10 claim_id $15 hcfaspcl $2 prf_npi $10 prf_upin $6 prgrpnpi $10;
	input bene_id $ year claim_id $ demdx_dt :date9. hcfaspcl $ prf_npi $ prf_upin $ prgrpnpi $;
	format demdx_dt date9.;
	datalines;
SYN00001 2009 CLM0001001 01JAN2009 13 1234567890 A11111 9876543210
SYN00002 2009 CLM0001002 15FEB2009 26 2234567890 A22222 8876543210
SYN00003 2010 CLM0001003 20MAR2010 86 3234567890 A33333 7876543210
SYN00004 2010 CLM0001004 05APR2010 38 4234567890 A44444 6876543210
SYN00005 2011 CLM0001005 30MAY2011 27 5234567890 A55555 5876543210
;
run;

/* mock addrugs.adrd_dxprv_car_r2002_2016: carrier-header referring-provider extract */
data adrd_dxprv_car_r2002_2016;
	length bene_id $10 claim_id $15 rfr_upin $6 rfr_npi $10;
	input bene_id $ year claim_id $ demdx_dt :date9. rfr_upin $ rfr_npi $;
	format demdx_dt date9.;
	datalines;
SYN00001 2009 CLM0001001 01JAN2009 B11111 1111111111
SYN00002 2009 CLM0001002 15FEB2009 B22222 2222222222
SYN00003 2010 CLM0001003 20MAR2010 B33333 3333333333
SYN00004 2010 CLM0001004 05APR2010 B44444 4444444444
SYN00005 2011 CLM0001005 30MAY2011 B55555 5555555555
;
run;

/* mock dementia.adrd_dx_carmrg_2002_2016: dementia dx extract, for the date-match check */
data adrd_dx_carmrg_2002_2016;
	length bene_id $10 claim_id $15;
	input bene_id $ year claim_id $ demdx_dt :date9.;
	format demdx_dt date9.;
	datalines;
SYN00001 2009 CLM0001001 01JAN2009
SYN00002 2009 CLM0001002 15FEB2009
SYN00003 2010 CLM0001003 21MAR2010
SYN00004 2010 CLM0001004 05APR2010
SYN00005 2011 CLM0001005 30MAY2011
;
run;

***** Transpose carrier line and header files by claim id to get on claim_id level;

proc sql;
	create table carline_uniquedt as
	select distinct bene_id, year, claim_id, demdx_dt as linedx_dt
	from adrd_dxprv_car_2002_&maxyr. (where=(bene_id ne ""));
quit;

proc sql;
	create table carline_unique as
	select distinct bene_id, year, claim_id, hcfaspcl, prf_npi, prf_upin, prgrpnpi
	from adrd_dxprv_car_2002_&maxyr. (where=(bene_id ne ""));
quit;

proc sql;
	create table car_unique as
	select distinct bene_id, year, claim_id, demdx_dt, rfr_upin, rfr_npi
	from adrd_dxprv_car_r2002_&maxyr. (where=(bene_id ne ""))
quit;

%macro transpose(data,out,var);
proc transpose data=&data out=&out (drop=_name_ _label_) prefix=&var;
	var &var;
	by bene_id year claim_id;
run;
%mend;

%transpose(carline_uniquedt,carline_t_dt,linedx_dt)
%transpose(carline_unique,carline_t_hcfa,hcfaspcl)
%transpose(carline_unique,carline_t_prfnpi,prf_npi)
%transpose(carline_unique,carline_t_prfupin,prf_upin)
%transpose(carline_unique,carline_t_prgrpnpi,prgrpnpi)
%transpose(car_unique,car_t_rfrupin,rfr_upin)
%transpose(car_unique,car_t_rfrnpi,rfr_npi)
%transpose(car_unique,car_t_dt,demdx_dt)

data adrd_dxprv_carmrg_2002_&maxyr.;
	merge car_t_dt car_t_rfrupin car_t_rfrnpi carline_t_dt carline_t_hcfa carline_t_prfnpi carline_t_prfupin carline_t_prgrpnpi;
	by bene_id year claim_id;
	if demdx_dt1 ne . then demdx_dt=demdx_dt1;
	else if demdx_dt1=. then demdx_dt=linedx_dt1;
	format demdx_dt demdx_dt: linedx_dt: date9.;
run;


***** Checking to see how well the dates line up from the provider and the diagnosis data set;
proc sort data=adrd_dx_carmrg_2002_&maxyr. out=dx_carmrg;
	by bene_id year claim_id;
run;

data date_test;
	merge adrd_dxprv_carmrg_2002_&maxyr. (in=a rename=(demdx_dt=prvdate))
				dx_carmrg (in=b keep=bene_id year claim_id demdx_dt);
	by bene_id year claim_id;
	format demdx_dt date9.;
	prv=a;
	dx=b;
	if a and b then do;
		if prvdate=demdx_dt then datematch=1;
		else datematch=0;
	end;
run;

proc freq data=date_test;
	table prv*dx datematch;
run;
* Only a very few don't match <.0001%;

options obs=100;
proc print data=date_test;
	where datematch=0;
	var bene_id year claim_id demdx_dt prvdate demdx_dt: linedx_dt:;
run;
options obs=max;

***** Merge and take date from diagnosis;
data adrd_dxprv_carmrg_final_2002_&maxyr.;
	merge adrd_dxprv_carmrg_2002_&maxyr. (in=a)
	dx_carmrg (in=b keep=bene_id year claim_id demdx_dt rename=(demdx_dt=dx_dt));
	by bene_id year claim_id;
	if a;
	if demdx_dt ne dx_dt then demdx_dt=dx_dt;
	format demdx_dt date9.;
	keep bene_id year claim_id demdx_dt hcfaspcl: prf_npi: prf_upin: rfr_upin: rfr_npi: prgrpnpi:;
run;

proc contents data=adrd_dxprv_carmrg_final_2002_&maxyr.; run;

options obs=100;
proc print data=adrd_dxprv_carmrg_final_2002_&maxyr.; run;
