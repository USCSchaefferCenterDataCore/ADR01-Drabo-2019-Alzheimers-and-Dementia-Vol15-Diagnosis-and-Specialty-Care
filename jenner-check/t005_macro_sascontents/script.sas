/* Caller for harmonize_ptabd_claims/sascontents.mac, copied verbatim below the marker.
   Adapted for Jenner: the macro is used throughout the pipeline (e.g. clmids.sas,
   bsfall_allyrs.sas) as %sascontents(clmid&year, lib=benestat, domeans=Y,
   contdir=&contentsdir) against beneficiary-status extracts built from restricted CMS
   claims. Here it's called the same way against a small mock beneficiary-status dataset
   built inline (bene_id + the enrollment-type flags the real clmid&year files carry), with
   contdir redirected to "./" (a relative, writable path) instead of the pipeline's
   restricted-project doc directory. */

options compress=yes nocenter ls=125 ps=50 mprint;

/* mock benestat.clmid2008: bene-level claim-type presence flags, as built by clmids.sas */
data benestat_mock;
	length bene_id $10;
	input bene_id $ inip insnf inmed inop inhha inhos incar indme;
	datalines;
SYN00001 1 0 1 1 0 0 1 1
SYN00002 0 0 1 0 0 0 1 0
SYN00003 1 1 1 1 1 0 1 1
SYN00004 0 0 1 1 0 0 1 0
SYN00005 1 0 1 0 0 1 1 0
SYN00006 0 0 1 1 0 0 1 1
SYN00007 1 0 1 1 1 0 1 0
SYN00008 0 0 1 0 0 0 1 0
;
run;

/* ==== harmonize_ptabd_claims/sascontents.mac (verbatim) ==== */
%macro sascontents(fn,lib=work,contdir=,opt=position,domeans=N);
   proc printto print="&contdir.&fn..contents.txt" new;
   proc contents data=&lib..&fn &opt;
   run;
   %if %upcase(&domeans)=Y %then %do;
       proc means data=&lib..&fn;
       run;
   %end;
   proc printto;
   run;
%mend;
/* ==== end sascontents.mac ==== */

%sascontents(benestat_mock, lib=work, domeans=Y, contdir=./)

/* show what the macro wrote, since PROC PRINTTO redirected PROC CONTENTS/MEANS to disk */
data _null_;
	infile "./benestat_mock.contents.txt" lrecl=200;
	input;
	put _infile_;
run;
