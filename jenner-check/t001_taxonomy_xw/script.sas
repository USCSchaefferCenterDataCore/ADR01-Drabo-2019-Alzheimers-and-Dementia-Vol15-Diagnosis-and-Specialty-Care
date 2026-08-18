/*********************************************************************************************/
title1 'Initial AD Diagnosis and Time to Follow Up';

* Author: PF;
* Purpose: Read In Medicare Provider/Supplier to Healthcare Provider Taxonomy;
* Adapted for Jenner: the original reads
*   /disk/agedisk3/medicare.work/goldman-DUA51866/ferido-dua51866/AD/data/replication/taxonomy_xw_2017_12_20.csv
*   (downloaded from https://data.cms.gov/Medicare-Enrollment/CROSSWALK-MEDICARE-PROVIDER-SUPPLIER-to-HEALTHCARE/j75i-rw8y)
*   which is a restricted-project working copy of a *public* CMS crosswalk. Here the same
*   four columns are populated inline with a handful of real CMS Medicare specialty codes
*   (13=Neurology/Neuropsychiatry, 26=Nephrology, 27=Diagnostic Radiology, 38=Geriatric
*   Medicine, 86=Neuropsychiatry) mapped to their published NUCC taxonomy codes, so the
*   read/format/contents logic is exercised unchanged;
* Output: proj.taxonomy_xw_2017;

options compress=yes nocenter ls=150 ps=200 errors=5 errorcheck=strict mprint merror
	mergenoby=warn varlenchk=error dkricond=error dkrocond=error msglevel=i;
/*********************************************************************************************/

libname proj (work);

data proj.taxonomy_xw_2017;
	infile datalines dsd dlm=',' lrecl=200 missover firstobs=1;
	informat
		hcfaspcl $12.
		hcfaspcl_desc $75.
		taxonomy_code $10.
		taxonomy_desc $150.;
	format
		hcfaspcl $12.
		hcfaspcl_desc $75.
		taxonomy_code $10.
		taxonomy_desc $150.;
	input
		hcfaspcl $
		hcfaspcl_desc $
		taxonomy_code $
		taxonomy_desc $;
	label
		hcfaspcl="Medicare Specialty Code"
		hcfaspcl_desc="Medicare Provider/Supplier Type Description"
		taxonomy_code="Provider Taxonomy Code"
		taxonomy_desc="Provider Taxonomy Description";
	datalines;
13,Neurology / Neuropsychiatry,2084N0400X,Neurology
26,Nephrology,207RN0300X,Nephrology
27,Diagnostic Radiology,2085R0202X,Diagnostic Radiology
38,Geriatric Medicine,207RG0300X,Geriatric Medicine
86,Neuropsychiatry,2084P0301X,Neuropsychiatry
;
run;

proc contents data=proj.taxonomy_xw_2017; run;

proc print data=proj.taxonomy_xw_2017 label; run;
