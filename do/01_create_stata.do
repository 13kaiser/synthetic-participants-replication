********************************************************************************
* 01_create_stata.do
*
* Imports the Excel input files and saves them in Stata format.
*
* Input:
*   data/real    respondent profile files (.xlsx)
*   data/synth   response files, human and synthetic (.xlsx)
*
* Output:
*   One .dta file per Excel file, saved in the same folder.
*
* Run from 00_master.do, which sets $ROOT.
********************************************************************************


*------------------------------------------------------------------------------
* 1. Respondent profile files
*------------------------------------------------------------------------------

clear

cd "$ROOT/data/real"


* Germany, T1

import excel "T1_Germany_Low_Parsimony_Input", firstrow
drop trust_inst_0
save "T1_Germany_Low_Parsimony_Input.dta", replace

clear


* United States, T1

import excel "T1_US_Low_Parsimony_Input", firstrow
drop trust_inst_0
save "T1_US_Low_Parsimony_Input.dta", replace

clear


* Egypt, T2

import excel "T2_Egypt_Low_Parsimony_Inputfile", firstrow
drop trust_inst_0
save "T2_Egypt_Low_Parsimony_Inputfile.dta", replace

clear


* Germany, T2

import excel "T2_German_Low_Parsimony_Inputfile", firstrow
drop trust_inst_0

save "T2_German_Low_Parsimony_Inputfile.dta", replace

clear


* United States, T2

import excel "T2_US_Low_Parsimony_Input", firstrow
drop trust_inst_0
save "T2_US_Low_Parsimony_Input.dta", replace


*------------------------------------------------------------------------------
* 2. Response files (every .xlsx in data/synth)
*------------------------------------------------------------------------------
clear

cd "$ROOT/data/synth"

local files : dir "." files "*.xlsx"

foreach file of local files {

    import excel `"`file'"', firstrow clear

    local statafile : subinstr local file ".xlsx" ".dta", all

    save `"`statafile'"', replace
}


********************************************************************************
* End of 01_create_stata.do
********************************************************************************
