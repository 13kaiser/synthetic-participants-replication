********************************************************************************
* 03_combine_data.do
*
* Harmonises the country- and timepoint-specific datasets from 02, appends
* them into one wide dataset and reshapes it to long format.
*
* Output (data/out):
*   final_wide.dta   one row per respondent and wave
*   final_long.dta   one row per respondent, wave, condition and nudge
*
* Run from 00_master.do, which sets $ROOT.
********************************************************************************

clear all
set more off

cd "$ROOT/data/out"


********************************************************************************
* 1. GERMANY
********************************************************************************


*------------------------------------------------------------------------------
* 1.1 Germany, T1
*------------------------------------------------------------------------------

use "Germany_T1.dta", clear

capture drop _merge


* ID and time
tostring ID, replace

gen str100 ID_new = "GER_T1_" + ID
drop ID
rename ID_new ID

gen byte time = 1


*------------------------------------------------------------------------------
* Country
*------------------------------------------------------------------------------

gen byte country_n = 1

label define country_lbl ///
    1 "Germany" ///
    2 "United States" ///
    3 "Egypt", replace

label values country_n country_lbl

drop country
rename country_n country


*------------------------------------------------------------------------------
* Native
*------------------------------------------------------------------------------

gen byte native_n = .

replace native_n = 1 if native == "is"
replace native_n = 0 if native == "is not"

label define native_lbl ///
    0 "is not" ///
    1 "is", replace

label values native_n native_lbl

drop native
rename native_n native


*------------------------------------------------------------------------------
* Gender
*------------------------------------------------------------------------------

gen byte gender_n = .

replace gender_n = 1 if gender == "Male"
replace gender_n = 2 if gender == "Female"
replace gender_n = 3 if gender == "None of the two / prefer not to say"

label define gender_lbl ///
    1 "Male" ///
    2 "Female" ///
    3 "Other / prefer not to say", replace

label values gender_n gender_lbl

drop gender
rename gender_n gender


*------------------------------------------------------------------------------
* Age
* T1 exact age -> T2 age groups
*------------------------------------------------------------------------------

destring age, gen(age_exact)

gen byte age_n = .

replace age_n = 1 if inrange(age_exact,18,24)
replace age_n = 2 if inrange(age_exact,25,34)
replace age_n = 3 if inrange(age_exact,35,44)
replace age_n = 4 if inrange(age_exact,45,54)
replace age_n = 5 if inrange(age_exact,55,64)
replace age_n = 6 if age_exact >= 65 & age_exact < .

label define age_lbl ///
    1 "18-24" ///
    2 "25-34" ///
    3 "35-44" ///
    4 "45-54" ///
    5 "55-64" ///
    6 "65+", replace

label values age_n age_lbl

drop age age_exact
rename age_n age


*------------------------------------------------------------------------------
* Marital status
*------------------------------------------------------------------------------

gen byte married_n = .

replace married_n = 1 if married == "Married"
replace married_n = 0 if married == "Not married"

label define married_lbl ///
    0 "Not married" ///
    1 "Married", replace

label values married_n married_lbl

drop married
rename married_n married


*------------------------------------------------------------------------------
* Income
* Ordinal income rank: 1 = lowest, 11 = highest
*------------------------------------------------------------------------------

gen byte income_n = .

replace income_n = 1  if strpos(income,"below $2,200")
replace income_n = 2  if strpos(income,"$2,200 up to")
replace income_n = 3  if strpos(income,"$2,575 up to")
replace income_n = 4  if strpos(income,"$2,950 up to")
replace income_n = 5  if strpos(income,"$3,325")
replace income_n = 6  if strpos(income,"$3,700")
replace income_n = 7  if strpos(income,"$4,625")
replace income_n = 8  if strpos(income,"$5,500")
replace income_n = 9  if strpos(income,"$6,475")
replace income_n = 10 if strpos(income,"$7,400")
replace income_n = 11 if strpos(income,"$9,250")

label define income_lbl ///
    1  "Income category 1" ///
    2  "Income category 2" ///
    3  "Income category 3" ///
    4  "Income category 4" ///
    5  "Income category 5" ///
    6  "Income category 6" ///
    7  "Income category 7" ///
    8  "Income category 8" ///
    9  "Income category 9" ///
    10 "Income category 10" ///
    11 "Income category 11", replace

label values income_n income_lbl

drop income
rename income_n income


*------------------------------------------------------------------------------
* Years of schooling
* T1 exact years -> T2 categories
*------------------------------------------------------------------------------

destring yos, gen(yos_exact)

gen byte yos_n = .

replace yos_n = 1 if inrange(yos_exact,0,5)
replace yos_n = 2 if inrange(yos_exact,6,10)
replace yos_n = 3 if inrange(yos_exact,11,15)
replace yos_n = 4 if inrange(yos_exact,16,20)
replace yos_n = 5 if yos_exact > 20 & yos_exact < .

label define yos_lbl ///
    1 "0 to 5" ///
    2 "6 to 10" ///
    3 "11 to 15" ///
    4 "16 to 20" ///
    5 "20+", replace

