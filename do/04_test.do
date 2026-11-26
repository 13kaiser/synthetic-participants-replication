********************************************************************************
* 04_test.do
*
* Consistency checks for the data pipeline (01-03): observation counts, means
* and a few regressions are compared between the source files, the merged
* files and final_wide / final_long.
*
* The script stops at the first failed check. The log is written to
* data/out/04_test.log.
*
* Run from 00_master.do, which sets $ROOT.
********************************************************************************

clear all
set more off

*------------------------------------------------------------------------------
* 0. Paths and log
*------------------------------------------------------------------------------

global REAL  "$ROOT/data/real"
global SYNTH "$ROOT/data/synth"
global OUT   "$ROOT/data/out"

cd "$OUT"

capture log close
log using "04_test.log", text replace

display as text "=============================================================="
display as text "04_test.do: PIPELINE SMOKE TESTS"
display as text "=============================================================="


********************************************************************************
* 1. MERGE INTEGRITY
********************************************************************************

display as text _newline "1. Testing merge integrity..."

use "$REAL/T1_Germany_Merged.dta", clear
assert _merge == 3
display as result "PASS: Germany T1 human merge"

use "$REAL/T2_Germany_Merged.dta", clear
assert _merge == 3
display as result "PASS: Germany T2 human merge"

use "$REAL/T2_US_Merged.dta", clear
assert _merge == 3
display as result "PASS: US T2 human merge"

use "$REAL/T2_Egypt_Merged.dta", clear
assert _merge == 3
display as result "PASS: Egypt T2 human merge"

use "$OUT/Germany_T1.dta", clear
assert _merge == 3
display as result "PASS: Germany T1 final synthetic merge"

use "$OUT/Germany_T2.dta", clear
assert _merge == 3
display as result "PASS: Germany T2 final synthetic merge"

use "$OUT/US_T1.dta", clear
assert _merge == 3
display as result "PASS: US T1 final synthetic merge"

use "$OUT/US_T2.dta", clear
use "$OUT/US_T2.dta", clear

* No synthetic-only observations are allowed
assert _merge != 2

* Expected structure: 300 matched + 5 human-only
count if _merge == 3
assert r(N) == 300

count if _merge == 1
assert r(N) == 5

count
assert r(N) == 305

display as result "PASS: US T2 Mistral MP merge (300 matched, 5 human-only)"

use "$OUT/Egypt_T2.dta", clear
assert _merge == 3
display as result "PASS: Egypt T2 final synthetic merge"


********************************************************************************
* 2. OBSERVATION COUNTS ACROSS 03_COMBINE_DATA.DO
********************************************************************************

display as text _newline "2. Testing observation counts..."

use "$OUT/Germany_T1_aux.dta", clear
count
scalar N_GER_T1 = r(N)

use "$OUT/Germany_T2_aux.dta", clear
count
scalar N_GER_T2 = r(N)

use "$OUT/US_T1_aux.dta", clear
count
scalar N_US_T1 = r(N)

use "$OUT/US_T2_aux.dta", clear
count
scalar N_US_T2 = r(N)

use "$OUT/Egypt_T2_aux.dta", clear
count
scalar N_EGY_T2 = r(N)

use "$OUT/Germany_combined.dta", clear
count
assert r(N) == scalar(N_GER_T1) + scalar(N_GER_T2)
display as result "PASS: Germany append count"

use "$OUT/US_combined.dta", clear
count
assert r(N) == scalar(N_US_T1) + scalar(N_US_T2)
display as result "PASS: US append count"

use "$OUT/final_wide.dta", clear
count
assert r(N) == scalar(N_GER_T1) + scalar(N_GER_T2) + ///
               scalar(N_US_T1)  + scalar(N_US_T2)  + ///
               scalar(N_EGY_T2)

isid ID

count if country == 1 & time == 1
assert r(N) == scalar(N_GER_T1)

count if country == 1 & time == 2
assert r(N) == scalar(N_GER_T2)

count if country == 2 & time == 1
assert r(N) == scalar(N_US_T1)

count if country == 2 & time == 2
assert r(N) == scalar(N_US_T2)

count if country == 3 & time == 2
assert r(N) == scalar(N_EGY_T2)

count if country == 3 & time == 1
assert r(N) == 0

