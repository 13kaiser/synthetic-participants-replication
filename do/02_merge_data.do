********************************************************************************
* 02_merge_data.do
*
* Sections 1-5 merge the respondent profile files with the human responses.
* Sections 6-10 add the synthetic responses (Claude, GPT, Mistral; high,
* medium and low parsimony) and save one wide file per country and timepoint
* in data/out.
*
* Merge key: respondent ID (named ID, id or ResponseId, depending on the file).
*
* Run from 00_master.do, which sets $ROOT.
********************************************************************************


*------------------------------------------------------------------------------
* 1. Germany, T1: profiles and human responses
*------------------------------------------------------------------------------

clear

cd "$ROOT/data/real"

use "T1_Germany_Low_Parsimony_Input.dta", clear

merge 1:1 ID using ///
    "$ROOT/data/synth/GER_T1_Human Kopie.dta"
tab _merge
save "T1_Germany_Merged.dta", replace


*------------------------------------------------------------------------------
* 2. United States, T1: profiles and human responses
*
* No merge needed: the US T1 profile file already contains the human responses.
*------------------------------------------------------------------------------


clear

cd "$ROOT/data/real"

use "T1_US_Low_Parsimony_Input.dta", clear

save "T1_US_Merged.dta", replace


*------------------------------------------------------------------------------
* 3. Egypt, T2: profiles and human responses
*------------------------------------------------------------------------------

clear

cd "$ROOT/data/real"

use "T2_Egypt_Low_Parsimony_Inputfile.dta", clear
drop N*
rename ID ResponseId
drop if missing(ResponseId)
merge 1:1 ResponseId using ///
    "$ROOT/data/synth/EGY_T2_Human Kopie.dta"
tab _merge
rename ResponseId ID
save "T2_Egypt_Merged.dta", replace


*------------------------------------------------------------------------------
* 4. Germany, T2: profiles and human responses
*------------------------------------------------------------------------------

clear

cd "$ROOT/data/real"

use "T2_German_Low_Parsimony_Inputfile.dta", clear
drop N*
rename ID ResponseId
drop if missing(ResponseId)
merge 1:1 ResponseId using ///
    "$ROOT/data/synth/GER_T2_Human Kopie.dta"
tab _merge
save "T2_Germany_Merged.dta", replace


*------------------------------------------------------------------------------
* 5. United States, T2: profiles and human responses
*------------------------------------------------------------------------------

clear


cd "$ROOT/data/synth"
use "US_T2_Human Kopie.dta"
drop if missing(ResponseId)
save "US_T2_Human Kopie_1.dta", replace
cd "$ROOT/data/real"
use "T2_US_Low_Parsimony_Input.dta", clear
drop N*
rename ID ResponseId
drop if missing(ResponseId)


merge 1:1 ResponseId using ///
    "$ROOT/data/synth/US_T2_Human Kopie_1.dta"
tab _merge
save "T2_US_Merged.dta", replace



*------------------------------------------------------------------------------
* 6. Germany, T1: add synthetic responses
*------------------------------------------------------------------------------


clear
use "$ROOT/data/synth/ger_t1_mistral_lp kopie"
drop if missing(ID)
save "$ROOT/data/synth/ger_t1_mistral_lp kopie_1", replace
cd "$ROOT/data/real"

use "T1_Germany_Merged.dta"
drop _merge
rename ID id
rename N0 N2
rename M N12
forvalues i=1(1)15 {
	rename N`i' N`i'_human
}

merge 1:1 id using ///
    "$ROOT/data/synth/ger_t1_claude_hp kopie.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_claude_hp
}
drop _merge
rename id ID
merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t1_claude_lp kopie.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_claude_lp
}
drop _merge
merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t1_claude_mp kopie.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_claude_mp
}

rename  ID id
drop _merge
merge 1:1 id using ///
    "$ROOT/data/synth/ger_t1_gpt_hp kopie.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_gpt_hp
}
drop _merge
rename   id ID
merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t1_gpt_lp kopie.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_gpt_lp
}

drop _merge
merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t1_gpt_mp kopie.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_gpt_mp
}

drop _merge
rename    ID id
merge 1:1 id using ///
    "$ROOT/data/synth/ger_t1_mistral_hp kopie.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_mistral_hp
}


drop _merge
rename    id ID 
merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t1_mistral_lp kopie_1.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_mistral_lp
}

drop _merge
merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t1_mistral_mp kopie.dta"
forvalues i=1(1)15 {
	rename N`i' N`i'_mistral_mp
}

save "$ROOT/data/out/Germany_T1", replace


*------------------------------------------------------------------------------
* 7. Germany, T2: add synthetic responses
*------------------------------------------------------------------------------

clear
cd "$ROOT/data/real"

use "T2_Germany_Merged.dta"
drop _merge

forvalues i=1(1)20 {
	rename N`i' N`i'_human
}

rename ResponseId ID

merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t2_claude_hp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_claude_hp
}

drop _merge

merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t2_claude_lp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_claude_lp
}

drop _merge

merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t2_claude_mp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_claude_mp
}

drop _merge

merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t2_gpt_hp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_hp
}

drop _merge

preserve 

use "$ROOT/data/synth/ger_t2_gpt_lp kopie.dta", clear
drop if [_n]>300

save "$ROOT/data/synth/ger_t2_gpt_lp kopie_m.dta", replace

restore 

merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t2_gpt_lp kopie_m.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_lp
}

drop _merge



merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t2_gpt_mp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_mp
}

drop _merge
rename ID id