label values yos_n yos_lbl

drop yos yos_exact
rename yos_n yos


*------------------------------------------------------------------------------
* Numeric 1-7 scales
*------------------------------------------------------------------------------

destring markets environment politics job_satisfaction ///
    trust_ggen health_concernf, replace

recast byte markets environment politics job_satisfaction ///
    trust_ggen health_concernf


*------------------------------------------------------------------------------
* City size
*------------------------------------------------------------------------------

gen byte city_n = .

replace city_n = 1 if city == "Up to 5,000 inhabitants"
replace city_n = 2 if city == "More than 5,000 up to 10,000 inhabitants"
replace city_n = 3 if city == "More than 10,000 up to 100,000 inhabitants"
replace city_n = 4 if city == "More than 100,000 up to 500,000 inhabitants"
replace city_n = 5 if city == "More than 500,000 up to 1,000,000 inhabitants"
replace city_n = 6 if city == "More than 1,000,000 inhabitants"

label define city_lbl ///
    1 "Up to 5,000" ///
    2 "5,001-10,000" ///
    3 "10,001-100,000" ///
    4 "100,001-500,000" ///
    5 "500,001-1,000,000" ///
    6 "More than 1,000,000", replace

label values city_n city_lbl

drop city
rename city_n city


*------------------------------------------------------------------------------
* Number of children
*------------------------------------------------------------------------------

destring noc, gen(noc_exact)

gen byte noc_n = .

replace noc_n = 0 if noc_exact == 0
replace noc_n = 1 if noc_exact == 1
replace noc_n = 2 if noc_exact == 2
replace noc_n = 3 if noc_exact == 3
replace noc_n = 4 if noc_exact == 4
replace noc_n = 5 if noc_exact > 4 & noc_exact < .

label define noc_lbl ///
    0 "0" ///
    1 "1" ///
    2 "2" ///
    3 "3" ///
    4 "4" ///
    5 "4+", replace

label values noc_n noc_lbl

drop noc noc_exact
rename noc_n noc


*------------------------------------------------------------------------------
* Money left
*------------------------------------------------------------------------------

gen byte money_left_n = .

replace money_left_n = 1 if money_left == "are"
replace money_left_n = 0 if money_left == "are not"

label define money_left_lbl ///
    0 "are not" ///
    1 "are", replace

label values money_left_n money_left_lbl

drop money_left
rename money_left_n money_left


*------------------------------------------------------------------------------
* Industry
*------------------------------------------------------------------------------

gen byte industry_n = .

replace industry_n = 1  if strpos(lower(industry),"agriculture")
replace industry_n = 2  if strpos(lower(industry),"construction")
replace industry_n = 3  if strpos(lower(industry),"wholesale")
replace industry_n = 4  if strpos(lower(industry),"transportation")
replace industry_n = 5  if strpos(lower(industry),"finance")
replace industry_n = 6  if strpos(lower(industry),"services (without")
replace industry_n = 7  if strpos(lower(industry),"educational")
replace industry_n = 8  if strpos(lower(industry),"health services")
replace industry_n = 9  if strpos(lower(industry),"social services")
replace industry_n = 10 if strpos(lower(industry),"public administration")
replace industry_n = 11 if strpos(lower(industry),"do not work")

label define industry_lbl ///
    1  "Agriculture / forestry / fishing / mining" ///
    2  "Construction / manufacturing" ///
    3  "Wholesale / retail" ///
    4  "Transportation / communications / utilities" ///
    5  "Finance / insurance / real estate" ///
    6  "Other services" ///
    7  "Educational services" ///
    8  "Health services" ///
    9  "Social services" ///
    10 "Public administration" ///
    11 "Not currently working", replace

label values industry_n industry_lbl

drop industry
rename industry_n industry


*------------------------------------------------------------------------------
* Friends
*------------------------------------------------------------------------------

gen byte friends_n = .

replace friends_n = 1 if friends == "do"
replace friends_n = 0 if friends == "do not"

label define friends_lbl ///
    0 "do not" ///
    1 "do", replace

label values friends_n friends_lbl

drop friends
rename friends_n friends


*------------------------------------------------------------------------------
* Institutional trust
*------------------------------------------------------------------------------

capture destring trust_inst, replace
recast float trust_inst


*------------------------------------------------------------------------------
* Nudge variables
*------------------------------------------------------------------------------

ds N*, has(type string)