display as result "PASS: final_wide observation counts and unique IDs"


********************************************************************************
* 3. SOURCE SYNTHETIC DATA -> 02 MERGED DATA -> FINAL LONG DATA
********************************************************************************

display as text _newline "3. Testing synthetic-response means across stages..."

* Germany T2: GPT LP, N1
use "$SYNTH/ger_t2_gpt_lp kopie.dta", clear
summarize N1, meanonly
scalar GER_GPTLP_N1_N    = r(N)
scalar GER_GPTLP_N1_MEAN = r(mean)

use "$OUT/Germany_T2.dta", clear
summarize N1_gpt_lp, meanonly
assert r(N) == scalar(GER_GPTLP_N1_N)
if abs(r(mean) - scalar(GER_GPTLP_N1_MEAN)) > 1e-10 {
    display as error "FAIL: Germany T2 GPT LP N1 differs between source and merged data"
    exit 459
}

use "$OUT/final_long.dta", clear
summarize response if country == 1 & time == 2 & model == 2 & pars == 3 & nudge == 1, meanonly
assert r(N) == scalar(GER_GPTLP_N1_N)
if abs(r(mean) - scalar(GER_GPTLP_N1_MEAN)) > 1e-10 {
    display as error "FAIL: Germany T2 GPT LP N1 differs in final_long"
    exit 459
}
display as result "PASS: Germany T2 GPT LP N1"

* US T2: Mistral MP, N5
use "$SYNTH/us_t2_mistral_mp kopie.dta", clear
summarize N5, meanonly
scalar US_MISMP_N5_N    = r(N)
scalar US_MISMP_N5_MEAN = r(mean)

use "$OUT/US_T2.dta", clear
summarize N5_mistral_mp, meanonly
assert r(N) == scalar(US_MISMP_N5_N)
if abs(r(mean) - scalar(US_MISMP_N5_MEAN)) > 1e-10 {
    display as error "FAIL: US T2 Mistral MP N5 differs between source and merged data"
    exit 459
}

use "$OUT/final_long.dta", clear
summarize response if country == 2 & time == 2 & model == 3 & pars == 2 & nudge == 5, meanonly
assert r(N) == scalar(US_MISMP_N5_N)
if abs(r(mean) - scalar(US_MISMP_N5_MEAN)) > 1e-10 {
    display as error "FAIL: US T2 Mistral MP N5 differs in final_long"
    exit 459
}
display as result "PASS: US T2 Mistral MP N5"

* Egypt T2: Claude HP, N10
use "$SYNTH/egy_t2_claude_hp kopie.dta", clear
summarize N10, meanonly
scalar EGY_CLAHP_N10_N    = r(N)
scalar EGY_CLAHP_N10_MEAN = r(mean)

use "$OUT/Egypt_T2.dta", clear
summarize N10_claude_hp, meanonly
assert r(N) == scalar(EGY_CLAHP_N10_N)
if abs(r(mean) - scalar(EGY_CLAHP_N10_MEAN)) > 1e-10 {
    display as error "FAIL: Egypt T2 Claude HP N10 differs between source and merged data"
    exit 459
}

use "$OUT/final_long.dta", clear
summarize response if country == 3 & time == 2 & model == 1 & pars == 1 & nudge == 10, meanonly
assert r(N) == scalar(EGY_CLAHP_N10_N)
if abs(r(mean) - scalar(EGY_CLAHP_N10_MEAN)) > 1e-10 {
    display as error "FAIL: Egypt T2 Claude HP N10 differs in final_long"
    exit 459
}
display as result "PASS: Egypt T2 Claude HP N10"


********************************************************************************
* 4. HUMAN-RESPONSE CHECKS
********************************************************************************

display as text _newline "4. Testing human responses..."

* US T1: verify Approve/Disapprove -> 1/0 recoding
use "$REAL/T1_US_Low_Parsimony_Input.dta", clear

gen byte N1_test = .
replace N1_test = 1 if N1 == "Approve"
replace N1_test = 0 if N1 == "Disapprove"

summarize N1_test, meanonly
scalar US_T1_H_N1_N    = r(N)
scalar US_T1_H_N1_MEAN = r(mean)