merge 1:1 id using ///
    "$ROOT/data/synth/ger_t2_mistral_hp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_hp
}

drop _merge
rename id ID

merge 1:1 ID using ///
    "$ROOT/data/synth/ger_t2_mistral_lp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_lp
}

drop _merge
rename ID id

merge 1:1 id using ///
    "$ROOT/data/synth/ger_t2_mistral_mp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_mp
}

save "$ROOT/data/out/Germany_T2", replace


*------------------------------------------------------------------------------
* 8. United States, T1: add synthetic responses
*------------------------------------------------------------------------------


clear
cd "$ROOT/data/real"

use "T1_US_Merged.dta"
rename ID id
forvalues i=1(1)15 {
	rename N`i' N`i'_human
}

merge 1:1 id using ///
    "$ROOT/data/synth/us_t1_claude_hp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_claude_hp
}

drop _merge
rename id ID

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t1_claude_lp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_claude_lp
}

drop _merge

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t1_claude_mp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_claude_mp
}

rename ID id
drop _merge

merge 1:1 id using ///
    "$ROOT/data/synth/us_t1_gpt_hp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_gpt_hp
}

drop _merge
rename id ID

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t1_gpt_lp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_gpt_lp
}

drop _merge

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t1_gpt_mp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_gpt_mp
}

drop _merge
rename ID id

merge 1:1 id using ///
    "$ROOT/data/synth/us_t1_mistral_hp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_mistral_hp
}

drop _merge

merge 1:1 id using ///
    "$ROOT/data/synth/us_t1_mistral_lp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_mistral_lp
}


drop _merge

merge 1:1 id using ///
    "$ROOT/data/synth/us_t1_mistral_mp kopie.dta"

forvalues i=1(1)15 {
	rename N`i' N`i'_mistral_mp
}

save "$ROOT/data/out/US_T1", replace


*------------------------------------------------------------------------------
* 9. United States, T2: add synthetic responses
*------------------------------------------------------------------------------


clear 
cd "$ROOT/data/synth"
use "us_t2_claude_hp kopie"
drop if missing(ID)
save  "us_t2_claude_hp kopie_1", replace
clear
cd "$ROOT/data/real"


use "T2_US_Merged.dta"
drop _merge

forvalues i=1(1)20 {
	rename N`i' N`i'_human
}

rename ResponseId ID


* Claude HP responses exist for only part of the US T2 sample. Synthetic rows
* without a matching respondent are dropped.
merge 1:1 ID using ///
    "$ROOT/data/synth/us_t2_claude_hp kopie_1.dta"

forvalues i=1(1)20 {
	rename N`i' N`i'_claude_hp
}

drop if _merge==2
drop _merge


merge 1:1 ID using ///
    "$ROOT/data/synth/us_t2_claude_lp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_claude_lp
}

drop _merge

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t2_claude_mp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_claude_mp
}

drop _merge

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t2_gpt_hp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_hp
}

drop _merge

preserve
use "$ROOT/data/synth/us_t2_gpt_lp kopie.dta", clear

drop if [_n]>300
save "$ROOT/data/synth/us_t2_gpt_lp kopie_m.dta", replace
restore

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t2_gpt_lp kopie_m.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_lp
}

drop _merge

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t2_gpt_mp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_mp
}

drop _merge
rename ID id

merge 1:1 id using ///
    "$ROOT/data/synth/us_t2_mistral_hp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_hp
}

drop _merge
rename id ID

merge 1:1 ID using ///
    "$ROOT/data/synth/us_t2_mistral_lp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_lp
}

drop _merge
rename ID id

preserve
use "$ROOT/data/synth/us_t2_mistral_mp kopie.dta", clear
drop if [_n]>300
save "$ROOT/data/synth/us_t2_mistral_mp kopie_1.dta", replace

restore 
merge 1:1 id using ///
    "$ROOT/data/synth/us_t2_mistral_mp kopie_1.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_mp
}

save "$ROOT/data/out/US_T2", replace


*------------------------------------------------------------------------------
* 10. Egypt, T2: add synthetic responses
*------------------------------------------------------------------------------



clear
cd "$ROOT/data/real"


use "T2_Egypt_Merged.dta"
drop _merge

forvalues i=1(1)20 {
	rename N`i' N`i'_human
}


merge 1:1 ID using ///
    "$ROOT/data/synth/egy_t2_claude_hp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_claude_hp
}

drop _merge


merge 1:1 ID using ///
    "$ROOT/data/synth/egy_t2_claude_lp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_claude_lp
}

drop _merge


merge 1:1 ID using ///
    "$ROOT/data/synth/egy_t2_claude_mp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_claude_mp
}

drop _merge


merge 1:1 ID using ///
    "$ROOT/data/synth/egy_t2_gpt_hp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_hp
}

drop _merge


merge 1:1 ID using ///
    "$ROOT/data/synth/egy_t2_gpt_lp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_lp
}

drop _merge


merge 1:1 ID using ///
    "$ROOT/data/synth/egy_t2_gpt_mp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_gpt_mp
}

drop _merge
rename ID id


merge 1:1 id using ///
    "$ROOT/data/synth/egy_t2_mistral_hp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_hp
}

drop _merge
rename id ID


merge 1:1 ID using ///
    "$ROOT/data/synth/egy_t2_mistral_lp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_lp
}

drop _merge
rename ID id


merge 1:1 id using ///
    "$ROOT/data/synth/egy_t2_mistral_mp kopie.dta"

forvalues i=1(1)21 {
	rename N`i' N`i'_mistral_mp
}

save "$ROOT/data/out/Egypt_T2", replace