if "`r(varlist)'" != "" {

    foreach v of varlist `r(varlist)' {

        replace `v' = "" if ///
            lower(trim(`v')) == "nan" | ///
            lower(trim(`v')) == "na" | ///
            lower(trim(`v')) == "not applicable"

        destring `v', replace
    }
}

ds N*, has(type numeric)

if "`r(varlist)'" != "" {
    recast byte `r(varlist)'
}


save "Germany_T1_aux.dta", replace



*------------------------------------------------------------------------------
* 1.2 Germany, T2
*------------------------------------------------------------------------------

use "Germany_T2.dta", clear

capture drop _merge

rename id ID
capture tostring ID, replace

gen str100 ID_new = "GER_T2_" + ID
drop ID
rename ID_new ID

gen byte time = 2


* Country
gen byte country_n = 1
drop country
rename country_n country


* Native
gen byte native_n = .
replace native_n = 1 if native == "is"
replace native_n = 0 if native == "is not"
drop native
rename native_n native


* Gender
gen byte gender_n = .
replace gender_n = 1 if gender == "Male"
replace gender_n = 2 if gender == "Female"
replace gender_n = 3 if gender == "None of the two / prefer not to say"
drop gender
rename gender_n gender


* Age
gen byte age_n = .
replace age_n = 1 if age == "18-24"
replace age_n = 2 if age == "25-34"
replace age_n = 3 if age == "35-44"
replace age_n = 4 if age == "45-54"
replace age_n = 5 if age == "55-64"
replace age_n = 6 if age == "65+"
drop age
rename age_n age


* Marital status
gen byte married_n = .

replace married_n = 1 if married == "Married/ civil relationship"

replace married_n = 0 if ///
    married == "Single" | ///
    married == "Long term relationship" | ///
    married == "Divorced" | ///
    married == "Widowed" | ///
    married == "Other"

drop married
rename married_n married


* Income
gen byte income_n = .

replace income_n = 1  if strpos(lower(income),"unter 500")
replace income_n = 2  if substr(income,1,3) == "500"
replace income_n = 3  if substr(income,1,5) == "1.000"
replace income_n = 4  if substr(income,1,5) == "1.250"
replace income_n = 5  if substr(income,1,5) == "1.500"
replace income_n = 6  if substr(income,1,5) == "2.000"
replace income_n = 7  if substr(income,1,5) == "2.500"
replace income_n = 8  if substr(income,1,5) == "3.000"
replace income_n = 9  if substr(income,1,5) == "3.500"
replace income_n = 10 if substr(income,1,5) == "4.000"
replace income_n = 11 if strpos(lower(income),"mehr als 5.000")

drop income
rename income_n income


* Years of schooling
gen byte yos_n = .

replace yos_n = 1 if yos == "0 to 5"
replace yos_n = 2 if yos == "06 to 10"
replace yos_n = 3 if yos == "11 to 15"
replace yos_n = 4 if yos == "16 to 20"
replace yos_n = 5 if yos == "20+"

drop yos
rename yos_n yos


* Numeric 1-7 scales
recast byte markets environment politics job_satisfaction ///
    trust_ggen health_concernf


* City size
gen byte city_n = .

replace city_n = 1 if city == "Up to 5,000 inhabitants"
replace city_n = 2 if city == "More than 5,000 up to 10,000 inhabitants"
replace city_n = 3 if city == "More than 10,000 up to 100,000 inhabitants"
replace city_n = 4 if city == "More than 100,000 up to 500,000 inhabitants"
replace city_n = 5 if city == "More than 500,000 up to 1,000,000 inhabitants"
replace city_n = 6 if city == "More than 1,000,000 inhabitants"

drop city
rename city_n city


* Number of children
gen byte noc_n = .

replace noc_n = 0 if noc == "0"
replace noc_n = 1 if noc == "1"
replace noc_n = 2 if noc == "2"
replace noc_n = 3 if noc == "3"
replace noc_n = 4 if noc == "4"
replace noc_n = 5 if noc == "4+"

drop noc
rename noc_n noc


* Money left
gen byte money_left_n = .

replace money_left_n = 1 if money_left == "are"
replace money_left_n = 0 if money_left == "are not"

drop money_left
rename money_left_n money_left


* Industry
gen byte industry_n = .

replace industry_n = 1  if strpos(lower(industry),"agriculture")
replace industry_n = 2  if strpos(lower(industry),"construction")
replace industry_n = 3  if strpos(lower(industry),"wholesale")
replace industry_n = 4  if strpos(lower(industry),"transportation")
replace industry_n = 5  if strpos(lower(industry),"finance")
replace industry_n = 6  if strpos(lower(industry),"services (without")
replace industry_n = 7  if strpos(lower(industry),"educational")
replace industry_n = 8  if strpos(lower(industry),"health services")
replace industry_n = 9  if strpos(lower(industry),"social services")
replace industry_n = 10 if strpos(lower(industry),"public administration")
replace industry_n = 11 if strpos(lower(industry),"do not work")

drop industry
rename industry_n industry


* Friends
gen byte friends_n = .

replace friends_n = 1 if friends == "do"
replace friends_n = 0 if friends == "do not"

drop friends
rename friends_n friends


* Institutional trust
capture destring trust_inst, replace
recast float trust_inst


* Nudge variables
ds N*, has(type string)

if "`r(varlist)'" != "" {

    foreach v of varlist `r(varlist)' {

        replace `v' = "" if ///
            lower(trim(`v')) == "nan" | ///
            lower(trim(`v')) == "na" | ///
            lower(trim(`v')) == "not applicable"

        destring `v', replace
    }
}

ds N*, has(type numeric)

if "`r(varlist)'" != "" {
    recast byte `r(varlist)'
}


save "Germany_T2_aux.dta", replace


*------------------------------------------------------------------------------
* 1.3 Combine Germany T1 and T2
*------------------------------------------------------------------------------

use "Germany_T1_aux.dta", clear
append using "Germany_T2_aux.dta"

save "Germany_combined.dta", replace



********************************************************************************
* 2. UNITED STATES
********************************************************************************


*------------------------------------------------------------------------------
* 2.1 USA, T1
*------------------------------------------------------------------------------

use "US_T1.dta", clear

capture drop _merge

capture rename id ID
capture tostring ID, replace

gen str100 ID_new = "US_T1_" + ID
drop ID
rename ID_new ID

gen byte time = 1


* Country
gen byte country_n = 2
drop country
rename country_n country


* Native
gen byte native_n = .
replace native_n = 1 if native == "is"
replace native_n = 0 if native == "is not"
drop native
rename native_n native


* Gender
gen byte gender_n = .

replace gender_n = 1 if gender == "Male"
replace gender_n = 2 if gender == "Female"
replace gender_n = 3 if gender == "None of the two / prefer not to say"

drop gender
rename gender_n gender


* Age
capture destring age, replace

gen byte age_n = .

replace age_n = 1 if inrange(age,18,24)
replace age_n = 2 if inrange(age,25,34)
replace age_n = 3 if inrange(age,35,44)
replace age_n = 4 if inrange(age,45,54)
replace age_n = 5 if inrange(age,55,64)
replace age_n = 6 if age >= 65 & age < .

drop age
rename age_n age


* Marital status
gen byte married_n = .

replace married_n = 1 if married == "Married"
replace married_n = 0 if married == "Not married"

drop married
rename married_n married


* Income
gen byte income_n = .

replace income_n = 1  if strpos(income,"below $2,200")
replace income_n = 2  if strpos(income,"$2,200 up to")
replace income_n = 3  if strpos(income,"$2,575 up to")
replace income_n = 4  if strpos(income,"$2,950 up to")
replace income_n = 5  if strpos(income,"$3,325")
replace income_n = 6  if strpos(income,"$3,700")
replace income_n = 7  if strpos(income,"$4,625")
replace income_n = 8  if strpos(income,"$5,500")
replace income_n = 9  if strpos(income,"$6,475")
replace income_n = 10 if strpos(income,"$7,400")
replace income_n = 11 if strpos(income,"$9,250")

drop income
rename income_n income


* Years of schooling
capture destring yos, replace

gen byte yos_n = .

replace yos_n = 1 if inrange(yos,0,5)
replace yos_n = 2 if inrange(yos,6,10)
replace yos_n = 3 if inrange(yos,11,15)
replace yos_n = 4 if inrange(yos,16,20)
replace yos_n = 5 if yos > 20 & yos < .

drop yos
rename yos_n yos


*------------------------------------------------------------------------------
* Human nudge responses
* Approve = 1 / Disapprove = 0
*------------------------------------------------------------------------------

forvalues i = 1/15 {

    gen byte N`i'_human_n = .

    replace N`i'_human_n = 1 if N`i'_human == "Approve"
    replace N`i'_human_n = 0 if N`i'_human == "Disapprove"

    drop N`i'_human
    rename N`i'_human_n N`i'_human
}


* Numeric 1-7 scales
foreach v in markets environment politics job_satisfaction ///
    trust_ggen health_concernf {

    capture destring `v', replace
    recast byte `v'
}


* City size
gen byte city_n = .

replace city_n = 1 if city == "Up to 5,000 inhabitants"
replace city_n = 2 if city == "More than 5,000 up to 10,000 inhabitants"
replace city_n = 3 if city == "More than 10,000 up to 100,000 inhabitants"
replace city_n = 4 if city == "More than 100,000 up to 500,000 inhabitants"
replace city_n = 5 if city == "More than 500,000 up to 1,000,000 inhabitants"
replace city_n = 6 if city == "More than 1,000,000 inhabitants"

drop city
rename city_n city


* Number of children
capture destring noc, replace

gen byte noc_n = .

replace noc_n = 0 if noc == 0
replace noc_n = 1 if noc == 1
replace noc_n = 2 if noc == 2
replace noc_n = 3 if noc == 3
replace noc_n = 4 if noc == 4
replace noc_n = 5 if noc > 4 & noc < .

drop noc
rename noc_n noc


* Money left
gen byte money_left_n = .

replace money_left_n = 1 if money_left == "are"
replace money_left_n = 0 if money_left == "are not"

drop money_left
rename money_left_n money_left


* Industry
gen byte industry_n = .

replace industry_n = 1  if strpos(lower(industry),"agriculture")
replace industry_n = 2  if strpos(lower(industry),"construction")
replace industry_n = 3  if strpos(lower(industry),"wholesale")
replace industry_n = 4  if strpos(lower(industry),"transportation")
replace industry_n = 5  if strpos(lower(industry),"finance")
replace industry_n = 6  if strpos(lower(industry),"services (without")
replace industry_n = 7  if strpos(lower(industry),"educational")
replace industry_n = 8  if strpos(lower(industry),"health services")
replace industry_n = 9  if strpos(lower(industry),"social services")
replace industry_n = 10 if strpos(lower(industry),"public administration")
replace industry_n = 11 if strpos(lower(industry),"do not work")

drop industry
rename industry_n industry


* Friends
gen byte friends_n = .

replace friends_n = 1 if friends == "do"
replace friends_n = 0 if friends == "do not"

drop friends
rename friends_n friends


* Institutional trust
capture destring trust_inst, replace
recast float trust_inst


* Remaining nudge variables
ds N*, has(type string)

if "`r(varlist)'" != "" {

    foreach v of varlist `r(varlist)' {

        replace `v' = "" if ///
            lower(trim(`v')) == "nan" | ///
            lower(trim(`v')) == "na" | ///
            lower(trim(`v')) == "not applicable"

        destring `v', replace
    }
}

ds N*, has(type numeric)

if "`r(varlist)'" != "" {
    recast byte `r(varlist)'
}


save "US_T1_aux.dta", replace



*------------------------------------------------------------------------------
* 2.2 USA, T2
*
* Claude HP responses exist for only part of the US T2 sample (see
* 02_merge_data.do); N*_claude_hp is missing for the remaining respondents.
*------------------------------------------------------------------------------

use "US_T2.dta", clear

capture drop _merge

capture rename id ID
capture tostring ID, replace

gen str100 ID_new = "US_T2_" + ID
drop ID
rename ID_new ID

gen byte time = 2


* Country
gen byte country_n = 2
drop country
rename country_n country


* Native
gen byte native_n = .
replace native_n = 1 if native == "is"
replace native_n = 0 if native == "is not"
drop native
rename native_n native


* Gender
gen byte gender_n = .

replace gender_n = 1 if gender == "Male"
replace gender_n = 2 if gender == "Female"
replace gender_n = 3 if gender == "None of the two / prefer not to say"

drop gender
rename gender_n gender


* Age
gen byte age_n = .

replace age_n = 1 if age == "18-24"
replace age_n = 2 if age == "25-34"
replace age_n = 3 if age == "35-44"
replace age_n = 4 if age == "45-54"
replace age_n = 5 if age == "55-64"
replace age_n = 6 if age == "65+"

drop age
rename age_n age


* Marital status
gen byte married_n = .

replace married_n = 1 if married == "Married/ civil relationship"

replace married_n = 0 if ///
    married == "Single" | ///
    married == "Long term relationship" | ///
    married == "Divorced" | ///
    married == "Widowed" | ///
    married == "Other"

drop married
rename married_n married


* Income
gen byte income_n = .

replace income_n = 1  if strpos(income,"below $ 1,250")
replace income_n = 2  if strpos(income,"$1,250 up to")
replace income_n = 3  if strpos(income,"$2500 up to")
replace income_n = 4  if strpos(income,"$3,750 up to")
replace income_n = 5  if strpos(income,"$5,000 up to")
replace income_n = 6  if strpos(income,"$6,250 up to")
replace income_n = 7  if strpos(income,"$7,500 up to")
replace income_n = 8  if strpos(income,"$10,000 up to")
replace income_n = 9  if strpos(income,"$12,500 up to")
replace income_n = 10 if strpos(income,"more than $16,250")

drop income
rename income_n income


* Years of schooling
gen byte yos_n = .

replace yos_n = 1 if yos == "0 to 5"
replace yos_n = 2 if yos == "06 to 10"
replace yos_n = 3 if yos == "11 to 15"
replace yos_n = 4 if yos == "16 to 20"
replace yos_n = 5 if yos == "20+"

drop yos
rename yos_n yos


* Numeric 1-7 scales
foreach v in markets environment politics job_satisfaction ///
    trust_ggen health_concernf {

    capture destring `v', replace
    recast byte `v'
}


* City size
gen byte city_n = .

replace city_n = 1 if city == "Up to 5,000 inhabitants"
replace city_n = 2 if city == "More than 5,000 up to 10,000 inhabitants"
replace city_n = 3 if city == "More than 10,000 up to 100,000 inhabitants"
replace city_n = 4 if city == "More than 100,000 up to 500,000 inhabitants"
replace city_n = 5 if city == "More than 500,000 up to 1,000,000 inhabitants"
replace city_n = 6 if city == "More than 1,000,000 inhabitants"

drop city
rename city_n city


* Number of children
gen byte noc_n = .

replace noc_n = 0 if noc == "0"
replace noc_n = 1 if noc == "1"
replace noc_n = 2 if noc == "2"
replace noc_n = 3 if noc == "3"
replace noc_n = 4 if noc == "4"
replace noc_n = 5 if noc == "4+"

drop noc
rename noc_n noc


* Money left
gen byte money_left_n = .

replace money_left_n = 1 if money_left == "are"
replace money_left_n = 0 if money_left == "are not"

drop money_left
rename money_left_n money_left


* Industry
gen byte industry_n = .

replace industry_n = 1  if strpos(lower(industry),"agriculture")
replace industry_n = 2  if strpos(lower(industry),"construction")
replace industry_n = 3  if strpos(lower(industry),"wholesale")
replace industry_n = 4  if strpos(lower(industry),"transportation")
replace industry_n = 5  if strpos(lower(industry),"finance")
replace industry_n = 6  if strpos(lower(industry),"services (without")
replace industry_n = 7  if strpos(lower(industry),"educational")
replace industry_n = 8  if strpos(lower(industry),"health services")
replace industry_n = 9  if strpos(lower(industry),"social services")
replace industry_n = 10 if strpos(lower(industry),"public administration")
replace industry_n = 11 if strpos(lower(industry),"do not work")

drop industry
rename industry_n industry


* Friends
gen byte friends_n = .

replace friends_n = 1 if friends == "do"
replace friends_n = 0 if friends == "do not"

drop friends
rename friends_n friends


* Institutional trust
capture destring trust_inst, replace
recast float trust_inst


* Nudge variables
ds N*, has(type string)

if "`r(varlist)'" != "" {

    foreach v of varlist `r(varlist)' {

        replace `v' = "" if ///
            lower(trim(`v')) == "nan" | ///
            lower(trim(`v')) == "na" | ///
            lower(trim(`v')) == "not applicable"

        destring `v', replace
    }
}

ds N*, has(type numeric)

if "`r(varlist)'" != "" {
    recast byte `r(varlist)'
}


save "US_T2_aux.dta", replace


*------------------------------------------------------------------------------
* 2.3 Combine USA T1 and T2
*------------------------------------------------------------------------------

use "US_T1_aux.dta", clear
append using "US_T2_aux.dta"

save "US_combined.dta", replace



********************************************************************************
* 3. EGYPT
********************************************************************************


*------------------------------------------------------------------------------
* 3.1 Egypt, T2
*------------------------------------------------------------------------------

use "Egypt_T2.dta", clear

drop _merge M18

rename id ID
capture tostring ID, replace

gen str100 ID_new = "EGY_T2_" + ID
drop ID
rename ID_new ID

gen byte time = 2


* Country
gen byte country_n = 3
drop country
rename country_n country


* Native
gen byte native_n = .

replace native_n = 1 if native == "is"
replace native_n = 0 if native == "is not"

drop native
rename native_n native


* Gender
gen byte gender_n = .

replace gender_n = 1 if gender == "Male"
replace gender_n = 2 if gender == "Female"
replace gender_n = 3 if gender == "None of the two / prefer not to say"

drop gender
rename gender_n gender


* Age
gen byte age_n = .

replace age_n = 1 if age == "18-24"
replace age_n = 2 if age == "25-34"
replace age_n = 3 if age == "35-44"
replace age_n = 4 if age == "45-54"
replace age_n = 5 if age == "55-64"
replace age_n = 6 if age == "65+"

drop age
rename age_n age


* Marital status
gen byte married_n = .

replace married_n = 1 if married == "Married/ civil relationship"

replace married_n = 0 if ///
    married == "Single" | ///
    married == "Long term relationship" | ///
    married == "Divorced" | ///
    married == "Widowed" | ///
    married == "Other"

drop married
rename married_n married


* Income
gen byte income_n = .

replace income_n = 1  if strpos(lower(income),"below 4500")
replace income_n = 2  if strpos(income,"4.500 up to")
replace income_n = 3  if strpos(income,"5.500 up to")
replace income_n = 4  if strpos(income,"6.300 up to")
replace income_n = 5  if strpos(income,"7.000 up to")
replace income_n = 6  if strpos(income,"7.900 up to")
replace income_n = 7  if strpos(income,"8.800 up to")
replace income_n = 8  if strpos(income,"10.100 up to")
replace income_n = 9  if strpos(income,"12.000 up to")
replace income_n = 10 if strpos(lower(income),"more than 15.900")

drop income
rename income_n income


* Years of schooling
gen byte yos_n = .

replace yos_n = 1 if yos == "0 to 5"
replace yos_n = 2 if yos == "06 to 10"
replace yos_n = 3 if yos == "11 to 15"
replace yos_n = 4 if yos == "16 to 20"
replace yos_n = 5 if yos == "20+"

drop yos
rename yos_n yos


* Numeric 1-7 scales
recast byte markets environment politics job_satisfaction ///
    trust_ggen health_concernf


* City size
gen byte city_n = .

replace city_n = 1 if city == "Up to 5,000 inhabitants"
replace city_n = 2 if city == "More than 5,000 up to 10,000 inhabitants"
replace city_n = 3 if city == "More than 10,000 up to 100,000 inhabitants"
replace city_n = 4 if city == "More than 100,000 up to 500,000 inhabitants"
replace city_n = 5 if city == "More than 500,000 up to 1,000,000 inhabitants"
replace city_n = 6 if city == "More than 1,000,000 inhabitants"

drop city
rename city_n city


* Number of children
gen byte noc_n = .

replace noc_n = 0 if noc == "0"
replace noc_n = 1 if noc == "1"
replace noc_n = 2 if noc == "2"
replace noc_n = 3 if noc == "3"
replace noc_n = 4 if noc == "4"
replace noc_n = 5 if noc == "4+"

drop noc
rename noc_n noc


* Money left
gen byte money_left_n = .

replace money_left_n = 1 if money_left == "are"
replace money_left_n = 0 if money_left == "are not"

drop money_left
rename money_left_n money_left


* Industry
gen byte industry_n = .

replace industry_n = 1  if strpos(lower(industry),"agriculture")
replace industry_n = 2  if strpos(lower(industry),"construction")
replace industry_n = 3  if strpos(lower(industry),"wholesale")
replace industry_n = 4  if strpos(lower(industry),"transportation")
replace industry_n = 5  if strpos(lower(industry),"finance")
replace industry_n = 6  if strpos(lower(industry),"services (without")
replace industry_n = 7  if strpos(lower(industry),"educational")
replace industry_n = 8  if strpos(lower(industry),"health services")
replace industry_n = 9  if strpos(lower(industry),"social services")
replace industry_n = 10 if strpos(lower(industry),"public administration")
replace industry_n = 11 if strpos(lower(industry),"do not work")

drop industry
rename industry_n industry


* Friends
gen byte friends_n = .

replace friends_n = 1 if friends == "do"
replace friends_n = 0 if friends == "do not"

drop friends
rename friends_n friends


* Institutional trust
recast float trust_inst


*------------------------------------------------------------------------------
* Nudge variables
* Textual missing codes are converted to Stata missing values.
*------------------------------------------------------------------------------

ds N*, has(type string)

if "`r(varlist)'" != "" {

    foreach v of varlist `r(varlist)' {

        replace `v' = "" if ///
            lower(trim(`v')) == "nan" | ///
            lower(trim(`v')) == "na" | ///
            lower(trim(`v')) == "not applicable"

        destring `v', replace
    }
}

ds N*, has(type numeric)

if "`r(varlist)'" != "" {
    recast byte `r(varlist)'
}


save "Egypt_T2_aux.dta", replace



********************************************************************************
* 4. COMBINE ALL COUNTRIES
********************************************************************************


*------------------------------------------------------------------------------
* 4.1 Append Germany, USA and Egypt
*------------------------------------------------------------------------------

use "Germany_combined.dta", clear

append using "US_combined.dta"
append using "Egypt_T2_aux.dta"


*------------------------------------------------------------------------------
* 4.2 Keep final analysis variables
*------------------------------------------------------------------------------

keep ID country time ///
    native gender age married income yos ///
    markets environment city noc money_left politics industry ///
    job_satisfaction friends trust_ggen health_concernf trust_inst ///
    N*


*------------------------------------------------------------------------------
* 4.3 Apply common value labels
*------------------------------------------------------------------------------

label define country_lbl ///
    1 "Germany" ///
    2 "United States" ///
    3 "Egypt", replace

label values country country_lbl


label define time_lbl ///
    1 "T1" ///
    2 "T2", replace

label values time time_lbl


label define native_lbl ///
    0 "is not" ///
    1 "is", replace

label values native native_lbl


label define gender_lbl ///
    1 "Male" ///
    2 "Female" ///
    3 "Other / prefer not to say", replace

label values gender gender_lbl


label define age_lbl ///
    1 "18-24" ///
    2 "25-34" ///
    3 "35-44" ///
    4 "45-54" ///
    5 "55-64" ///
    6 "65+", replace

label values age age_lbl


label define married_lbl ///
    0 "Not married" ///
    1 "Married", replace

label values married married_lbl


label define income_lbl ///
    1  "Income category 1" ///
    2  "Income category 2" ///
    3  "Income category 3" ///
    4  "Income category 4" ///
    5  "Income category 5" ///
    6  "Income category 6" ///
    7  "Income category 7" ///
    8  "Income category 8" ///
    9  "Income category 9" ///
    10 "Income category 10" ///
    11 "Income category 11", replace

label values income income_lbl


label define yos_lbl ///
    1 "0 to 5" ///
    2 "6 to 10" ///
    3 "11 to 15" ///
    4 "16 to 20" ///
    5 "20+", replace

label values yos yos_lbl


label define city_lbl ///
    1 "Up to 5,000" ///
    2 "5,001-10,000" ///
    3 "10,001-100,000" ///
    4 "100,001-500,000" ///
    5 "500,001-1,000,000" ///
    6 "More than 1,000,000", replace

label values city city_lbl


label define noc_lbl ///
    0 "0" ///
    1 "1" ///
    2 "2" ///
    3 "3" ///
    4 "4" ///
    5 "4+", replace

label values noc noc_lbl


label define money_left_lbl ///
    0 "are not" ///
    1 "are", replace

label values money_left money_left_lbl


label define industry_lbl ///
    1  "Agriculture / forestry / fishing / mining" ///
    2  "Construction / manufacturing" ///
    3  "Wholesale / retail" ///
    4  "Transportation / communications / utilities" ///
    5  "Finance / insurance / real estate" ///
    6  "Other services" ///
    7  "Educational services" ///
    8  "Health services" ///
    9  "Social services" ///
    10 "Public administration" ///
    11 "Not currently working", replace

label values industry industry_lbl


*------------------------------------------------------------------------------
* 4.4 Final formatting and checks
*------------------------------------------------------------------------------

order ID country time ///
    native gender age married income yos ///
    markets environment city noc money_left politics industry ///
    job_satisfaction friends trust_ggen health_concernf trust_inst

sort country time ID

compress

* ID should now uniquely identify every respondent-wave observation
isid ID

* Check country x timepoint structure
tab country time, missing


*------------------------------------------------------------------------------
* 4.5 Save final wide-format dataset
*------------------------------------------------------------------------------

save "final_wide.dta", replace



********************************************************************************
* 5. CONVERT WIDE DATA TO LONG FORMAT
********************************************************************************


*------------------------------------------------------------------------------
* 5.1 Temporary row identifier
*------------------------------------------------------------------------------

gen long case_id = _n


*------------------------------------------------------------------------------
* 5.2 Reshape model / prompt condition
*
* N1_human, N1_claude_hp, N1_gpt_lp, ... become N1 plus a condition variable.
*------------------------------------------------------------------------------

reshape long ///
    N1_ N2_ N3_ N4_ N5_ N6_ N7_ ///
    N8_ N9_ N10_ N11_ N12_ N13_ N14_ ///
    N15_ N16_ N17_ N18_ N19_ N20_ N21_, ///
    i(case_id) j(condition) string


rename N1_  N1
rename N2_  N2
rename N3_  N3
rename N4_  N4
rename N5_  N5
rename N6_  N6
rename N7_  N7
rename N8_  N8
rename N9_  N9
rename N10_ N10
rename N11_ N11
rename N12_ N12
rename N13_ N13
rename N14_ N14
rename N15_ N15
rename N16_ N16
rename N17_ N17
rename N18_ N18
rename N19_ N19
rename N20_ N20
rename N21_ N21


*------------------------------------------------------------------------------
* 5.3 Reshape individual nudges
*------------------------------------------------------------------------------

reshape long N, ///
    i(case_id condition) ///
    j(nudge)

rename N response


*------------------------------------------------------------------------------
* 5.4 Create model factor
*------------------------------------------------------------------------------

gen byte model = .

replace model = 0 if condition == "human"
replace model = 1 if strpos(condition,"claude_") == 1
replace model = 2 if strpos(condition,"gpt_") == 1
replace model = 3 if strpos(condition,"mistral_") == 1

label define model_lbl ///
    0 "human" ///
    1 "claude" ///
    2 "gpt" ///
    3 "mistral", replace

label values model model_lbl


*------------------------------------------------------------------------------
* 5.5 Create prompt-parsimony factor
*
* pars is missing for human observations because prompt parsimony does not
* apply to human respondents.
*------------------------------------------------------------------------------

gen byte pars = .

replace pars = 1 if strpos(condition,"_hp") > 0
replace pars = 2 if strpos(condition,"_mp") > 0
replace pars = 3 if strpos(condition,"_lp") > 0

label define pars_lbl ///
    1 "hp" ///
    2 "mp" ///
    3 "lp", replace

label values pars pars_lbl


*------------------------------------------------------------------------------
* 5.6 Remove responses that do not exist
*
* For example nudges that were not collected at a given timepoint, or US T2
* respondents without a Claude HP response.
*------------------------------------------------------------------------------

drop if missing(response)


* Remove temporary variables
drop condition case_id


*------------------------------------------------------------------------------
* 5.7 Variable labels
*------------------------------------------------------------------------------

label variable ID               "Respondent identifier"
label variable country          "Country"
label variable time             "Timepoint"
label variable nudge            "Nudge"
label variable model            "Participant/model type"
label variable pars             "Prompt parsimony"
label variable response         "Nudge response"

label variable native           "Native speaker"
label variable gender           "Gender"
label variable age              "Age group"
label variable married          "Marital status"
label variable income           "Income category"
label variable yos              "Years of schooling"
label variable markets          "Market attitudes"
label variable environment      "Environmental attitudes"
label variable city             "City size"
label variable noc              "Number of children"
label variable money_left       "Money left"
label variable politics         "Political attitudes"
label variable industry         "Industry"
label variable job_satisfaction "Job satisfaction"
label variable friends          "Friends"
label variable trust_ggen       "General trust"
label variable health_concernf  "Health concern"
label variable trust_inst       "Institutional trust"


*------------------------------------------------------------------------------
* 5.8 Final ordering and checks
*------------------------------------------------------------------------------

order ID country time nudge model pars response ///
    native gender age married income yos ///
    markets environment city noc money_left politics industry ///
    job_satisfaction friends trust_ggen health_concernf trust_inst

sort country time ID model pars nudge

compress

tab country time, missing
tab model, missing
tab pars, missing
tab nudge, missing

* Numeric respondent identifier, used for clustering in 05_analysis.do
egen group_id = group(ID)


*------------------------------------------------------------------------------
* 5.9 Save final long-format dataset
*------------------------------------------------------------------------------

save "final_long.dta", replace


********************************************************************************
* End of 03_combine_data.do
********************************************************************************