use "$OUT/final_long.dta", clear
summarize response if country == 2 & time == 1 & model == 0 & nudge == 1, meanonly
assert r(N) == scalar(US_T1_H_N1_N)
if abs(r(mean) - scalar(US_T1_H_N1_MEAN)) > 1e-10 {
    display as error "FAIL: US T1 human N1 recoding differs in final_long"
    exit 459
}
display as result "PASS: US T1 human Approve/Disapprove recoding"

* Germany T2 human N1: source -> merged -> final_long
use "$SYNTH/GER_T2_Human Kopie.dta", clear
summarize N1, meanonly
scalar GER_T2_H_N1_N    = r(N)
scalar GER_T2_H_N1_MEAN = r(mean)

use "$OUT/Germany_T2.dta", clear
summarize N1_human, meanonly
assert r(N) == scalar(GER_T2_H_N1_N)
if abs(r(mean) - scalar(GER_T2_H_N1_MEAN)) > 1e-10 {
    display as error "FAIL: Germany T2 human N1 differs in merged data"
    exit 459
}

use "$OUT/final_long.dta", clear
summarize response if country == 1 & time == 2 & model == 0 & nudge == 1, meanonly
assert r(N) == scalar(GER_T2_H_N1_N)
if abs(r(mean) - scalar(GER_T2_H_N1_MEAN)) > 1e-10 {
    display as error "FAIL: Germany T2 human N1 differs in final_long"
    exit 459
}
display as result "PASS: Germany T2 human N1"


********************************************************************************
* 5. COVARIATE HARMONISATION CHECKS
********************************************************************************

display as text _newline "5. Testing covariate harmonisation..."

* Germany T2 markets: original input -> final_wide
use "$REAL/T2_German_Low_Parsimony_Inputfile.dta", clear
drop if missing(ID)
summarize markets, meanonly
scalar GER_T2_MARKETS_N    = r(N)
scalar GER_T2_MARKETS_MEAN = r(mean)

use "$OUT/final_wide.dta", clear
summarize markets if country == 1 & time == 2, meanonly
assert r(N) == scalar(GER_T2_MARKETS_N)
if abs(r(mean) - scalar(GER_T2_MARKETS_MEAN)) > 1e-10 {
    display as error "FAIL: Germany T2 markets differs between original and final_wide"
    exit 459
}
display as result "PASS: Germany T2 markets"

* Germany T1 age grouping: exact age -> six harmonised categories
use "$REAL/T1_Germany_Low_Parsimony_Input.dta", clear

destring age, gen(age_exact_test)

gen byte age_group_test = .
replace age_group_test = 1 if inrange(age_exact_test,18,24)
replace age_group_test = 2 if inrange(age_exact_test,25,34)
replace age_group_test = 3 if inrange(age_exact_test,35,44)
replace age_group_test = 4 if inrange(age_exact_test,45,54)
replace age_group_test = 5 if inrange(age_exact_test,55,64)
replace age_group_test = 6 if age_exact_test >= 65 & age_exact_test < .

forvalues a = 1/6 {
    count if age_group_test == `a'
    scalar AGE_GER_T1_`a' = r(N)
}

use "$OUT/final_wide.dta", clear
forvalues a = 1/6 {
    count if country == 1 & time == 1 & age == `a'
    assert r(N) == scalar(AGE_GER_T1_`a')
}
display as result "PASS: Germany T1 age harmonisation"


********************************************************************************
* 6. REGRESSION EQUIVALENCE: 02 -> FINAL_WIDE -> FINAL_LONG
********************************************************************************

display as text _newline "6. Testing regression equivalence..."

* Germany T2: GPT LP, N1
use "$OUT/Germany_T2.dta", clear
regress N1_gpt_lp markets environment
scalar GER_REG_N      = e(N)
scalar GER_REG_R2     = e(r2)
scalar GER_REG_B0     = _b[_cons]
scalar GER_REG_B_MKT  = _b[markets]
scalar GER_REG_B_ENV  = _b[environment]
scalar GER_REG_SE_MKT = _se[markets]
scalar GER_REG_SE_ENV = _se[environment]

use "$OUT/final_wide.dta", clear
regress N1_gpt_lp markets environment if country == 1 & time == 2
assert e(N) == scalar(GER_REG_N)
if abs(e(r2) - scalar(GER_REG_R2)) > 1e-8 | ///
   abs(_b[_cons] - scalar(GER_REG_B0)) > 1e-8 | ///
   abs(_b[markets] - scalar(GER_REG_B_MKT)) > 1e-8 | ///
   abs(_b[environment] - scalar(GER_REG_B_ENV)) > 1e-8 | ///
   abs(_se[markets] - scalar(GER_REG_SE_MKT)) > 1e-8 | ///
   abs(_se[environment] - scalar(GER_REG_SE_ENV)) > 1e-8 {
    display as error "FAIL: Germany T2 regression differs in final_wide"
    exit 459
}

use "$OUT/final_long.dta", clear
regress response markets environment if ///
    country == 1 & time == 2 & model == 2 & pars == 3 & nudge == 1
assert e(N) == scalar(GER_REG_N)
if abs(e(r2) - scalar(GER_REG_R2)) > 1e-8 | ///
   abs(_b[_cons] - scalar(GER_REG_B0)) > 1e-8 | ///
   abs(_b[markets] - scalar(GER_REG_B_MKT)) > 1e-8 | ///
   abs(_b[environment] - scalar(GER_REG_B_ENV)) > 1e-8 | ///
   abs(_se[markets] - scalar(GER_REG_SE_MKT)) > 1e-8 | ///
   abs(_se[environment] - scalar(GER_REG_SE_ENV)) > 1e-8 {
    display as error "FAIL: Germany T2 regression differs in final_long"
    exit 459
}
display as result "PASS: Germany T2 regression equivalence"

* US T2: Mistral MP, N5
use "$OUT/US_T2.dta", clear
regress N5_mistral_mp markets environment
scalar US_REG_N      = e(N)
scalar US_REG_R2     = e(r2)
scalar US_REG_B0     = _b[_cons]
scalar US_REG_B_MKT  = _b[markets]
scalar US_REG_B_ENV  = _b[environment]
scalar US_REG_SE_MKT = _se[markets]
scalar US_REG_SE_ENV = _se[environment]

use "$OUT/final_wide.dta", clear
regress N5_mistral_mp markets environment if country == 2 & time == 2
assert e(N) == scalar(US_REG_N)
if abs(e(r2) - scalar(US_REG_R2)) > 1e-8 | ///
   abs(_b[_cons] - scalar(US_REG_B0)) > 1e-8 | ///
   abs(_b[markets] - scalar(US_REG_B_MKT)) > 1e-8 | ///
   abs(_b[environment] - scalar(US_REG_B_ENV)) > 1e-8 | ///
   abs(_se[markets] - scalar(US_REG_SE_MKT)) > 1e-8 | ///
   abs(_se[environment] - scalar(US_REG_SE_ENV)) > 1e-8 {
    display as error "FAIL: US T2 regression differs in final_wide"
    exit 459
}

use "$OUT/final_long.dta", clear
regress response markets environment if ///
    country == 2 & time == 2 & model == 3 & pars == 2 & nudge == 5
assert e(N) == scalar(US_REG_N)
if abs(e(r2) - scalar(US_REG_R2)) > 1e-8 | ///
   abs(_b[_cons] - scalar(US_REG_B0)) > 1e-8 | ///
   abs(_b[markets] - scalar(US_REG_B_MKT)) > 1e-8 | ///
   abs(_b[environment] - scalar(US_REG_B_ENV)) > 1e-8 | ///
   abs(_se[markets] - scalar(US_REG_SE_MKT)) > 1e-8 | ///
   abs(_se[environment] - scalar(US_REG_SE_ENV)) > 1e-8 {
    display as error "FAIL: US T2 regression differs in final_long"
    exit 459
}
display as result "PASS: US T2 regression equivalence"

* Egypt T2: Claude HP, N10
use "$OUT/Egypt_T2.dta", clear
regress N10_claude_hp markets environment
scalar EGY_REG_N      = e(N)
scalar EGY_REG_R2     = e(r2)
scalar EGY_REG_B0     = _b[_cons]
scalar EGY_REG_B_MKT  = _b[markets]
scalar EGY_REG_B_ENV  = _b[environment]
scalar EGY_REG_SE_MKT = _se[markets]
scalar EGY_REG_SE_ENV = _se[environment]

use "$OUT/final_wide.dta", clear
regress N10_claude_hp markets environment if country == 3 & time == 2
assert e(N) == scalar(EGY_REG_N)
if abs(e(r2) - scalar(EGY_REG_R2)) > 1e-8 | ///
   abs(_b[_cons] - scalar(EGY_REG_B0)) > 1e-8 | ///
   abs(_b[markets] - scalar(EGY_REG_B_MKT)) > 1e-8 | ///
   abs(_b[environment] - scalar(EGY_REG_B_ENV)) > 1e-8 | ///
   abs(_se[markets] - scalar(EGY_REG_SE_MKT)) > 1e-8 | ///
   abs(_se[environment] - scalar(EGY_REG_SE_ENV)) > 1e-8 {
    display as error "FAIL: Egypt T2 regression differs in final_wide"
    exit 459
}

use "$OUT/final_long.dta", clear
regress response markets environment if ///
    country == 3 & time == 2 & model == 1 & pars == 1 & nudge == 10
assert e(N) == scalar(EGY_REG_N)
if abs(e(r2) - scalar(EGY_REG_R2)) > 1e-8 | ///
   abs(_b[_cons] - scalar(EGY_REG_B0)) > 1e-8 | ///
   abs(_b[markets] - scalar(EGY_REG_B_MKT)) > 1e-8 | ///
   abs(_b[environment] - scalar(EGY_REG_B_ENV)) > 1e-8 | ///
   abs(_se[markets] - scalar(EGY_REG_SE_MKT)) > 1e-8 | ///
   abs(_se[environment] - scalar(EGY_REG_SE_ENV)) > 1e-8 {
    display as error "FAIL: Egypt T2 regression differs in final_long"
    exit 459
}
display as result "PASS: Egypt T2 regression equivalence"


********************************************************************************
* 7. WIDE -> LONG RESHAPE CHECK
********************************************************************************

display as text _newline "7. Testing wide-to-long reshape..."

* Every non-missing N* value in final_wide should become exactly one row
* in final_long.
use "$OUT/final_wide.dta", clear

ds N*
local Nvars `r(varlist)'

egen long __n_nonmissing = rownonmiss(`Nvars')
egen double __expected_long = total(__n_nonmissing)
scalar EXPECTED_LONG_N = __expected_long[1]

use "$OUT/final_long.dta", clear
count
assert r(N) == scalar(EXPECTED_LONG_N)
display as result "PASS: total long-format row count"

* Each ID x nudge x model x parsimony combination should be unique.
isid ID nudge model pars, missok
display as result "PASS: long-format observation key is unique"

* Spot check 1: Germany T1 human N1
use "$OUT/final_wide.dta", clear
summarize N1_human if country == 1 & time == 1, meanonly
scalar WIDE_1_N = r(N)
scalar WIDE_1_M = r(mean)

use "$OUT/final_long.dta", clear
summarize response if country == 1 & time == 1 & model == 0 & nudge == 1, meanonly
assert r(N) == scalar(WIDE_1_N)
if abs(r(mean) - scalar(WIDE_1_M)) > 1e-10 {
    display as error "FAIL: final_wide vs final_long: Germany T1 human N1"
    exit 459
}

* Spot check 2: Germany T1 GPT LP N7
use "$OUT/final_wide.dta", clear
summarize N7_gpt_lp if country == 1 & time == 1, meanonly
scalar WIDE_2_N = r(N)
scalar WIDE_2_M = r(mean)

use "$OUT/final_long.dta", clear
summarize response if country == 1 & time == 1 & model == 2 & pars == 3 & nudge == 7, meanonly
assert r(N) == scalar(WIDE_2_N)
if abs(r(mean) - scalar(WIDE_2_M)) > 1e-10 {
    display as error "FAIL: final_wide vs final_long: Germany T1 GPT LP N7"
    exit 459
}

* Spot check 3: US T2 Mistral LP N20
use "$OUT/final_wide.dta", clear
summarize N20_mistral_lp if country == 2 & time == 2, meanonly
scalar WIDE_3_N = r(N)
scalar WIDE_3_M = r(mean)

use "$OUT/final_long.dta", clear
summarize response if country == 2 & time == 2 & model == 3 & pars == 3 & nudge == 20, meanonly
assert r(N) == scalar(WIDE_3_N)
if abs(r(mean) - scalar(WIDE_3_M)) > 1e-10 {
    display as error "FAIL: final_wide vs final_long: US T2 Mistral LP N20"
    exit 459
}

* Spot check 4: Egypt T2 GPT MP N15
use "$OUT/final_wide.dta", clear
summarize N15_gpt_mp if country == 3 & time == 2, meanonly
scalar WIDE_4_N = r(N)
scalar WIDE_4_M = r(mean)

use "$OUT/final_long.dta", clear
summarize response if country == 3 & time == 2 & model == 2 & pars == 2 & nudge == 15, meanonly
assert r(N) == scalar(WIDE_4_N)
if abs(r(mean) - scalar(WIDE_4_M)) > 1e-10 {
    display as error "FAIL: final_wide vs final_long: Egypt T2 GPT MP N15"
    exit 459
}

display as result "PASS: wide-to-long response spot checks"


********************************************************************************
* 8. STRUCTURAL MISSINGNESS AND CODING CHECKS
********************************************************************************

display as text _newline "8. Testing structural missingness and coding..."

use "$OUT/final_long.dta", clear

* Egypt exists only at T2
count if country == 3 & time == 1
assert r(N) == 0

* US T2 Claude HP: available for part of the sample only (see 02_merge_data.do)
use "$OUT/US_T2.dta", clear
egen __nm = rownonmiss(N*_claude_hp), strok
quietly summarize __nm
scalar EXP_US_T2_CLHP = r(sum)

* US T1 Mistral LP: included in 02_merge_data.do
use "$OUT/US_T1.dta", clear
egen __nm = rownonmiss(N*_mistral_lp), strok
quietly summarize __nm
scalar EXP_US_T1_MISLP = r(sum)

use "$OUT/final_long.dta", clear

count if country == 2 & time == 2 & model == 1 & pars == 1
assert r(N) == scalar(EXP_US_T2_CLHP) & r(N) > 0

count if country == 2 & time == 1 & model == 3 & pars == 3
assert r(N) == scalar(EXP_US_T1_MISLP) & r(N) > 0

* Human observations have no prompt-parsimony category
assert missing(pars) if model == 0

* Synthetic observations must have a prompt-parsimony category
assert !missing(pars) if model > 0

* N16-N20 were collected only at T2
count if time == 1 & inrange(nudge,16,20)
assert r(N) == 0

* N21 is not a human-response item
count if model == 0 & nudge == 21
assert r(N) == 0

* N1-N20 should be binary. N21 is excluded intentionally because some source
* files contain 0/1/2 coding there.
assert inlist(response,0,1) if nudge <= 20

display as result "PASS: structural missingness and response coding"


********************************************************************************
* 9. GROUP_ID CHECK FOR CLUSTERED STANDARD ERRORS
********************************************************************************

display as text _newline "9. Testing group_id..."

use "$OUT/final_long.dta", clear

assert !missing(group_id)

* Every row belonging to one original profile must have the same group_id.
bysort ID: assert group_id == group_id[1]

* Every group_id must map back to exactly one string ID.
bysort group_id: assert ID == ID[1]

* Number of groups in final_long must equal number of IDs in final_wide.
egen byte __tag = tag(ID)
count if __tag
scalar N_GROUPS_LONG = r(N)

use "$OUT/final_wide.dta", clear
count
assert r(N) == scalar(N_GROUPS_LONG)

display as result "PASS: group_id maps one-to-one to original respondent/profile ID"


********************************************************************************
* 10. FINAL SUMMARY
********************************************************************************

display as text _newline "=============================================================="
display as result "ALL PIPELINE SMOKE TESTS PASSED"
display as text "=============================================================="

display as text "Verified:"
display as text "  - merge integrity"
display as text "  - country/time observation counts"
display as text "  - source-to-final synthetic response means"
display as text "  - human response recoding"
display as text "  - covariate harmonisation"
display as text "  - regression equivalence"
display as text "  - wide-to-long reshape integrity"
display as text "  - structural missing conditions"
display as text "  - group_id integrity"

log close

********************************************************************************
* End of 04_test.do
********************************************************************************
