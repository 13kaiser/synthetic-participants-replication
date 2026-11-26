********************************************************************************
* 05_analysis.do
*
* Main analysis: descriptive figures, human-synthetic differences in nudge
* approval, predictor fidelity and rank correlations.
*
* Input:
*   data/out/final_long.dta (created by 00_master.do)
*
* Output:
*   data/figures   figures, each as .png and .pdf
*   data/Table     tables (.docx) and the Spearman correlations (.xlsx)
*
* Requirements:
*   Stata 17 or newer (etable, collect).
*   cibar, schemepack and grc1leg2 are installed from SSC if missing.
*
*------------------------------------------------------------------------------
* WHERE EACH OUTPUT FILE APPEARS IN THE PAPER
*
* Every block that writes a file is marked with "Output: <file name>". The
* file names are fixed. The list below maps them to the figures and tables of
* the paper (SI = Supplementary Information). If the numbering in the paper
* changes, this list is the only place that needs updating.
*
* The numbers in the file names and in the Word table titles (Table 1 to
* Table 5) follow this do-file, not the paper.
*
*   Sec.   Output file
*            In the paper
*
*   3.1    Fig_01_Human_Approval_Country_Time
*            not reported
*   3.2    Fig_02_Approval_Country_Model_by_Time
*            not reported
*   3.3    Fig_03_Model_Parsimony_by_Country_Time
*            not reported
*   3.4    Fig_04_Country_Parsimony_by_Model_Time
*            not reported
*   3.5    Fig_05_Model_Time_by_Country
*            not reported
*   3.6    Fig_06_Parsimony_Time_by_Country
*            not reported
*   3.7    Fig_06A_Model_Parsimony_Time_Country
*            Figure 3, "Alignment Between Synthetic and Human Nudge Approval"
*   3.8-9  Fig_07_08_Combined
*            Figure 2, "Synthetic Nudge Approval"
*   3.10   Fig_05_Additional_Nudges_T2
*            Figure 4, "Synthetic-Human Differences for Previously Untested
*            Nudges"
*   4.4    Table_01_LPM_Human_Synthetic_N1-N20.docx
*            SI Tables S4a and S4b, "Human-Synthetic Differences in Nudge
*            Approval"
*   4.5    Table_01b_FE_Human_Synthetic_N1-N20.docx
*            SI Tables S5a and S5b, "Within-Profile Human-Synthetic Differences
*            in Nudge Approval"
*   5.2    Table_02_High_Parsimony.docx
*            SI Table S7, "Predictors of Average Nudge Approval Under High
*            Parsimony"
*   5.3    Table_03_Medium_Parsimony.docx
*            SI Table S8, "... Under Medium Parsimony"
*   5.4    Table_04_Low_Parsimony.docx
*            SI Table S9, "... Under Low Parsimony"
*   6.1    Fig_09_Linear_Predictions_High
*            SI Figure S1, "Predictor Fidelity Under High-Parsimony Prompts"
*   6.2    Fig_10_Linear_Predictions_Medium
*            SI Figure S2, "... Under Medium-Parsimony Prompts"
*   6.3    Fig_11a_Linear_Predictions_Low_Sociodemographics
*            SI Figure S3a, "... Under Low-Parsimony Prompts: Sociodemographic
*            Predictors"
*   6.3    Fig_11b_Linear_Predictions_Low_Attitudes
*            SI Figure S3b, "... Under Low-Parsimony Prompts: Attitudinal and
*            Contextual Predictors"
*   6.4    Table_05_Predictor_Differences.docx
*            SI Tables S10a to S10c, "Human Predictor Slopes and
*            Synthetic-Human Differences in Predictor Slopes"
*   8      Fig_12_Forest_Combined
*            Figure 5, "Synthetic-Human Differences in Predictor Slopes"
*   9      Spearman_Rank_Correlations.xlsx
*            SI Table S6, "Rank-Order Alignment Between Human and Synthetic
*            Nudge Approval"
*
* Not produced by this code: Figure 1, Tables 1 and 2, SI Tables S1 to S3.
********************************************************************************

clear all
set more off


*------------------------------------------------------------------------------
* 0. Paths
*
* ROOT is the folder that contains do/ and data/. It is set in 00_master.do.
* To run this file in a fresh Stata session, set it in the line below.
*------------------------------------------------------------------------------

if "$ROOT" == "" global ROOT "C:/path/to/replication-folder"

global OUT     "$ROOT/data/out"
global FIGURES "$ROOT/data/figures"
global TABLES  "$ROOT/data/Table"

capture mkdir "$FIGURES"
capture mkdir "$TABLES"


*------------------------------------------------------------------------------
* 1. Load analysis dataset
*------------------------------------------------------------------------------

use "$OUT/final_long.dta", clear


*------------------------------------------------------------------------------
* 2. Graph and table settings
*------------------------------------------------------------------------------

* --- 2.1 User-written packages (installed from SSC if missing) --------------

capture which cibar
if _rc capture noisily ssc install cibar, replace

capture set scheme tab2
if _rc {
    capture noisily ssc install schemepack, replace
    capture set scheme tab2
    if _rc capture set scheme stcolor
    if _rc set scheme s1color
}

* grc1leg2 combines panels with one shared legend. If it cannot be installed,
* the fallback below uses graph combine instead (no shared legend).
capture which grc1leg2
if _rc capture noisily ssc install grc1leg2, replace
capture which grc1leg2
if _rc {
    program define grc1leg2
        syntax anything [, LEGENDFrom(string) POSition(string) *]
        graph combine `anything', `options'
    end
}

graph set window fontface "Arial"


* --- 2.2 Value labels for figures and tables (in memory only) ----------------

label define model_lbl 0 "Human" 1 "Claude" 2 "GPT" 3 "Mistral", modify
label define pars_lbl  1 "HP"    2 "MP"     3 "LP",              modify

label define native_lbl     0 "No" 1 "Yes", modify
label define money_left_lbl 0 "No" 1 "Yes", modify

* Short axis labels (codes as defined in 03_combine_data.do)
label define yos_lbl ///
    1 "0-5" 2 "6-10" 3 "11-15" 4 "16-20" 5 "20+", modify

label define city_lbl ///
    1 "<5k" 2 "5-10k" 3 "10-100k" ///
    4 "100-500k" 5 "0.5-1M" 6 ">1M", modify

* Income: plain category numbers instead of "Income category X"
label define income_lbl ///
    1 "1" 2 "2" 3 "3" 4 "4" 5 "5" 6 "6" ///
    7 "7" 8 "8" 9 "9" 10 "10" 11 "11", modify

* Friends: relabel "do not"/"do" as No/Yes and set the axis padding. Both are
* taken from the observed codes (lower code = "do not").
global XPAD_FRIENDS ""
capture {
    quietly levelsof friends, local(fr_levels)
    local fr_n : word count `fr_levels'
    if `fr_n' == 2 {
        local fr_lo : word 1 of `fr_levels'
        local fr_hi : word 2 of `fr_levels'
        label define friends_lbl `fr_lo' "No" `fr_hi' "Yes", modify
        local lo1 = `fr_lo' - 0.3
        local hi1 = `fr_hi' + 0.3
        global XPAD_FRIENDS xscale(range(`lo1' `hi1'))
    }
}

* Axis padding so that the outermost category labels (Egypt, Female,
* Married, ...) are not clipped at the panel edge.
global XPAD2_01  xscale(range(-0.3 1.3))   // 0/1 factors
global XPAD2_12  xscale(range(0.7 2.3))    // 1/2 factors
global XPAD3     xscale(range(0.75 3.25))  // country

* --- 2.3 Colours and font sizes -----------------------------------------------

* Each colour has one meaning in all figures: a country, an LLM, or a level
* of prompt parsimony (grey shades). Human observations and reference lines
* are grey.

* Font sizes
global FS_TITLE   "medium"
global FS_AXIS    "medsmall"
global FS_TEXT    "medsmall"
global FS_LABEL   "small"
global FS_LEGEND  "small"

* Human / reference
global COL_HUMAN      "gs6"
global COL_HUMAN_REF  "gs5"

* Model colours
global COL_CLAUDE   "210 125 100"
global COL_GPT      "65 155 130"
global COL_MISTRAL  "215 185 55"

* Country colours
global COL_GER      "255 206 0"
global COL_US       "0 33 71"
global COL_EGY      "200 16 46"

* Prompt-parsimony greys: HP darkest, LP lightest
global COL_HP       "80 80 80"
global COL_MP       "135 135 135"
global COL_LP       "195 195 195"

* Bar-colour lists for -cibar- (colours follow the over1() category order)
global BC_COUNTRY   barcolor("$COL_GER" "$COL_US" "$COL_EGY")
global BC_MODEL4    barcolor("$COL_HUMAN" "$COL_CLAUDE" "$COL_GPT" "$COL_MISTRAL")
global BC_MODEL3    barcolor("$COL_CLAUDE" "$COL_GPT" "$COL_MISTRAL")
global BC_PARS      barcolor("$COL_HP" "$COL_MP" "$COL_LP")

* Uniform confidence-interval style for -cibar-
global CIBAR_CI     ciopts(lcolor(gs3) lwidth(medthin))

* Uniform line styles for -marginsplot- (plot order: Human, Claude, GPT, Mistral)
global MP_LINES ///
    plot1opts(lcolor("$COL_HUMAN")   lpattern(solid)     lwidth(medthick)) ///
    plot2opts(lcolor("$COL_CLAUDE")  lpattern(dash)      lwidth(medthick)) ///
    plot3opts(lcolor("$COL_GPT")     lpattern(shortdash) lwidth(medthick)) ///
    plot4opts(lcolor("$COL_MISTRAL") lpattern(dash_dot)  lwidth(medthick)) ///
    ci1opts(lcolor("$COL_HUMAN%50")) ci2opts(lcolor("$COL_CLAUDE%50")) ///
    ci3opts(lcolor("$COL_GPT%50"))   ci4opts(lcolor("$COL_MISTRAL%50"))


* --- 2.4 Table formatting (applied after each etable) -------------------------

* Three horizontal rules, no vertical lines, no cell grid. The style commands
* are wrapped in capture noisily so that an option missing in an older Stata
* release does not stop the do-file.

capture program drop pubtab_style
program define pubtab_style

    syntax [, Size(integer 9) ]

    local notesize = `size' - 1

    * ---- base: Times New Roman, no grid lines anywhere -----------------
    capture noisily collect style cell, font("Times New Roman", size(`size'))
    capture noisily collect style cell, border(all, pattern(nil))
    capture noisily collect style cell, shading(background(white))

    * ---- booktabs rules: top, below header, bottom ---------------------
    capture noisily collect style cell cell_type[column-header], halign(center)
    capture noisily collect style cell cell_type[column-header], ///
        border(top, pattern(single))
    capture noisily collect style cell cell_type[column-header], ///
        border(bottom, pattern(single))
    capture noisily collect style cell result[N], border(top, pattern(single))
    capture noisily collect style cell result[r2], ///
        border(bottom, pattern(single))

    * ---- alignment -----------------------------------------------------
    capture noisily collect style cell cell_type[row-header], halign(left)
    capture noisily collect style cell cell_type[item], halign(center)

    * ---- column spacing ------------------------------------------------
    capture noisily collect style column, extraspace(1)
    capture noisily collect style row stack, nobinder spacer

    * ---- title above the table, notes below ----------------------------
    capture noisily collect style title, font("Times New Roman", size(`size'))
    capture noisily collect style notes, ///
        font("Times New Roman", size(`notesize') italic)
    capture noisily collect style cell cell_type[note], halign(left)

end


* ---------------------------------------------------------------------------
* pubtab_doc opens a Word document: US Letter, Times New Roman, one-inch
* margins. The landscape option is for wide tables and uses slightly narrower
* margins.
* ---------------------------------------------------------------------------

capture program drop pubtab_doc

program define pubtab_doc

    syntax [, LANDscape Size(integer 12) Width(string) ]

    capture putdocx clear

    if "`landscape'" != "" {
        capture noisily putdocx begin, ///
            pagesize(letter) ///
            landscape ///
            font("Times New Roman", `size') ///
            margin(left, 0.7) margin(right, 0.7) ///
            margin(top, 0.8) margin(bottom, 0.8)

        if _rc {
            putdocx begin, pagesize(letter) landscape ///
                font("Times New Roman", `size')
        }
    }
    else {
        capture noisily putdocx begin, ///
            pagesize(letter) ///
            font("Times New Roman", `size') ///
            margin(left, 1) margin(right, 1) ///
            margin(top, 1) margin(bottom, 1)

        if _rc {
            putdocx begin, pagesize(letter) font("Times New Roman", `size')
        }
    }

    if "`width'" == "" local width "100%"

    capture noisily collect style putdocx, ///
        width(`width') ///
        halign(center) ///
        layout(autofitcontents)

end


* Significance stars in all tables: * p < 0.05, ** p < 0.01, *** p < 0.001.


********************************************************************************
* 3. DESCRIPTIVE FIGURES
*
* Main analysis:
*   Nudges N1-N15 only.
*
* Standard errors:
*   Clustered at respondent/profile level using group_id.
*
* Export:
*   Each figure is saved as .png and .pdf. Combined figures share one legend.
********************************************************************************


*------------------------------------------------------------------------------
* 3.1 Human approval by country and timepoint
*
* Output: Fig_01_Human_Approval_Country_Time
*------------------------------------------------------------------------------

preserve

keep if model == 0 & nudge <= 15

* Mean and cluster-robust SE for each country x timepoint cell
statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(country time) clear: ///
    mean response, vce(cluster group_id)

* 95% confidence intervals
gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

* Horizontal positions
gen x = time
replace x = time - 0.22 if country == 1
replace x = time        if country == 2
replace x = time + 0.22 if country == 3

* Position mean labels just above CI
gen label_y = hi + 0.025

twoway ///
    (bar mean x if country == 1, ///
        barwidth(0.20) ///
        fcolor("$COL_GER") ///
        lcolor("$COL_GER")) ///
    (bar mean x if country == 2, ///
        barwidth(0.20) ///
        fcolor("$COL_US") ///
        lcolor("$COL_US")) ///
    (bar mean x if country == 3, ///
        barwidth(0.20) ///
        fcolor("$COL_EGY") ///
        lcolor("$COL_EGY")) ///
    (rcap lo hi x, ///
        lcolor(gs3) ///
        lwidth(medthin)) ///
    (scatter label_y x, ///
        msymbol(none) ///
        mlabel(mean) ///
        mlabformat(%4.2f) ///
        mlabcolor(black) ///
        mlabsize($FS_TEXT) ///
        mlabposition(12)), ///
    xlabel(1 "T1" 2 "T2", labsize($FS_TEXT)) ///
    xscale(range(0.5 2.5)) ///
	xtitle("") ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    legend( ///
        order(1 "Germany" 2 "United States" 3 "Egypt") ///
        rows(1) ///
        size($FS_TEXT) ///
        position(6) ///
    ) ///
    name(fig_human_country_time, replace)

restore

graph export ///
    "$FIGURES/Fig_01_Human_Approval_Country_Time.png", ///
    width(2400) replace

graph export ///
    "$FIGURES/Fig_01_Human_Approval_Country_Time.pdf", ///
    replace



********************************************************************************
* 3.2 HUMAN VS. SYNTHETIC MODELS BY COUNTRY
*
* Output: Fig_02_Approval_Country_Model_by_Time
*
* Synthetic observations are averaged across prompt-parsimony levels.
* T1 and T2 are shown as two panels of the same figure.
*
* The legend is taken from the T2 panel, which contains all three countries
* (Egypt is observed at T2 only).
********************************************************************************


*------------------------------------------------------------------------------
* Timepoint 1
*------------------------------------------------------------------------------

cibar response if time == 1 & nudge <= 15, ///
    over1(country) ///
    over2(model) ///
    vce(cluster group_id) ///
    $BC_COUNTRY ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Timepoint 1", size(medium)) ///
        legend(off) ///
        name(model_country_t1, replace) ///
    )


*------------------------------------------------------------------------------
* Timepoint 2
*------------------------------------------------------------------------------

cibar response if time == 2 & nudge <= 15, ///
    over1(country) ///
    over2(model) ///
    vce(cluster group_id) ///
    $BC_COUNTRY ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Timepoint 2", size(medium)) ///
        legend(rows(1) size(small)) ///
        name(model_country_t2, replace) ///
    )


*------------------------------------------------------------------------------
* Combine panels
*------------------------------------------------------------------------------

grc1leg2 ///
    model_country_t1 model_country_t2, ///
    cols(2) ///
    ycommon ///
    imargin(small) ///
    legendfrom(model_country_t2) ///
    position(6)

graph export ///
    "$FIGURES/Fig_02_Approval_Country_Model_by_Time.png", ///
    width(2400) replace

graph export ///
    "$FIGURES/Fig_02_Approval_Country_Model_by_Time.pdf", ///
    replace



********************************************************************************
* 3.3 MODEL x PROMPT PARSIMONY
*
* Output: Fig_03_Model_Parsimony_by_Country_Time
*
* Synthetic participants only.
* One panel for each available country-timepoint combination.
********************************************************************************


*------------------------------------------------------------------------------
* Germany T1
*------------------------------------------------------------------------------

cibar response if country == 1 & time == 1 & model > 0 & nudge <= 15, ///
    over1(model) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_MODEL3 ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Germany - T1", size(medium)) ///
        legend(rows(1) size(small)) ///
        name(mp_ger_t1, replace) ///
    )


*------------------------------------------------------------------------------
* Germany T2
*------------------------------------------------------------------------------

cibar response if country == 1 & time == 2 & model > 0 & nudge <= 15, ///
    over1(model) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_MODEL3 ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Germany - T2", size(medium)) ///
        legend(off) ///
        name(mp_ger_t2, replace) ///
    )


*------------------------------------------------------------------------------
* United States T1
*------------------------------------------------------------------------------

cibar response if country == 2 & time == 1 & model > 0 & nudge <= 15, ///
    over1(model) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_MODEL3 ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("United States - T1", size(medium)) ///
        legend(off) ///
        name(mp_us_t1, replace) ///
    )


*------------------------------------------------------------------------------
* United States T2
*------------------------------------------------------------------------------

cibar response if country == 2 & time == 2 & model > 0 & nudge <= 15, ///
    over1(model) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_MODEL3 ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("United States - T2", size(medium)) ///
        legend(off) ///
        name(mp_us_t2, replace) ///
    )


*------------------------------------------------------------------------------
* Egypt T2
*------------------------------------------------------------------------------

cibar response if country == 3 & time == 2 & model > 0 & nudge <= 15, ///
    over1(model) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_MODEL3 ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Egypt - T2", size(medium)) ///
        legend(off) ///
        name(mp_egy_t2, replace) ///
    )


*------------------------------------------------------------------------------
* Combine panels
*------------------------------------------------------------------------------

grc1leg2 ///
    mp_ger_t1 mp_ger_t2 ///
    mp_us_t1 mp_us_t2 ///
    mp_egy_t2, ///
    cols(2) ///
    ycommon ///
    imargin(small) ///
    legendfrom(mp_ger_t1) ///
    position(6)

graph export ///
    "$FIGURES/Fig_03_Model_Parsimony_by_Country_Time.png", ///
    width(2400) replace

graph export ///
    "$FIGURES/Fig_03_Model_Parsimony_by_Country_Time.pdf", ///
    replace


********************************************************************************
* 3.4 COUNTRY x PROMPT PARSIMONY
*
* Output: Fig_04_Country_Parsimony_by_Model_Time
*
* Synthetic participants only.
* Separate panels by model and timepoint.
*
* The legend is taken from a T2 panel (all three countries).
********************************************************************************


*------------------------------------------------------------------------------
* Claude T1
*------------------------------------------------------------------------------

cibar response if model == 1 & time == 1 & nudge <= 15, ///
    over1(country) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_COUNTRY ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Claude - T1", size(medium)) ///
        legend(off) ///
        name(cp_claude_t1, replace) ///
    )


*------------------------------------------------------------------------------
* Claude T2
*------------------------------------------------------------------------------

cibar response if model == 1 & time == 2 & nudge <= 15, ///
    over1(country) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_COUNTRY ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Claude - T2", size(medium)) ///
        legend(rows(1) size(small)) ///
        name(cp_claude_t2, replace) ///
    )


*------------------------------------------------------------------------------
* GPT T1
*------------------------------------------------------------------------------

cibar response if model == 2 & time == 1 & nudge <= 15, ///
    over1(country) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_COUNTRY ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("GPT - T1", size(medium)) ///
        legend(off) ///
        name(cp_gpt_t1, replace) ///
    )


*------------------------------------------------------------------------------
* GPT T2
*------------------------------------------------------------------------------

cibar response if model == 2 & time == 2 & nudge <= 15, ///
    over1(country) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_COUNTRY ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("GPT - T2", size(medium)) ///
        legend(off) ///
        name(cp_gpt_t2, replace) ///
    )


*------------------------------------------------------------------------------
* Mistral T1
*------------------------------------------------------------------------------

cibar response if model == 3 & time == 1 & nudge <= 15, ///
    over1(country) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_COUNTRY ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Mistral - T1", size(medium)) ///
        legend(off) ///
        name(cp_mistral_t1, replace) ///
    )


*------------------------------------------------------------------------------
* Mistral T2
*------------------------------------------------------------------------------

cibar response if model == 3 & time == 2 & nudge <= 15, ///
    over1(country) ///
    over2(pars) ///
    vce(cluster group_id) ///
    $BC_COUNTRY ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Mistral - T2", size(medium)) ///
        legend(off) ///
        name(cp_mistral_t2, replace) ///
    )


*------------------------------------------------------------------------------
* Combine panels
*------------------------------------------------------------------------------

grc1leg2 ///
    cp_claude_t1 cp_claude_t2 ///
    cp_gpt_t1 cp_gpt_t2 ///
    cp_mistral_t1 cp_mistral_t2, ///
    cols(2) ///
    ycommon ///
    imargin(small) ///
    legendfrom(cp_claude_t2) ///
    position(6)

graph export ///
    "$FIGURES/Fig_04_Country_Parsimony_by_Model_Time.png", ///
    width(2400) replace

graph export ///
    "$FIGURES/Fig_04_Country_Parsimony_by_Model_Time.pdf", ///
    replace


********************************************************************************
* 3.5 MODEL x TIMEPOINT
*
* Output: Fig_05_Model_Time_by_Country
*
* Germany and United States only because Egypt is observed at T2 only.
* Human benchmark is included.
********************************************************************************


*------------------------------------------------------------------------------
* Germany
*------------------------------------------------------------------------------

cibar response if country == 1 & nudge <= 15, ///
    over1(model) ///
    over2(time) ///
    vce(cluster group_id) ///
    $BC_MODEL4 ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Germany", size(medium)) ///
        legend(rows(1) size(small)) ///
        name(time_model_ger, replace) ///
    )


*------------------------------------------------------------------------------
* United States
*------------------------------------------------------------------------------

cibar response if country == 2 & nudge <= 15, ///
    over1(model) ///
    over2(time) ///
    vce(cluster group_id) ///
    $BC_MODEL4 ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("United States", size(medium)) ///
        legend(off) ///
        name(time_model_us, replace) ///
    )


*------------------------------------------------------------------------------
* Combine panels
*------------------------------------------------------------------------------

grc1leg2 ///
    time_model_ger time_model_us, ///
    cols(2) ///
    ycommon ///
    imargin(small) ///
    legendfrom(time_model_ger) ///
    position(6)

graph export ///
    "$FIGURES/Fig_05_Model_Time_by_Country.png", ///
    width(2400) replace

graph export ///
    "$FIGURES/Fig_05_Model_Time_by_Country.pdf", ///
    replace


********************************************************************************
* 3.6 PROMPT PARSIMONY x TIMEPOINT
*
* Output: Fig_06_Parsimony_Time_by_Country
*
* Synthetic participants only.
* Germany and United States only.
********************************************************************************


*------------------------------------------------------------------------------
* Germany
*------------------------------------------------------------------------------

cibar response if country == 1 & model > 0 & nudge <= 15, ///
    over1(pars) ///
    over2(time) ///
    vce(cluster group_id) ///
    $BC_PARS ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("Germany", size(medium)) ///
        legend(rows(1) size(small)) ///
        name(time_pars_ger, replace) ///
    )


*------------------------------------------------------------------------------
* United States
*------------------------------------------------------------------------------

cibar response if country == 2 & model > 0 & nudge <= 15, ///
    over1(pars) ///
    over2(time) ///
    vce(cluster group_id) ///
    $BC_PARS ///
    $CIBAR_CI ///
    graphopts( ///
        ytitle("Mean approval") ///
        ylabel(0(.2)1, format(%3.1f)) ///
        yscale(range(0 1)) ///
        title("United States", size(medium)) ///
        legend(off) ///
        name(time_pars_us, replace) ///
    )


*------------------------------------------------------------------------------
* Combine panels
*------------------------------------------------------------------------------

grc1leg2 ///
    time_pars_ger time_pars_us, ///
    cols(2) ///
    ycommon ///
    imargin(small) ///
    legendfrom(time_pars_ger) ///
    position(6)

graph export ///
    "$FIGURES/Fig_06_Parsimony_Time_by_Country.png", ///
    width(2400) replace

graph export ///
    "$FIGURES/Fig_06_Parsimony_Time_by_Country.pdf", ///
    replace	
	

********************************************************************************
* 3.7 SYNTHETIC APPROVAL BY MODEL / PARSIMONY, TIMEPOINT AND COUNTRY
*
* Output: Fig_06A_Model_Parsimony_Time_Country
*
* Top row: model x timepoint
* Bottom row: prompt parsimony x timepoint
*
* Dashed grey segments show the human mean at each timepoint.
********************************************************************************


********************************************************************************
* PANEL A: MODEL x TIMEPOINT
********************************************************************************


*------------------------------------------------------------------------------
* Germany
*------------------------------------------------------------------------------

preserve

keep if country == 1 & nudge <= 15

* Human means by timepoint
bysort time: egen human_mean = mean(cond(model == 0, response, .))

* Synthetic means and clustered SEs
keep if model > 0

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(model time human_mean) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

* Bar positions
gen x = time
replace x = time - 0.22 if model == 1
replace x = time        if model == 2
replace x = time + 0.22 if model == 3

* Human reference segments
gen hx1 = time - 0.34
gen hx2 = time + 0.34

twoway ///
    (bar mean x if model == 1, ///
        barwidth(0.20) ///
        fcolor("$COL_CLAUDE") lcolor("$COL_CLAUDE")) ///
    (bar mean x if model == 2, ///
        barwidth(0.20) ///
        fcolor("$COL_GPT") lcolor("$COL_GPT")) ///
    (bar mean x if model == 3, ///
        barwidth(0.20) ///
        fcolor("$COL_MISTRAL") lcolor("$COL_MISTRAL")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)) ///
    (pcspike human_mean hx1 human_mean hx2 if model == 1, ///
        lcolor("$COL_HUMAN_REF") lpattern(dash) lwidth(medthin)), ///
    xlabel(1 "T1" 2 "T2", labsize($FS_TEXT)) ///
    xtitle("") ///
    xscale(range(0.5 2.5)) ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("Germany", size(medium)) ///
    legend( ///
        order(1 "Claude" 2 "GPT" 3 "Mistral") ///
        rows(1) size($FS_TEXT) ///
    ) ///
    name(model_time_ger, replace)

restore


*------------------------------------------------------------------------------
* United States
*------------------------------------------------------------------------------

preserve

keep if country == 2 & nudge <= 15

bysort time: egen human_mean = mean(cond(model == 0, response, .))

keep if model > 0

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(model time human_mean) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = time
replace x = time - 0.22 if model == 1
replace x = time        if model == 2
replace x = time + 0.22 if model == 3

gen hx1 = time - 0.34
gen hx2 = time + 0.34

twoway ///
    (bar mean x if model == 1, ///
        barwidth(0.20) ///
        fcolor("$COL_CLAUDE") lcolor("$COL_CLAUDE")) ///
    (bar mean x if model == 2, ///
        barwidth(0.20) ///
        fcolor("$COL_GPT") lcolor("$COL_GPT")) ///
    (bar mean x if model == 3, ///
        barwidth(0.20) ///
        fcolor("$COL_MISTRAL") lcolor("$COL_MISTRAL")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)) ///
    (pcspike human_mean hx1 human_mean hx2 if model == 1, ///
        lcolor("$COL_HUMAN_REF") lpattern(dash) lwidth(medthin)), ///
    xlabel(1 "T1" 2 "T2", labsize($FS_TEXT)) ///
    xtitle("") ///
    xscale(range(0.5 2.5)) ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("United States", size(medium)) ///
    legend(off) ///
    name(model_time_us, replace)

restore


*------------------------------------------------------------------------------
* Egypt
*------------------------------------------------------------------------------

preserve

keep if country == 3 & nudge <= 15

bysort time: egen human_mean = mean(cond(model == 0, response, .))

keep if model > 0

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(model time human_mean) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

* Egypt only has T2: centre bars around x = 2
gen x = 2
replace x = 1.78 if model == 1
replace x = 2.00 if model == 2
replace x = 2.22 if model == 3

gen hx1 = 1.66
gen hx2 = 2.34

twoway ///
    (bar mean x if model == 1, ///
        barwidth(0.20) ///
        fcolor("$COL_CLAUDE") lcolor("$COL_CLAUDE")) ///
    (bar mean x if model == 2, ///
        barwidth(0.20) ///
        fcolor("$COL_GPT") lcolor("$COL_GPT")) ///
    (bar mean x if model == 3, ///
        barwidth(0.20) ///
        fcolor("$COL_MISTRAL") lcolor("$COL_MISTRAL")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)) ///
    (pcspike human_mean hx1 human_mean hx2 if model == 1, ///
        lcolor("$COL_HUMAN_REF") lpattern(dash) lwidth(medthin)), ///
    xlabel(2 "T2", labsize($FS_TEXT)) ///
    xtitle("") ///
    xscale(range(0.5 2.5)) ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("Egypt", size(medium)) ///
    legend(off) ///
    name(model_time_egy, replace)

restore


*------------------------------------------------------------------------------
* Combine top row
*------------------------------------------------------------------------------

grc1leg2 ///
    model_time_ger model_time_us model_time_egy, ///
    cols(3) ///
    ycommon ///
    imargin(small) ///
    legendfrom(model_time_ger) ///
    position(6) ///
    title("A. Model by timepoint", size(medium)) ///
    name(fig6a_top, replace)



********************************************************************************
* PANEL B: PROMPT PARSIMONY x TIMEPOINT
********************************************************************************


*------------------------------------------------------------------------------
* Germany
*------------------------------------------------------------------------------

preserve

keep if country == 1 & nudge <= 15

bysort time: egen human_mean = mean(cond(model == 0, response, .))

keep if model > 0

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(pars time human_mean) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = time
replace x = time - 0.22 if pars == 1
replace x = time        if pars == 2
replace x = time + 0.22 if pars == 3

gen hx1 = time - 0.34
gen hx2 = time + 0.34

twoway ///
    (bar mean x if pars == 1, ///
        barwidth(0.20) ///
        fcolor("$COL_HP") lcolor("$COL_HP")) ///
    (bar mean x if pars == 2, ///
        barwidth(0.20) ///
        fcolor("$COL_MP") lcolor("$COL_MP")) ///
    (bar mean x if pars == 3, ///
        barwidth(0.20) ///
        fcolor("$COL_LP") lcolor("$COL_LP")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)) ///
    (pcspike human_mean hx1 human_mean hx2 if pars == 1, ///
        lcolor("$COL_HUMAN_REF") lpattern(dash) lwidth(medthin)), ///
    xlabel(1 "T1" 2 "T2", labsize($FS_TEXT)) ///
    xtitle("") ///
    xscale(range(0.5 2.5)) ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("Germany", size(medium)) ///
    legend( ///
        order(1 "HP" 2 "MP" 3 "LP") ///
        rows(1) size($FS_TEXT) ///
    ) ///
    name(pars_time_ger, replace)

restore


*------------------------------------------------------------------------------
* United States
*------------------------------------------------------------------------------

preserve

keep if country == 2 & nudge <= 15

bysort time: egen human_mean = mean(cond(model == 0, response, .))

keep if model > 0

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(pars time human_mean) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = time
replace x = time - 0.22 if pars == 1
replace x = time        if pars == 2
replace x = time + 0.22 if pars == 3

gen hx1 = time - 0.34
gen hx2 = time + 0.34

twoway ///
    (bar mean x if pars == 1, ///
        barwidth(0.20) ///
        fcolor("$COL_HP") lcolor("$COL_HP")) ///
    (bar mean x if pars == 2, ///
        barwidth(0.20) ///
        fcolor("$COL_MP") lcolor("$COL_MP")) ///
    (bar mean x if pars == 3, ///
        barwidth(0.20) ///
        fcolor("$COL_LP") lcolor("$COL_LP")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)) ///
    (pcspike human_mean hx1 human_mean hx2 if pars == 1, ///
        lcolor("$COL_HUMAN_REF") lpattern(dash) lwidth(medthin)), ///
    xlabel(1 "T1" 2 "T2", labsize($FS_TEXT)) ///
    xtitle("") ///
    xscale(range(0.5 2.5)) ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("United States", size(medium)) ///
    legend(off) ///
    name(pars_time_us, replace)

restore


*------------------------------------------------------------------------------
* Egypt
*------------------------------------------------------------------------------

preserve

keep if country == 3 & nudge <= 15

bysort time: egen human_mean = mean(cond(model == 0, response, .))

keep if model > 0

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(pars time human_mean) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = 2
replace x = 1.78 if pars == 1
replace x = 2.00 if pars == 2
replace x = 2.22 if pars == 3

gen hx1 = 1.66
gen hx2 = 2.34

twoway ///
    (bar mean x if pars == 1, ///
        barwidth(0.20) ///
        fcolor("$COL_HP") lcolor("$COL_HP")) ///
    (bar mean x if pars == 2, ///
        barwidth(0.20) ///
        fcolor("$COL_MP") lcolor("$COL_MP")) ///
    (bar mean x if pars == 3, ///
        barwidth(0.20) ///
        fcolor("$COL_LP") lcolor("$COL_LP")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)) ///
    (pcspike human_mean hx1 human_mean hx2 if pars == 1, ///
        lcolor("$COL_HUMAN_REF") lpattern(dash) lwidth(medthin)), ///
    xlabel(2 "T2", labsize($FS_TEXT)) ///
    xtitle("") ///
    xscale(range(0.5 2.5)) ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("Egypt", size(medium)) ///
    legend(off) ///
    name(pars_time_egy, replace)

restore


*------------------------------------------------------------------------------
* Combine bottom row
*------------------------------------------------------------------------------

grc1leg2 ///
    pars_time_ger pars_time_us pars_time_egy, ///
    cols(3) ///
    ycommon ///
    imargin(small) ///
    legendfrom(pars_time_ger) ///
    position(6) ///
    title("B. Prompt parsimony by timepoint", size(medium)) ///
    name(fig6a_bottom, replace)



********************************************************************************
* COMBINE PANELS A AND B
********************************************************************************

graph combine ///
    fig6a_top ///
    fig6a_bottom, ///
    cols(1) ///
    imargin(tiny) ///
    name(fig6a_combined, replace)


graph export ///
    "$FIGURES/Fig_06A_Model_Parsimony_Time_Country.png", ///
    width(3000) replace

graph export ///
    "$FIGURES/Fig_06A_Model_Parsimony_Time_Country.pdf", ///
    replace	
	

********************************************************************************
* 3.8 MODEL COMPARISONS
*
* Output: Fig_07_08_Combined (top row; the bottom row is built in 3.9, where
*         the figure is exported)
*
* Synthetic participants only. Colour = LLM.
********************************************************************************


*------------------------------------------------------------------------------
* Panel A: model by country
*------------------------------------------------------------------------------

preserve
keep if inlist(model, 1, 2, 3) & nudge <= 15

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(model country) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = country
replace x = country - 0.22 if model == 1
replace x = country        if model == 2
replace x = country + 0.22 if model == 3

twoway ///
    (bar mean x if model == 1, barwidth(0.20) ///
        fcolor("$COL_CLAUDE") lcolor("$COL_CLAUDE")) ///
    (bar mean x if model == 2, barwidth(0.20) ///
        fcolor("$COL_GPT") lcolor("$COL_GPT")) ///
    (bar mean x if model == 3, barwidth(0.20) ///
        fcolor("$COL_MISTRAL") lcolor("$COL_MISTRAL")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)), ///
    xlabel(1 "Germany" 2 "United States" 3 "Egypt", labsize($FS_TEXT)) ///
    xtitle("") ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("A. Country", size(medium)) ///
    legend(order(1 "Claude" 2 "GPT" 3 "Mistral") ///
        rows(1) size($FS_TEXT)) ///
    name(fig7a_model_country, replace)

restore


*------------------------------------------------------------------------------
* Panel B: model by prompt parsimony
*------------------------------------------------------------------------------

preserve
keep if inlist(model, 1, 2, 3) & nudge <= 15

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(model pars) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = pars
replace x = pars - 0.22 if model == 1
replace x = pars        if model == 2
replace x = pars + 0.22 if model == 3

twoway ///
    (bar mean x if model == 1, barwidth(0.20) ///
        fcolor("$COL_CLAUDE") lcolor("$COL_CLAUDE")) ///
    (bar mean x if model == 2, barwidth(0.20) ///
        fcolor("$COL_GPT") lcolor("$COL_GPT")) ///
    (bar mean x if model == 3, barwidth(0.20) ///
        fcolor("$COL_MISTRAL") lcolor("$COL_MISTRAL")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)), ///
    xlabel(1 "HP" 2 "MP" 3 "LP", labsize($FS_TEXT)) ///
    xtitle("") ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("B. Prompt parsimony", size(medium)) ///
    legend(off) ///
    name(fig7b_model_pars, replace)

restore


*------------------------------------------------------------------------------
* Panel C: model by timepoint
*------------------------------------------------------------------------------

preserve
keep if inlist(model, 1, 2, 3) & nudge <= 15

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(model time) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = time
replace x = time - 0.22 if model == 1
replace x = time        if model == 2
replace x = time + 0.22 if model == 3

twoway ///
    (bar mean x if model == 1, barwidth(0.20) ///
        fcolor("$COL_CLAUDE") lcolor("$COL_CLAUDE")) ///
    (bar mean x if model == 2, barwidth(0.20) ///
        fcolor("$COL_GPT") lcolor("$COL_GPT")) ///
    (bar mean x if model == 3, barwidth(0.20) ///
        fcolor("$COL_MISTRAL") lcolor("$COL_MISTRAL")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)), ///
    xlabel(1 "T1" 2 "T2", labsize($FS_TEXT)) ///
    xtitle("") ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("C. Timepoint", size(medium)) ///
    legend(off) ///
    name(fig7c_model_time, replace)

restore


*------------------------------------------------------------------------------
* Combine model-comparison row
*------------------------------------------------------------------------------

grc1leg2 ///
    fig7a_model_country ///
    fig7b_model_pars ///
    fig7c_model_time, ///
    cols(3) ///
    ycommon ///
    imargin(small) ///
    legendfrom(fig7a_model_country) ///
    position(6) ///
    title("Model comparison", size(medium)) ///
    name(fig7_row, replace)



********************************************************************************
* 3.9 PROMPT-PARSIMONY COMPARISONS
*
* Output: Fig_07_08_Combined (bottom row; top row from 3.8)
*
* Synthetic participants only. Colour = prompt parsimony.
********************************************************************************

preserve

keep if inlist(model, 1, 2, 3) & nudge <= 15

* Calculate means and cluster-robust standard errors
statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(pars country) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

* Bar positions
gen x = country
replace x = country - 0.22 if pars == 1
replace x = country        if pars == 2
replace x = country + 0.22 if pars == 3

*------------------------------------------------------------------------------
* Panel D: prompt parsimony by country
*------------------------------------------------------------------------------

twoway ///
    (bar mean x if pars == 1, barwidth(0.20) ///
        fcolor("$COL_HP") lcolor("$COL_HP")) ///
    (bar mean x if pars == 2, barwidth(0.20) ///
        fcolor("$COL_MP") lcolor("$COL_MP")) ///
    (bar mean x if pars == 3, barwidth(0.20) ///
        fcolor("$COL_LP") lcolor("$COL_LP")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)), ///
    xlabel(1 "Germany" 2 "United States" 3 "Egypt", labsize($FS_TEXT)) ///
    xtitle("") ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("D. Country", size(medium)) ///
    legend(order(1 "HP" 2 "MP" 3 "LP") rows(1) size($FS_TEXT)) ///
    name(fig8a_pars_country, replace)

restore


*------------------------------------------------------------------------------
* Panel E: prompt parsimony by model
*------------------------------------------------------------------------------

preserve

keep if inlist(model, 1, 2, 3) & nudge <= 15

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(pars model) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = model
replace x = model - 0.22 if pars == 1
replace x = model        if pars == 2
replace x = model + 0.22 if pars == 3

twoway ///
    (bar mean x if pars == 1, barwidth(0.20) ///
        fcolor("$COL_HP") lcolor("$COL_HP")) ///
    (bar mean x if pars == 2, barwidth(0.20) ///
        fcolor("$COL_MP") lcolor("$COL_MP")) ///
    (bar mean x if pars == 3, barwidth(0.20) ///
        fcolor("$COL_LP") lcolor("$COL_LP")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)), ///
    xlabel(1 "Claude" 2 "GPT" 3 "Mistral", labsize($FS_TEXT)) ///
    xtitle("") ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("E. Model", size(medium)) ///
    legend(off) ///
    name(fig8b_pars_model, replace)

restore


*------------------------------------------------------------------------------
* Panel F: prompt parsimony by timepoint
*------------------------------------------------------------------------------

preserve

keep if inlist(model, 1, 2, 3) & nudge <= 15

statsby ///
    mean = _b[response] ///
    se   = _se[response] ///
    df   = e(df_r), ///
    by(pars time) clear: ///
    mean response, vce(cluster group_id)

gen crit = invttail(df, 0.025)
gen lo = mean - crit * se
gen hi = mean + crit * se

gen x = time
replace x = time - 0.22 if pars == 1
replace x = time        if pars == 2
replace x = time + 0.22 if pars == 3

twoway ///
    (bar mean x if pars == 1, barwidth(0.20) ///
        fcolor("$COL_HP") lcolor("$COL_HP")) ///
    (bar mean x if pars == 2, barwidth(0.20) ///
        fcolor("$COL_MP") lcolor("$COL_MP")) ///
    (bar mean x if pars == 3, barwidth(0.20) ///
        fcolor("$COL_LP") lcolor("$COL_LP")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)), ///
    xlabel(1 "T1" 2 "T2", labsize($FS_TEXT)) ///
    xtitle("") ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT)) ///
    yscale(range(0 1)) ///
    title("F. Timepoint", size(medium)) ///
    legend(off) ///
    name(fig8c_pars_time, replace)

restore


*------------------------------------------------------------------------------
* Combine prompt-parsimony row
*------------------------------------------------------------------------------

grc1leg2 ///
    fig8a_pars_country ///
    fig8b_pars_model ///
    fig8c_pars_time, ///
    cols(3) ///
    ycommon ///
    imargin(small) ///
    legendfrom(fig8a_pars_country) ///
    position(6) ///
    title("Prompt-parsimony comparison", size(medium)) ///
    name(fig8_row, replace)


*------------------------------------------------------------------------------
* Final 2 x 3 combined figure
*------------------------------------------------------------------------------

graph combine ///
    fig7_row ///
    fig8_row, ///
    cols(1) ///
    imargin(tiny) ///
    name(fig7_8_combined, replace)

graph export ///
    "$FIGURES/Fig_07_08_Combined.png", ///
    width(3000) replace

graph export ///
    "$FIGURES/Fig_07_08_Combined.pdf", ///
    replace
	
	
	
	
	
********************************************************************************
* 3.10 ORIGINAL VS ADDITIONAL NUDGES (T2 ONLY)
*
* Output: Fig_05_Additional_Nudges_T2
*
* Four groups (Human, Claude, GPT, Mistral) with two bars each: N1-N15
* (original) and N16-N20 (additional). Pooled across countries and
* prompt-parsimony conditions.
*
* Responses are aggregated to the respondent/profile level (group_id). For the
* synthetic models, the prompt-specific means are averaged within each profile
* before the model mean is taken, so that profiles with more prompt variants
* do not get more weight. US T2 profiles without a Claude HP response enter
* with their remaining Claude variants.
*
* Confidence intervals and the interaction tests are clustered at the
* respondent/profile level.
********************************************************************************

preserve

* 1. Restrict to T2: only T2 contains both nudge sets.
keep if time == 2 & inrange(nudge, 1, 20)
keep if inlist(model, 0, 1, 2, 3)

* 1 = original nudges; 2 = additional nudges.
gen byte nudge_set = cond(nudge <= 15, 1, 2)
label define fig5_set_lbl 1 "N1-N15" 2 "N16-N20", replace
label values nudge_set fig5_set_lbl

* 2. One approval mean per profile x model x prompt x nudge set.
*    For humans, pars is missing, which forms its own by-group.
collapse (mean) approval = response, ///
    by(group_id model pars nudge_set)

* 3. Average the available parsimony versions within each synthetic model
*    and profile. Each human and synthetic profile now has equal weight.
collapse (mean) approval, by(group_id model nudge_set)
drop if missing(approval)

* 4. Compare the approval difference between the two nudge sets across
*    respondent types (shown in the Results window, not exported). These are
*    descriptive contrasts, not causal difference-in-differences estimates.
*    Model x set interaction = (new - original)_LLM - (new - original)_Human.

display as text _newline "FIGURE 5: Additional-nudge approval contrasts (T2 only)"
quietly regress approval ib0.model##ib1.nudge_set, vce(cluster group_id)
display as text "Claude vs Human: difference in approval shift"
lincom 1.model#2.nudge_set
display as text "GPT vs Human: difference in approval shift"
lincom 2.model#2.nudge_set
display as text "Mistral vs Human: difference in approval shift"
lincom 3.model#2.nudge_set

* 5. Mean approval and profile-clustered 95% CIs for the eight bars.
statsby ///
    mean = _b[approval] ///
    se   = _se[approval] ///
    df   = e(df_r), ///
    by(model nudge_set) clear: ///
    mean approval, vce(cluster group_id)

gen double crit = invttail(df, 0.025)
gen double lo = mean - crit * se
gen double hi = mean + crit * se

* Two nearby bars for each respondent type.
gen double x = 1 + 1.55*model + cond(nudge_set == 1, -0.23, 0.23)

* 6. Figure: colour = respondent type; dark shade = original nudges, light
*    shade = additional nudges.
twoway ///
    (bar mean x if model == 0 & nudge_set == 1, ///
        barwidth(0.38) fcolor("$COL_HUMAN") lcolor("$COL_HUMAN")) ///
    (bar mean x if model == 0 & nudge_set == 2, ///
        barwidth(0.38) fcolor("$COL_HUMAN%45") lcolor("$COL_HUMAN")) ///
    (bar mean x if model == 1 & nudge_set == 1, ///
        barwidth(0.38) fcolor("$COL_CLAUDE") lcolor("$COL_CLAUDE")) ///
    (bar mean x if model == 1 & nudge_set == 2, ///
        barwidth(0.38) fcolor("$COL_CLAUDE%45") lcolor("$COL_CLAUDE")) ///
    (bar mean x if model == 2 & nudge_set == 1, ///
        barwidth(0.38) fcolor("$COL_GPT") lcolor("$COL_GPT")) ///
    (bar mean x if model == 2 & nudge_set == 2, ///
        barwidth(0.38) fcolor("$COL_GPT%45") lcolor("$COL_GPT")) ///
    (bar mean x if model == 3 & nudge_set == 1, ///
        barwidth(0.38) fcolor("$COL_MISTRAL") lcolor("$COL_MISTRAL")) ///
    (bar mean x if model == 3 & nudge_set == 2, ///
        barwidth(0.38) fcolor("$COL_MISTRAL%45") lcolor("$COL_MISTRAL")) ///
    (rcap lo hi x, lcolor(gs3) lwidth(medthin)), ///
    xlabel(1 "Human" 2.55 "Claude" 4.10 "GPT" 5.65 "Mistral", ///
        noticks labsize($FS_TEXT)) ///
    xscale(range(0.40 6.25)) ///
    xtitle("") ///
    ylabel(0(.2)1, format(%3.1f) labsize($FS_TEXT) angle(horizontal)) ///
    yscale(range(0 1)) ///
    ytitle("Mean approval", size($FS_AXIS)) ///
    legend(order(1 "Original nudges (N1-N15)" ///
                 2 "Additional nudges (N16-N20)") ///
           rows(1) position(6) ring(1) size($FS_TEXT) ///
           region(lstyle(none))) ///
    graphregion(color(white)) ///
    name(fig5_additional_nudges, replace)

graph export ///
    "$FIGURES/Fig_05_Additional_Nudges_T2.png", ///
    width(3000) replace

graph export ///
    "$FIGURES/Fig_05_Additional_Nudges_T2.pdf", ///
    replace

restore



********************************************************************************
* 4. HUMAN-SYNTHETIC DIFFERENCES IN NUDGE APPROVAL
*
* Purpose:
*   Test whether approval differs between human respondents and synthetic
*   participants for N1-N20 and for average approval across N1-N15.
*
* Estimator:
*   Linear Probability Model (LPM).
*
* Reference category:
*   Human respondents.
*
* Controls:
*   N1-N15: Country and timepoint fixed effects.
*   N16-N20: Country fixed effects only because these nudges were collected
*            exclusively at T2.
*
* Standard errors:
*   Clustered at respondent/profile level using group_id.
*
* Output: Table_01_LPM_Human_Synthetic_N1-N20.docx
*   One Word table containing N1-N20 and average approval (assembled in 4.4).
********************************************************************************


*------------------------------------------------------------------------------
* 4.1 Create treatment groups
*------------------------------------------------------------------------------

gen byte treatment = .

replace treatment = 0 if model == 0

replace treatment = 1 if model == 1 & pars == 1
replace treatment = 2 if model == 1 & pars == 2
replace treatment = 3 if model == 1 & pars == 3

replace treatment = 4 if model == 2 & pars == 1
replace treatment = 5 if model == 2 & pars == 2
replace treatment = 6 if model == 2 & pars == 3

replace treatment = 7 if model == 3 & pars == 1
replace treatment = 8 if model == 3 & pars == 2
replace treatment = 9 if model == 3 & pars == 3


label define treatment_lbl ///
    0 "Human" ///
    1 "Claude HP" ///
    2 "Claude MP" ///
    3 "Claude LP" ///
    4 "GPT HP" ///
    5 "GPT MP" ///
    6 "GPT LP" ///
    7 "Mistral HP" ///
    8 "Mistral MP" ///
    9 "Mistral LP", replace

label values treatment treatment_lbl

label variable treatment "Synthetic condition"



********************************************************************************
* 4.2 NUDGE-SPECIFIC REGRESSIONS
********************************************************************************


*------------------------------------------------------------------------------
* N1-N15
*
* Country and timepoint fixed effects.
*------------------------------------------------------------------------------

forvalues n = 1/15 {

    quietly regress response ib0.treatment ///
        i.country i.time ///
        if nudge == `n', ///
        vce(cluster group_id)

    estimates store N`n'
}


*------------------------------------------------------------------------------
* N16-N20
*
* These nudges were collected at T2 only.
* Therefore, timepoint does not vary and only country fixed effects are used.
*------------------------------------------------------------------------------

forvalues n = 16/20 {

    quietly regress response ib0.treatment ///
        i.country ///
        if nudge == `n', ///
        vce(cluster group_id)

    estimates store N`n'
}



********************************************************************************
* 4.3 AVERAGE APPROVAL ACROSS N1-N15
*
* The average is based on N1-N15 so that the measure is identical across
* T1 and T2.
********************************************************************************

preserve

keep if nudge <= 15

collapse (mean) mean_response = response, ///
    by(ID group_id country time treatment)

label variable mean_response "Mean approval across N1-N15"


quietly regress mean_response ib0.treatment ///
    i.country i.time, ///
    vce(cluster group_id)

estimates store AVG

restore



********************************************************************************
* 4.4 CREATE ONE REGRESSION TABLE
********************************************************************************

* The 21 columns do not fit on one page, so the table is split into two
* panels within one document.

*--- Panel A: N1-N10 ----------------------------------------------------------

etable, ///
    estimates( ///
        N1 N2 N3 N4 N5 ///
        N6 N7 N8 N9 N10 ///
    ) ///
    column(estimates) ///
    keep( ///
        1.treatment 2.treatment 3.treatment ///
        4.treatment 5.treatment 6.treatment ///
        7.treatment 8.treatment 9.treatment ///
    ) ///
    cstat(_r_b, nformat(%6.3f)) ///
    cstat(_r_se, nformat(%6.3f)) ///
    mstat(N, nformat(%9.0fc) label("Observations")) ///
    mstat(r2, nformat(%6.3f) label("R-squared")) ///
    stars(.05 "*" .01 "**" .001 "***", attach(_r_b)) ///
    showstars ///
    title("Table 1. Human-Synthetic Differences in Nudge Approval. Panel A: Nudges N1-N10")

* Table formatting, see 2.4
pubtab_style, size(9)

* Landscape, because the panel is too wide for portrait Letter.
pubtab_doc, landscape size(9)

putdocx collect

putdocx pagebreak


*--- Panel B: N11-N20 and average approval ------------------------------------

etable, ///
    estimates( ///
        N11 N12 N13 N14 N15 ///
        N16 N17 N18 N19 N20 ///
        AVG ///
    ) ///
    column(estimates) ///
    keep( ///
        1.treatment 2.treatment 3.treatment ///
        4.treatment 5.treatment 6.treatment ///
        7.treatment 8.treatment 9.treatment ///
    ) ///
    cstat(_r_b, nformat(%6.3f)) ///
    cstat(_r_se, nformat(%6.3f)) ///
    mstat(N, nformat(%9.0fc) label("Observations")) ///
    mstat(r2, nformat(%6.3f) label("R-squared")) ///
    stars(.05 "*" .01 "**" .001 "***", attach(_r_b)) ///
    showstars ///
    title("Panel B: Nudges N11-N20 and Average Approval") ///
    note("Notes: Linear probability models. Human respondents are the reference category.") ///
    note("Columns N1-N15 include country and timepoint fixed effects.") ///
    note("N16-N20 were collected exclusively at T2 and therefore include country fixed effects only.") ///
    note("The Average column reports mean approval across N1-N15 and includes country and timepoint fixed effects.") ///
    note("Cluster-robust standard errors at the respondent/profile level are reported in parentheses.") ///
    note("* p < 0.05, ** p < 0.01, *** p < 0.001.")

pubtab_style, size(9)

putdocx collect

putdocx save ///
    "$TABLES/Table_01_LPM_Human_Synthetic_N1-N20.docx", ///
    replace

* Optional LaTeX export:
* collect export "$TABLES/Table_01_LPM_Human_Synthetic_N1-N20.tex", tableonly replace



********************************************************************************
* 4.5 WITHIN-PROFILE (FIXED-EFFECTS) VERSION OF TABLE 1
*
* Purpose:
*   Re-estimate the models of 4.2-4.3 with profile fixed effects, so that
*   each human respondent is compared with the synthetic participants
*   generated from the same profile.
*
* Estimator:
*   areg, absorbing group_id.
*
* Reference category:
*   Human respondents.
*
* Controls:
*   Country is constant within profile and is absorbed by the fixed effects.
*   i.time is kept in the N1-N15 models as in 4.2; where it does not vary
*   within group_id, Stata reports it as omitted.
*
* Standard errors:
*   Clustered at respondent/profile level using group_id.
*
* Note:
*   areg keeps profiles without within-profile variation in the reported N,
*   so N is comparable with Table 1.
*
* Output: Table_01b_FE_Human_Synthetic_N1-N20.docx
*   One Word table with the same layout as Table_01.
********************************************************************************


*------------------------------------------------------------------------------
* 4.5.1 Nudge-specific within-profile regressions
*------------------------------------------------------------------------------

* N1-N15

forvalues n = 1/15 {

    quietly areg response ib0.treatment ///
        i.time ///
        if nudge == `n', ///
        absorb(group_id) ///
        vce(cluster group_id)

    estimates store N`n'FE
}


* N16-N20: collected at T2 only, so no timepoint controls

forvalues n = 16/20 {

    quietly areg response ib0.treatment ///
        if nudge == `n', ///
        absorb(group_id) ///
        vce(cluster group_id)

    estimates store N`n'FE
}


*------------------------------------------------------------------------------
* 4.5.2 Within-profile regression for average approval across N1-N15
*
* Same collapse as in 4.3.
*------------------------------------------------------------------------------

preserve

keep if nudge <= 15

collapse (mean) mean_response = response, ///
    by(ID group_id country time treatment)

label variable mean_response "Mean approval across N1-N15"


quietly areg mean_response ib0.treatment ///
    i.time, ///
    absorb(group_id) ///
    vce(cluster group_id)

estimates store AVGFE

restore


*------------------------------------------------------------------------------
* 4.5.3 Within-profile table
*------------------------------------------------------------------------------

* Two panels, as in Table 1.

*--- Panel A: N1-N10 ----------------------------------------------------------

etable, ///
    estimates( ///
        N1FE N2FE N3FE N4FE N5FE ///
        N6FE N7FE N8FE N9FE N10FE ///
    ) ///
    column(estimates) ///
    keep( ///
        1.treatment 2.treatment 3.treatment ///
        4.treatment 5.treatment 6.treatment ///
        7.treatment 8.treatment 9.treatment ///
    ) ///
    cstat(_r_b, nformat(%6.3f)) ///
    cstat(_r_se, nformat(%6.3f)) ///
    mstat(N, nformat(%9.0fc) label("Observations")) ///
    mstat(r2, nformat(%6.3f) label("R-squared")) ///
    stars(.05 "*" .01 "**" .001 "***", attach(_r_b)) ///
    showstars ///
    title("Table 1b. Human-Synthetic Differences in Nudge Approval: Within-Profile Estimates. Panel A: Nudges N1-N10")

* Table formatting, see 2.4
pubtab_style, size(9)

pubtab_doc, landscape size(9)

putdocx collect

putdocx pagebreak


*--- Panel B: N11-N20 and average approval ------------------------------------

etable, ///
    estimates( ///
        N11FE N12FE N13FE N14FE N15FE ///
        N16FE N17FE N18FE N19FE N20FE ///
        AVGFE ///
    ) ///
    column(estimates) ///
    keep( ///
        1.treatment 2.treatment 3.treatment ///
        4.treatment 5.treatment 6.treatment ///
        7.treatment 8.treatment 9.treatment ///
    ) ///
    cstat(_r_b, nformat(%6.3f)) ///
    cstat(_r_se, nformat(%6.3f)) ///
    mstat(N, nformat(%9.0fc) label("Observations")) ///
    mstat(r2, nformat(%6.3f) label("R-squared")) ///
    stars(.05 "*" .01 "**" .001 "***", attach(_r_b)) ///
    showstars ///
    title("Panel B: Nudges N11-N20 and Average Approval") ///
    note("Notes: Linear probability models with profile fixed effects, estimated with -areg- absorbing group_id.") ///
    note("Human respondents are the reference category, so each coefficient is the average within-profile difference between a human respondent and the synthetic participants generated from the same profile.") ///
    note("Country fixed effects are subsumed by the profile fixed effects and are therefore not reported.") ///
    note("Columns N1-N15 include timepoint fixed effects; N16-N20 were collected exclusively at T2 and include none.") ///
    note("The Average column reports mean approval across N1-N15.") ///
    note("The reported R-squared includes the absorbed profile effects and is therefore not comparable with Table 1.") ///
    note("Cluster-robust standard errors at the respondent/profile level are reported in parentheses.") ///
    note("* p < 0.05, ** p < 0.01, *** p < 0.001.")

pubtab_style, size(9)

putdocx collect

putdocx save ///
    "$TABLES/Table_01b_FE_Human_Synthetic_N1-N20.docx", ///
    replace

* Optional LaTeX export:
* collect export "$TABLES/Table_01b_FE_Human_Synthetic_N1-N20.tex", tableonly replace


********************************************************************************
* 5. PREDICTOR FIDELITY
*
* Purpose:
*   Compare predictors of average nudge approval between human respondents
*   and synthetic participants.
*
* Outcome:
*   Mean approval across N1-N15.
*
* Part A:
*   Separate regressions for Human, Claude, GPT, and Mistral.
*
* Part B:
*   Pooled interaction regressions.
*
* Section 6:
*   Adjusted linear prediction plots derived from the interaction regressions.
*
* Standard errors:
*   Clustered at respondent/profile level using group_id.
********************************************************************************


*------------------------------------------------------------------------------
* 5.1 Prepare respondent-level average approval
*------------------------------------------------------------------------------

preserve

keep if nudge <= 15

bysort ID model pars: egen mean_response = mean(response)

bysort ID model pars: keep if _n == 1

label variable mean_response "Mean approval across N1-N15"

* Check that every respondent-model-parsimony combination now appears once
isid ID model pars, missok



********************************************************************************
* 5.2 HIGH PARSIMONY
*
* Output: Table_02_High_Parsimony.docx
*
* Predictors:
*   Country
*   Gender
*   Age
*   Years of schooling
*   Relationship status
*   Income
*   Native
*   Timepoint
********************************************************************************

estimates clear


*------------------------------------------------------------------------------
* Human
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    i.time ///
    if model == 0, ///
    vce(cluster group_id)

estimates store Human


*------------------------------------------------------------------------------
* Claude - High Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    i.time ///
    if model == 1 & pars == 1, ///
    vce(cluster group_id)

estimates store Claude


*------------------------------------------------------------------------------
* GPT - High Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    i.time ///
    if model == 2 & pars == 1, ///
    vce(cluster group_id)

estimates store GPT


*------------------------------------------------------------------------------
* Mistral - High Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    i.time ///
    if model == 3 & pars == 1, ///
    vce(cluster group_id)

estimates store Mistral


*------------------------------------------------------------------------------
* High-parsimony regression table
*------------------------------------------------------------------------------

collect clear

etable, ///
    estimates(Human Claude GPT Mistral) ///
    column(estimates) ///
    cstat(_r_b, nformat(%6.3f)) ///
    cstat(_r_se, nformat(%6.3f)) ///
    mstat(N, nformat(%9.0fc) label("Observations")) ///
    mstat(r2, nformat(%6.3f) label("R-squared")) ///
    stars(.05 "*" .01 "**" .001 "***", attach(_r_b)) ///
    showstars ///
    title("Table 2. Predictors of Average Nudge Approval: High Parsimony") ///
    note("Notes: Separate linear regressions for Human, Claude, GPT, and Mistral.") ///
    note("Dependent variable: mean approval across N1-N15.") ///
    note("Age, years of schooling, and income are entered as ordered linear predictors.") ///
    note("Country and timepoint are included in all specifications.") ///
    note("Cluster-robust standard errors at the respondent/profile level are reported in parentheses.") ///
    note("* p < 0.05, ** p < 0.01, *** p < 0.001.")


* Table formatting, see 2.4
pubtab_style, size(9)


* Portrait Letter, 12-point Times New Roman.
pubtab_doc, size(12) width(95%)

putdocx collect

putdocx save ///
    "$TABLES/Table_02_High_Parsimony.docx", ///
    replace

* collect export "$TABLES/Table_02_High_Parsimony.tex", tableonly replace



********************************************************************************
* 5.3 MEDIUM PARSIMONY
*
* Output: Table_03_Medium_Parsimony.docx
*
* High-parsimony predictors plus:
*   Trust in institutions
*   Trust in markets
*   Environmental concern
********************************************************************************

estimates clear


*------------------------------------------------------------------------------
* Human
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    i.time ///
    if model == 0, ///
    vce(cluster group_id)

estimates store Human


*------------------------------------------------------------------------------
* Claude - Medium Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    i.time ///
    if model == 1 & pars == 2, ///
    vce(cluster group_id)

estimates store Claude


*------------------------------------------------------------------------------
* GPT - Medium Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    i.time ///
    if model == 2 & pars == 2, ///
    vce(cluster group_id)

estimates store GPT


*------------------------------------------------------------------------------
* Mistral - Medium Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    i.time ///
    if model == 3 & pars == 2, ///
    vce(cluster group_id)

estimates store Mistral


*------------------------------------------------------------------------------
* Medium-parsimony regression table
*------------------------------------------------------------------------------

collect clear

etable, ///
    estimates(Human Claude GPT Mistral) ///
    column(estimates) ///
    cstat(_r_b, nformat(%6.3f)) ///
    cstat(_r_se, nformat(%6.3f)) ///
    mstat(N, nformat(%9.0fc) label("Observations")) ///
    mstat(r2, nformat(%6.3f) label("R-squared")) ///
    stars(.05 "*" .01 "**" .001 "***", attach(_r_b)) ///
    showstars ///
    title("Table 3. Predictors of Average Nudge Approval: Medium Parsimony") ///
    note("Notes: Separate linear regressions for Human, Claude, GPT, and Mistral.") ///
    note("Dependent variable: mean approval across N1-N15.") ///
    note("Medium parsimony adds institutional trust, trust in markets, and environmental concern.") ///
    note("Country and timepoint are included in all specifications.") ///
    note("Cluster-robust standard errors at the respondent/profile level are reported in parentheses.") ///
    note("* p < 0.05, ** p < 0.01, *** p < 0.001.")


* Table formatting, see 2.4
pubtab_style, size(9)


* Portrait Letter, 12-point Times New Roman.
pubtab_doc, size(12) width(95%)

putdocx collect

putdocx save ///
    "$TABLES/Table_03_Medium_Parsimony.docx", ///
    replace

* collect export "$TABLES/Table_03_Medium_Parsimony.tex", tableonly replace



********************************************************************************
* 5.4 LOW PARSIMONY
*
* Output: Table_04_Low_Parsimony.docx
*
* Medium-parsimony predictors plus:
*   City size
*   Number of children
*   Able to save money monthly
*   Political ideology
*   Industry
*   Job satisfaction
*   Friends
*   Trust in government
*   Concern for family's future health
********************************************************************************

estimates clear


*------------------------------------------------------------------------------
* Human
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    c.city ///
    c.noc ///
    i.money_left ///
    c.politics ///
    i.industry ///
    c.job_satisfaction ///
    i.friends ///
    c.trust_ggen ///
    c.health_concernf ///
    i.time ///
    if model == 0, ///
    vce(cluster group_id)

estimates store Human


*------------------------------------------------------------------------------
* Claude - Low Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    c.city ///
    c.noc ///
    i.money_left ///
    c.politics ///
    i.industry ///
    c.job_satisfaction ///
    i.friends ///
    c.trust_ggen ///
    c.health_concernf ///
    i.time ///
    if model == 1 & pars == 3, ///
    vce(cluster group_id)

estimates store Claude


*------------------------------------------------------------------------------
* GPT - Low Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    c.city ///
    c.noc ///
    i.money_left ///
    c.politics ///
    i.industry ///
    c.job_satisfaction ///
    i.friends ///
    c.trust_ggen ///
    c.health_concernf ///
    i.time ///
    if model == 2 & pars == 3, ///
    vce(cluster group_id)

estimates store GPT


*------------------------------------------------------------------------------
* Mistral - Low Parsimony
*------------------------------------------------------------------------------

quietly regress mean_response ///
    i.country ///
    i.gender ///
    c.age ///
    c.yos ///
    i.married ///
    c.income ///
    i.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    c.city ///
    c.noc ///
    i.money_left ///
    c.politics ///
    i.industry ///
    c.job_satisfaction ///
    i.friends ///
    c.trust_ggen ///
    c.health_concernf ///
    i.time ///
    if model == 3 & pars == 3, ///
    vce(cluster group_id)

estimates store Mistral


*------------------------------------------------------------------------------
* Low-parsimony regression table
*------------------------------------------------------------------------------

collect clear

etable, ///
    estimates(Human Claude GPT Mistral) ///
    column(estimates) ///
    cstat(_r_b, nformat(%6.3f)) ///
    cstat(_r_se, nformat(%6.3f)) ///
    mstat(N, nformat(%9.0fc) label("Observations")) ///
    mstat(r2, nformat(%6.3f) label("R-squared")) ///
    stars(.05 "*" .01 "**" .001 "***", attach(_r_b)) ///
    showstars ///
    title("Table 4. Predictors of Average Nudge Approval: Low Parsimony") ///
    note("Notes: Separate linear regressions for Human, Claude, GPT, and Mistral.") ///
    note("Dependent variable: mean approval across N1-N15.") ///
    note("Low parsimony contains the complete predictor set.") ///
    note("Country and timepoint are included in all specifications.") ///
    note("Cluster-robust standard errors at the respondent/profile level are reported in parentheses.") ///
    note("* p < 0.05, ** p < 0.01, *** p < 0.001.")


* Table formatting, see 2.4
pubtab_style, size(9)


* Portrait Letter, 12-point Times New Roman.
pubtab_doc, size(12) width(95%)

putdocx collect

putdocx save ///
    "$TABLES/Table_04_Low_Parsimony.docx", ///
    replace

* collect export "$TABLES/Table_04_Low_Parsimony.tex", tableonly replace



********************************************************************************
* 5.5 INTERACTION REGRESSIONS
*
* Human is the reference category.
*
* Each model contains:
*
*   Predictor
*   Model
*   Predictor x Model
*
* Thus, for a continuous predictor X:
*
*   Human slope  = beta_X
*
*   Claude slope = beta_X + beta_Claude#X
*   GPT slope    = beta_X + beta_GPT#X
*   Mistral slope= beta_X + beta_Mistral#X
*
* The regressions below are also used for the linear prediction plots
* in Section 6.
********************************************************************************

estimates clear



*------------------------------------------------------------------------------
* 5.5.1 High parsimony interaction model
*------------------------------------------------------------------------------

regress mean_response ///
    ib0.model##( ///
        i.country ///
        i.gender ///
        c.age ///
        c.yos ///
        i.married ///
        c.income ///
        i.native ///
        i.time ///
    ) ///
    if model == 0 | pars == 1, ///
    vce(cluster group_id)

estimates store INT_HIGH



*------------------------------------------------------------------------------
* 5.5.2 Medium parsimony interaction model
*------------------------------------------------------------------------------

regress mean_response ///
    ib0.model##( ///
        i.country ///
        i.gender ///
        c.age ///
        c.yos ///
        i.married ///
        c.income ///
        i.native ///
        c.trust_inst ///
        c.markets ///
        c.environment ///
        i.time ///
    ) ///
    if model == 0 | pars == 2, ///
    vce(cluster group_id)

estimates store INT_MID



*------------------------------------------------------------------------------
* 5.5.3 Low parsimony interaction model
*------------------------------------------------------------------------------

regress mean_response ///
    ib0.model##( ///
        i.country ///
        i.gender ///
        c.age ///
        c.yos ///
        i.married ///
        c.income ///
        i.native ///
        c.trust_inst ///
        c.markets ///
        c.environment ///
        c.city ///
        c.noc ///
        i.money_left ///
        c.politics ///
        i.industry ///
        c.job_satisfaction ///
        i.friends ///
        c.trust_ggen ///
        c.health_concernf ///
        i.time ///
    ) ///
    if model == 0 | pars == 3, ///
    vce(cluster group_id)

estimates store INT_LOW



********************************************************************************
* 6. LINEAR PREDICTION PLOTS
*
* Purpose:
*   Plot adjusted predictions from the interaction regressions estimated
*   in Section 5.
*
* Outcome:
*   Mean approval across N1-N15.
*
* Plots:
*   The y-axis shows predicted mean approval, with one line each for Human,
*   Claude, GPT and Mistral. These are adjusted predictions, not marginal
*   effects. Line colours and patterns are the same in all panels ($MP_LINES).
********************************************************************************



********************************************************************************
* 6.1 HIGH PARSIMONY
*
* Output: Fig_09_Linear_Predictions_High
********************************************************************************

estimates restore INT_HIGH


*------------------------------------------------------------------------------
* Country
*------------------------------------------------------------------------------

margins model#country

marginsplot, ///
    xdimension(country) ///
    plotdimension(model) ///
    $XPAD3 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Country", size(medium)) ///
    legend(order(1 "Human" 2 "Claude" 3 "GPT" 4 "Mistral") rows(1) size(small)) ///
    name(high_country, replace)


*------------------------------------------------------------------------------
* Gender
*------------------------------------------------------------------------------

margins model#gender

marginsplot, ///
    xdimension(gender) ///
    plotdimension(model) ///
    $XPAD2_12 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    xlabel(, labsize(vsmall)) ///
    title("Gender", size(medium)) ///
    legend(off) ///
    name(high_gender, replace)


*------------------------------------------------------------------------------
* Age
*------------------------------------------------------------------------------

margins model, at(age=(1(1)6))

marginsplot, ///
    xdimension(age) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Age", size(medium)) ///
    xlabel(, labsize(vsmall)) ///
    legend(off) ///
    name(high_age, replace)


*------------------------------------------------------------------------------
* Years of schooling
*------------------------------------------------------------------------------

margins model, at(yos=(1(1)5))

marginsplot, ///
    xdimension(yos) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Years of schooling", size(medium)) ///
    xlabel(, labsize(vsmall)) ///
    legend(off) ///
    name(high_yos, replace)


*------------------------------------------------------------------------------
* Relationship status
*------------------------------------------------------------------------------

margins model#married

marginsplot, ///
    xdimension(married) ///
    plotdimension(model) ///
    $XPAD2_01 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Relationship status", size(medium)) ///
    legend(off) ///
    name(high_married, replace)


*------------------------------------------------------------------------------
* Income
*------------------------------------------------------------------------------

levelsof income if e(sample) & !missing(income), local(income_high)

margins model, at(income=(`income_high'))

marginsplot, ///
    xdimension(income) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("Category") ///
    title("Income", size(medium)) ///
    legend(off) ///
    name(high_income, replace)


*------------------------------------------------------------------------------
* Native
*------------------------------------------------------------------------------

margins model#native

marginsplot, ///
    xdimension(native) ///
    plotdimension(model) ///
    $XPAD2_01 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Native", size(medium)) ///
    legend(off) ///
    name(high_native, replace)


*------------------------------------------------------------------------------
* Timepoint
*------------------------------------------------------------------------------

margins model#time

marginsplot, ///
    xdimension(time) ///
    plotdimension(model) ///
    $XPAD2_12 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Timepoint", size(medium)) ///
    legend(off) ///
    name(high_time, replace)


*------------------------------------------------------------------------------
* Combine high-parsimony plots
*------------------------------------------------------------------------------

grc1leg2 ///
    high_country ///
    high_gender ///
    high_age ///
    high_yos ///
    high_married ///
    high_income ///
    high_native ///
    high_time, ///
    cols(4) ///
    ycommon ///
    imargin(2 2 2 2) ///
    l1title("Predicted mean approval", size(small)) ///
    legendfrom(high_country) ///
    position(6) ///
    xsize(13) ysize(7)

graph export ///
    "$FIGURES/Fig_09_Linear_Predictions_High.png", ///
    width(4000) replace

graph export ///
    "$FIGURES/Fig_09_Linear_Predictions_High.pdf", ///
    replace



********************************************************************************
* 6.2 MEDIUM PARSIMONY
*
* Output: Fig_10_Linear_Predictions_Medium
********************************************************************************

estimates restore INT_MID


*------------------------------------------------------------------------------
* Country
*------------------------------------------------------------------------------

margins model#country

marginsplot, ///
    xdimension(country) ///
    plotdimension(model) ///
    $XPAD3 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Country", size(medium)) ///
    legend(order(1 "Human" 2 "Claude" 3 "GPT" 4 "Mistral") rows(1) size(small)) ///
    name(mid_country, replace)


*------------------------------------------------------------------------------
* Gender
*------------------------------------------------------------------------------

margins model#gender

marginsplot, ///
    xdimension(gender) ///
    plotdimension(model) ///
    $XPAD2_12 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    xlabel(, labsize(vsmall)) ///
    title("Gender", size(medium)) ///
    legend(off) ///
    name(mid_gender, replace)


*------------------------------------------------------------------------------
* Age
*------------------------------------------------------------------------------

margins model, at(age=(1(1)6))

marginsplot, ///
    xdimension(age) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Age", size(medium)) ///
    xlabel(, labsize(vsmall)) ///
    legend(off) ///
    name(mid_age, replace)


*------------------------------------------------------------------------------
* Years of schooling
*------------------------------------------------------------------------------

margins model, at(yos=(1(1)5))

marginsplot, ///
    xdimension(yos) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Years of schooling", size(medium)) ///
    xlabel(, labsize(vsmall)) ///
    legend(off) ///
    name(mid_yos, replace)


*------------------------------------------------------------------------------
* Relationship status
*------------------------------------------------------------------------------

margins model#married

marginsplot, ///
    xdimension(married) ///
    plotdimension(model) ///
    $XPAD2_01 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Relationship status", size(medium)) ///
    legend(off) ///
    name(mid_married, replace)


*------------------------------------------------------------------------------
* Income
*------------------------------------------------------------------------------

levelsof income if e(sample) & !missing(income), local(income_mid)

margins model, at(income=(`income_mid'))

marginsplot, ///
    xdimension(income) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("Category") ///
    title("Income", size(medium)) ///
    legend(off) ///
    name(mid_income, replace)


*------------------------------------------------------------------------------
* Native
*------------------------------------------------------------------------------

margins model#native

marginsplot, ///
    xdimension(native) ///
    plotdimension(model) ///
    $XPAD2_01 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Native", size(medium)) ///
    legend(off) ///
    name(mid_native, replace)


*------------------------------------------------------------------------------
* Trust in institutions
*------------------------------------------------------------------------------

margins model, at(trust_inst=(1(1)7))

marginsplot, ///
    xdimension(trust_inst) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Trust in institutions", size(medium)) ///
    legend(off) ///
    name(mid_trust, replace)


*------------------------------------------------------------------------------
* Trust in markets
*------------------------------------------------------------------------------

margins model, at(markets=(1(1)7))

marginsplot, ///
    xdimension(markets) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Trust in markets", size(medium)) ///
    legend(off) ///
    name(mid_markets, replace)


*------------------------------------------------------------------------------
* Environmental concern
*------------------------------------------------------------------------------

margins model, at(environment=(1(1)7))

marginsplot, ///
    xdimension(environment) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Environmental concern", size(medium)) ///
    legend(off) ///
    name(mid_environment, replace)


*------------------------------------------------------------------------------
* Timepoint
*------------------------------------------------------------------------------

margins model#time

marginsplot, ///
    xdimension(time) ///
    plotdimension(model) ///
    $XPAD2_12 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Timepoint", size(medium)) ///
    legend(off) ///
    name(mid_time, replace)


*------------------------------------------------------------------------------
* Combine medium-parsimony plots
*------------------------------------------------------------------------------

grc1leg2 ///
    mid_country ///
    mid_gender ///
    mid_age ///
    mid_yos ///
    mid_married ///
    mid_income ///
    mid_native ///
    mid_trust ///
    mid_markets ///
    mid_environment ///
    mid_time, ///
    cols(4) ///
    ycommon ///
    imargin(2 2 2 2) ///
    l1title("Predicted mean approval", size(small)) ///
    legendfrom(mid_country) ///
    position(6) ///
    xsize(13) ysize(10)

graph export ///
    "$FIGURES/Fig_10_Linear_Predictions_Medium.png", ///
    width(4400) replace

graph export ///
    "$FIGURES/Fig_10_Linear_Predictions_Medium.pdf", ///
    replace



********************************************************************************
* 6.3 LOW PARSIMONY
*
* Output: Fig_11a_Linear_Predictions_Low_Sociodemographics
*         Fig_11b_Linear_Predictions_Low_Attitudes
********************************************************************************

estimates restore INT_LOW


*------------------------------------------------------------------------------
* Country
*------------------------------------------------------------------------------

margins model#country

marginsplot, ///
    xdimension(country) ///
    plotdimension(model) ///
    $XPAD3 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Country", size(medium)) ///
    legend(order(1 "Human" 2 "Claude" 3 "GPT" 4 "Mistral") rows(1) size(small)) ///
    name(low_country, replace)


*------------------------------------------------------------------------------
* Gender
*------------------------------------------------------------------------------

margins model#gender

marginsplot, ///
    xdimension(gender) ///
    plotdimension(model) ///
    $XPAD2_12 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    xlabel(, labsize(vsmall)) ///
    title("Gender", size(medium)) ///
    legend(off) ///
    name(low_gender, replace)


*------------------------------------------------------------------------------
* Age
*------------------------------------------------------------------------------

margins model, at(age=(1(1)6))

marginsplot, ///
    xdimension(age) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Age", size(medium)) ///
    xlabel(, labsize(vsmall)) ///
    legend(off) ///
    name(low_age, replace)


*------------------------------------------------------------------------------
* Years of schooling
*------------------------------------------------------------------------------

margins model, at(yos=(1(1)5))

marginsplot, ///
    xdimension(yos) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Years of schooling", size(medium)) ///
    xlabel(, labsize(vsmall)) ///
    legend(off) ///
    name(low_yos, replace)


*------------------------------------------------------------------------------
* Relationship status
*------------------------------------------------------------------------------

margins model#married

marginsplot, ///
    xdimension(married) ///
    plotdimension(model) ///
    $XPAD2_01 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Relationship status", size(medium)) ///
    legend(off) ///
    name(low_married, replace)


*------------------------------------------------------------------------------
* Income
*------------------------------------------------------------------------------

levelsof income if e(sample) & !missing(income), local(income_low)

margins model, at(income=(`income_low'))

marginsplot, ///
    xdimension(income) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("Category") ///
    title("Income", size(medium)) ///
    legend(off) ///
    name(low_income, replace)


*------------------------------------------------------------------------------
* Native
*------------------------------------------------------------------------------

margins model#native

marginsplot, ///
    xdimension(native) ///
    plotdimension(model) ///
    $XPAD2_01 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Native", size(medium)) ///
    legend(off) ///
    name(low_native, replace)


*------------------------------------------------------------------------------
* Trust in institutions
*------------------------------------------------------------------------------

margins model, at(trust_inst=(1(1)7))

marginsplot, ///
    xdimension(trust_inst) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Trust in institutions", size(medium)) ///
    legend(order(1 "Human" 2 "Claude" 3 "GPT" 4 "Mistral") rows(1) size(small)) ///
    name(low_trust, replace)


*------------------------------------------------------------------------------
* Trust in markets
*------------------------------------------------------------------------------

margins model, at(markets=(1(1)7))

marginsplot, ///
    xdimension(markets) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Trust in markets", size(medium)) ///
    legend(off) ///
    name(low_markets, replace)


*------------------------------------------------------------------------------
* Environmental concern
*------------------------------------------------------------------------------

margins model, at(environment=(1(1)7))

marginsplot, ///
    xdimension(environment) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Environmental concern", size(medium)) ///
    legend(off) ///
    name(low_environment, replace)


*------------------------------------------------------------------------------
* City size
*------------------------------------------------------------------------------

margins model, at(city=(1(1)6))

marginsplot, ///
    xdimension(city) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("City size", size(medium)) ///
    xlabel(, angle(45) labsize(vsmall)) ///
    legend(off) ///
    name(low_city, replace)


*------------------------------------------------------------------------------
* Number of children
*------------------------------------------------------------------------------

margins model, at(noc=(0(1)5))

marginsplot, ///
    xdimension(noc) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Number of children", size(medium)) ///
    legend(off) ///
    name(low_noc, replace)


*------------------------------------------------------------------------------
* Able to save money monthly
*------------------------------------------------------------------------------

margins model#money_left

marginsplot, ///
    xdimension(money_left) ///
    plotdimension(model) ///
    $XPAD2_01 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Able to save money", size(medium)) ///
    legend(off) ///
    name(low_money, replace)


*------------------------------------------------------------------------------
* Political ideology
*------------------------------------------------------------------------------

margins model, at(politics=(1(1)7))

marginsplot, ///
    xdimension(politics) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Political ideology", size(medium)) ///
    legend(off) ///
    name(low_politics, replace)


*------------------------------------------------------------------------------
* Industry
*
* Short axis labels, because the full industry names do not fit the panel.
*------------------------------------------------------------------------------

margins model#industry

marginsplot, ///
    xdimension(industry) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    xlabel(1 "Agric." 2 "Constr./Mfg." 3 "Retail" 4 "Transp./Util." ///
        5 "Finance" 6 "Other serv." 7 "Educ." 8 "Health" 9 "Social" ///
        10 "Public adm." 11 "Not working", angle(45) labsize(tiny)) ///
    title("Industry", size(medium)) ///
    legend(off) ///
    name(low_industry, replace)


*------------------------------------------------------------------------------
* Job satisfaction
*------------------------------------------------------------------------------

margins model, at(job_satisfaction=(1(1)7))

marginsplot, ///
    xdimension(job_satisfaction) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Job satisfaction", size(medium)) ///
    legend(off) ///
    name(low_job, replace)


*------------------------------------------------------------------------------
* Friends
*------------------------------------------------------------------------------

margins model#friends

marginsplot, ///
    xdimension(friends) ///
    plotdimension(model) ///
    $XPAD_FRIENDS ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    xlabel(, labsize(vsmall)) ///
    title("Friends", size(medium)) ///
    legend(off) ///
    name(low_friends, replace)


*------------------------------------------------------------------------------
* Trust in government
*------------------------------------------------------------------------------

margins model, at(trust_ggen=(1(1)7))

marginsplot, ///
    xdimension(trust_ggen) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Trust in government", size(medium)) ///
    legend(off) ///
    name(low_govtrust, replace)


*------------------------------------------------------------------------------
* Concern for family's future health
*------------------------------------------------------------------------------

margins model, at(health_concernf=(1(1)7))

marginsplot, ///
    xdimension(health_concernf) ///
    plotdimension(model) ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Family future health concern", size(medium)) ///
    legend(off) ///
    name(low_health, replace)


*------------------------------------------------------------------------------
* Timepoint
*------------------------------------------------------------------------------

margins model#time

marginsplot, ///
    xdimension(time) ///
    plotdimension(model) ///
    $XPAD2_12 ///
    recast(line) ///
    recastci(rcap) ///
    $MP_LINES ///
    ytitle("") ///
    ylabel(, format(%3.1f)) ///
    xtitle("") ///
    title("Timepoint", size(medium)) ///
    legend(off) ///
    name(low_time, replace)


*------------------------------------------------------------------------------
* Combine low-parsimony plots
*------------------------------------------------------------------------------

* The 20 low-parsimony panels are split into two figures so that the panels
* stay readable:
*   Fig_11a   socio-demographic predictors
*   Fig_11b   attitudinal and contextual predictors

grc1leg2 ///
    low_country ///
    low_gender ///
    low_age ///
    low_yos ///
    low_married ///
    low_income ///
    low_native ///
    low_city ///
    low_noc ///
    low_money ///
    low_industry, ///
    cols(4) ///
    ycommon ///
    imargin(2 2 2 2) ///
    l1title("Predicted mean approval", size(small)) ///
    legendfrom(low_country) ///
    position(6) ///
    xsize(13) ysize(10)

graph export ///
    "$FIGURES/Fig_11a_Linear_Predictions_Low_Sociodemographics.png", ///
    width(4400) replace

graph export ///
    "$FIGURES/Fig_11a_Linear_Predictions_Low_Sociodemographics.pdf", ///
    replace


grc1leg2 ///
    low_trust ///
    low_markets ///
    low_environment ///
    low_politics ///
    low_job ///
    low_friends ///
    low_govtrust ///
    low_health ///
    low_time, ///
    cols(3) ///
    ycommon ///
    imargin(2 2 2 2) ///
    l1title("Predicted mean approval", size(small)) ///
    legendfrom(low_trust) ///
    position(6) ///
    xsize(10.5) ysize(10)

graph export ///
    "$FIGURES/Fig_11b_Linear_Predictions_Low_Attitudes.png", ///
    width(4000) replace

graph export ///
    "$FIGURES/Fig_11b_Linear_Predictions_Low_Attitudes.pdf", ///
    replace



********************************************************************************
* 6.4 PARSIMONY-SPECIFIC PREDICTOR-DIFFERENCE ANALYSIS
*
* Output: Table_05_Predictor_Differences.docx
*
* Uses the three interaction models from 5.5:
*
*       INT_HIGH: High-parsimony predictors only
*       INT_MID:  Medium-parsimony predictors only
*       INT_LOW:  Low-parsimony predictors only
*
* Human respondents are the reference category in every model, so a
* model x predictor interaction coefficient is
*
*       synthetic predictor coefficient - human predictor coefficient
********************************************************************************


********************************************************************************
* 6.4.1 DEFINE CONCEPTUAL PREDICTOR SETS FOR WALD TESTS
*
* Each conceptual predictor counts as one test.
*
* Multi-category variables such as country and industry are tested jointly.
********************************************************************************


* High parsimony: 8 conceptual predictors

local high_pvars ///
    country ///
    gender ///
    age ///
    yos ///
    married ///
    income ///
    native ///
    time

local high_ptypes ///
    i ///
    i ///
    c ///
    c ///
    i ///
    c ///
    i ///
    i

local K_HIGH : word count `high_pvars'


* Medium parsimony: 11 conceptual predictors

local mid_pvars ///
    country ///
    gender ///
    age ///
    yos ///
    married ///
    income ///
    native ///
    trust_inst ///
    markets ///
    environment ///
    time

local mid_ptypes ///
    i ///
    i ///
    c ///
    c ///
    i ///
    c ///
    i ///
    c ///
    c ///
    c ///
    i

local K_MID : word count `mid_pvars'


* Low parsimony: 20 conceptual predictors

local low_pvars ///
    country ///
    gender ///
    age ///
    yos ///
    married ///
    income ///
    native ///
    trust_inst ///
    markets ///
    environment ///
    city ///
    noc ///
    money_left ///
    politics ///
    industry ///
    job_satisfaction ///
    friends ///
    trust_ggen ///
    health_concernf ///
    time

local low_ptypes ///
    i ///
    i ///
    c ///
    c ///
    i ///
    c ///
    i ///
    c ///
    c ///
    c ///
    c ///
    c ///
    i ///
    c ///
    i ///
    c ///
    i ///
    c ///
    c ///
    i

local K_LOW : word count `low_pvars'



********************************************************************************
* 6.4.2 JOINT WALD TESTS AND HOLM CORRECTION
*
* Correction is applied separately:
*
*   - within each parsimony specification;
*   - within each LLM.
*
* Thus:
*
*   High:   8 tests per LLM
*   Medium: 11 tests per LLM
*   Low:    20 tests per LLM
*
* Each p-value is based on a joint Wald test of the model-by-predictor
* interaction terms.
*
* For continuous and binary predictors, this is generally a one-parameter
* test. For multi-category predictors such as country and industry, all
* relevant interaction coefficients are tested jointly.
********************************************************************************


forvalues s = 1/3 {

    *--------------------------------------------------------------------------
    * Select the appropriate interaction model and predictor set
    *--------------------------------------------------------------------------

    if `s' == 1 {

        local mdl    INT_HIGH
        local pvars  `high_pvars'
        local ptypes `high_ptypes'
        local K      `K_HIGH'

        local PMAT   P_HIGH
        local QMAT   PADJ_HIGH
    }


    if `s' == 2 {

        local mdl    INT_MID
        local pvars  `mid_pvars'
        local ptypes `mid_ptypes'
        local K      `K_MID'

        local PMAT   P_MID
        local QMAT   PADJ_MID
    }


    if `s' == 3 {

        local mdl    INT_LOW
        local pvars  `low_pvars'
        local ptypes `low_ptypes'
        local K      `K_LOW'

        local PMAT   P_LOW
        local QMAT   PADJ_LOW
    }


    *--------------------------------------------------------------------------
    * Check that variable and variable-type lists have the expected length
    *--------------------------------------------------------------------------

    local n_pvars  : word count `pvars'
    local n_ptypes : word count `ptypes'

    if `n_pvars' != `K' {

        display as error ///
            "Predictor-list error in `mdl': expected `K' predictors but found `n_pvars'."

        exit 459
    }


    if `n_ptypes' != `K' {

        display as error ///
            "Predictor-type error in `mdl': expected `K' types but found `n_ptypes'."

        exit 459
    }


    *--------------------------------------------------------------------------
    * Restore the relevant parsimony-specific interaction model
    *--------------------------------------------------------------------------

    estimates restore `mdl'


    *--------------------------------------------------------------------------
    * Create matrices
    *
    * Columns:
    *   1 = Claude
    *   2 = GPT
    *   3 = Mistral
    *--------------------------------------------------------------------------

    matrix `PMAT' = J(`K', 3, .)
    matrix `QMAT' = J(`K', 3, .)



    *--------------------------------------------------------------------------
    * Uncorrected joint Wald tests
    *--------------------------------------------------------------------------

    forvalues m = 1/3 {

        forvalues i = 1/`K' {

            local v  : word `i' of `pvars'
            local ty : word `i' of `ptypes'


            capture quietly testparm `m'.model#`ty'.`v'


            if _rc {

                display as error ///
                    "Wald test failed: model `m', predictor `v', specification `mdl'."

                exit 459
            }


            if missing(r(p)) {

                display as error ///
                    "Wald test returned a missing p-value: model `m', predictor `v', specification `mdl'."

                exit 459
            }


            matrix `PMAT'[`i', `m'] = r(p)
        }
    }



    *--------------------------------------------------------------------------
    * Holm step-down correction within each LLM
    *--------------------------------------------------------------------------

    forvalues m = 1/3 {

        local valid = 0


        *----------------------------------------------------------------------
        * Copy the p-values into working local macros
        *----------------------------------------------------------------------

        forvalues i = 1/`K' {

            local w`i' = `PMAT'[`i', `m']


            if !missing(`PMAT'[`i', `m']) {
                local ++valid
            }
        }


        *----------------------------------------------------------------------
        * All expected tests must be present
        *----------------------------------------------------------------------

        if `valid' != `K' {

            display as error ///
                "Only `valid' of `K' predictor tests were estimable in `mdl', model `m'."

            exit 459
        }


        *----------------------------------------------------------------------
        * Apply Holm's step-down procedure
        *----------------------------------------------------------------------

        local previous = 0


        forvalues rank = 1/`valid' {

            local smallest = 2
            local best_i   = 0


            *------------------------------------------------------------------
            * Find the smallest p-value not yet processed
            *------------------------------------------------------------------

            forvalues i = 1/`K' {

                if `w`i'' < `smallest' {

                    local smallest = `w`i''
                    local best_i   = `i'
                }
            }


            if `best_i' == 0 {

                display as error ///
                    "Holm correction failed in `mdl', model `m', rank `rank'."

                exit 459
            }


            *------------------------------------------------------------------
            * Holm-adjusted p-value
            *------------------------------------------------------------------

            local adjusted = (`valid' - `rank' + 1) * `smallest'


            * Enforce monotonicity

            if `adjusted' < `previous' {
                local adjusted = `previous'
            }


            * Cap adjusted p-values at 1

            if `adjusted' > 1 {
                local adjusted = 1
            }


            matrix `QMAT'[`best_i', `m'] = `adjusted'


            * Save current adjusted p-value for the next step

            local previous = `adjusted'


            * Mark the selected unadjusted p-value as processed

            local w`best_i' = 2
        }
    }



    *--------------------------------------------------------------------------
    * Apply row and column names
    *--------------------------------------------------------------------------

    matrix rownames `PMAT' = `pvars'
    matrix rownames `QMAT' = `pvars'

    matrix colnames `PMAT' = Claude GPT Mistral
    matrix colnames `QMAT' = Claude GPT Mistral
}



********************************************************************************
* Display uncorrected and Holm-adjusted p-values
********************************************************************************


*------------------------------------------------------------------------------
* High parsimony
*------------------------------------------------------------------------------

matrix list P_HIGH, ///
    format(%6.3f) ///
    title("High parsimony: uncorrected Wald p-values")


matrix list PADJ_HIGH, ///
    format(%6.3f) ///
    title("High parsimony: Holm-adjusted p-values")



*------------------------------------------------------------------------------
* Medium parsimony
*------------------------------------------------------------------------------

matrix list P_MID, ///
    format(%6.3f) ///
    title("Medium parsimony: uncorrected Wald p-values")


matrix list PADJ_MID, ///
    format(%6.3f) ///
    title("Medium parsimony: Holm-adjusted p-values")



*------------------------------------------------------------------------------
* Low parsimony
*------------------------------------------------------------------------------

matrix list P_LOW, ///
    format(%6.3f) ///
    title("Low parsimony: uncorrected Wald p-values")


matrix list PADJ_LOW, ///
    format(%6.3f) ///
    title("Low parsimony: Holm-adjusted p-values")


********************************************************************************
* 6.4.3 DEFINE COEFFICIENT ROWS FOR TABLE 5
*
* The human column reports the human coefficient.
*
* The Claude, GPT, and Mistral columns report:
*
*       synthetic coefficient - human coefficient
********************************************************************************


*------------------------------------------------------------------------------
* Panel A: High parsimony
*------------------------------------------------------------------------------

local high_terms ///
    2.country ///
    3.country ///
    2.gender ///
    c.age ///
    c.yos ///
    1.married ///
    c.income ///
    1.native ///
    2.time

local high_labels `""Country: United States" "Country: Egypt" "Gender: Female" "Age group" "Years of schooling" "Relationship status: Married" "Income category" "Native speaker: Yes" "Timepoint: T2""'


*------------------------------------------------------------------------------
* Panel B: Medium parsimony
*------------------------------------------------------------------------------

local mid_terms ///
    2.country ///
    3.country ///
    2.gender ///
    c.age ///
    c.yos ///
    1.married ///
    c.income ///
    1.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    2.time

local mid_labels `""Country: United States" "Country: Egypt" "Gender: Female" "Age group" "Years of schooling" "Relationship status: Married" "Income category" "Native speaker: Yes" "Institutional trust" "Market attitudes" "Environmental concern" "Timepoint: T2""'


*------------------------------------------------------------------------------
* Panel C: Low parsimony
*
* Industry category 6 is not included because it does not occur in the
* estimation sample.
*------------------------------------------------------------------------------

local low_terms ///
    2.country ///
    3.country ///
    2.gender ///
    c.age ///
    c.yos ///
    1.married ///
    c.income ///
    1.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    c.city ///
    c.noc ///
    1.money_left ///
    c.politics ///
    2.industry ///
    3.industry ///
    4.industry ///
    5.industry ///
    7.industry ///
    8.industry ///
    9.industry ///
    10.industry ///
    11.industry ///
    c.job_satisfaction ///
    1.friends ///
    c.trust_ggen ///
    c.health_concernf ///
    2.time

local low_labels `""Country: United States" "Country: Egypt" "Gender: Female" "Age group" "Years of schooling" "Relationship status: Married" "Income category" "Native speaker: Yes" "Institutional trust" "Market attitudes" "Environmental concern" "City size" "Number of children" "Able to save money: Yes" "Political ideology" "Industry: Construction / manufacturing" "Industry: Wholesale / retail" "Industry: Transportation / communications / utilities" "Industry: Finance / insurance / real estate" "Industry: Educational services" "Industry: Health services" "Industry: Social services" "Industry: Public administration" "Industry: Not currently working" "Job satisfaction" "Friends in local community: Yes" "Trust in government" "Family future health concern" "Timepoint: T2""'



********************************************************************************
* 6.4.4 EXPORT TABLE 5
*
* One Word document containing:
*
*   Panel A: High parsimony
*   Panel B: Medium parsimony
*   Panel C: Low parsimony
********************************************************************************

capture putdocx clear

putdocx begin, ///
    pagesize(A4) ///
    landscape ///
    margin(top, 0.40) ///
    margin(bottom, 0.40) ///
    margin(left, 0.40) ///
    margin(right, 0.40) ///
    font("Times New Roman", 8)


putdocx paragraph, halign(center)

putdocx text ///
    ("Table 5. Human Predictor Coefficients and Synthetic-Human Differences"), ///
    bold font("Times New Roman", 10)


putdocx paragraph, halign(center)

putdocx text ///
    ("Parsimony-specific fully interacted linear models"), ///
    italic font("Times New Roman", 8)



forvalues s = 1/3 {

    if `s' == 1 {
        local mdl       INT_HIGH
        local panel     "Panel A. High parsimony"
        local terms     `high_terms'
        local labels    `"`high_labels'"'
        local PMAT      P_HIGH
        local QMAT      PADJ_HIGH
        local K         `K_HIGH'
        local specnote  "The high-parsimony model includes country, gender, age, schooling, relationship status, income, native-speaker status, and timepoint."
    }

    if `s' == 2 {
        local mdl       INT_MID
        local panel     "Panel B. Medium parsimony"
        local terms     `mid_terms'
        local labels    `"`mid_labels'"'
        local PMAT      P_MID
        local QMAT      PADJ_MID
        local K         `K_MID'
        local specnote  "The medium-parsimony model adds institutional trust, market attitudes, and environmental concern."
    }

    if `s' == 3 {
        local mdl       INT_LOW
        local panel     "Panel C. Low parsimony"
        local terms     `low_terms'
        local labels    `"`low_labels'"'
        local PMAT      P_LOW
        local QMAT      PADJ_LOW
        local K         `K_LOW'
        local specnote  "The low-parsimony model includes the complete predictor set."
    }


    if `s' > 1 {
        putdocx pagebreak
    }


    estimates restore `mdl'

    local NOBS = e(N)
    local R2   = e(r2)
    local T    : word count `terms'
    local R    = 2 * `T' + 3
    local tab  tbl`s'


    putdocx paragraph

    putdocx text ("`panel'"), ///
        bold font("Times New Roman", 9)


    putdocx table `tab' = (`R', 5), ///
        border(all, nil) ///
        width(100%) ///
        halign(center)


    putdocx table `tab'(., .), ///
        font("Times New Roman", 8)


    *--------------------------------------------------------------------------
    * Header
    *--------------------------------------------------------------------------

    putdocx table `tab'(1, 1) = ("Predictor"), ///
        bold halign(left)

    putdocx table `tab'(1, 2) = ("Human"), ///
        bold halign(center)

    putdocx table `tab'(1, 3) = ("Claude - Human"), ///
        bold halign(center)

    putdocx table `tab'(1, 4) = ("GPT - Human"), ///
        bold halign(center)

    putdocx table `tab'(1, 5) = ("Mistral - Human"), ///
        bold halign(center)


    *--------------------------------------------------------------------------
    * Coefficients and standard errors
    *--------------------------------------------------------------------------

    forvalues j = 1/`T' {

        local tm  : word `j' of `terms'
        local lab : word `j' of `labels'

        local rb = 2 * `j'
        local rs = `rb' + 1

        putdocx table `tab'(`rb', 1) = ("`lab'"), ///
            halign(left)


        forvalues m = 0/3 {

            local c = `m' + 2

            if `m' == 0 {
                capture quietly lincom `tm'
            }

            if `m' > 0 {
                capture quietly lincom `m'.model#`tm'
            }

            local rc = _rc


            if `rc' == 0 {

                local bb = r(estimate)
                local ss = r(se)
                local pp = r(p)

                local stars ""

                if `pp' < 0.05 {
                    local stars "*"
                }

                if `pp' < 0.01 {
                    local stars "**"
                }

                if `pp' < 0.001 {
                    local stars "***"
                }

                local btxt : display %6.3f `bb'
                local stxt : display %6.3f `ss'

                putdocx table `tab'(`rb', `c') = ///
                    ("`=trim("`btxt'")'`stars'"), ///
                    halign(center)

                putdocx table `tab'(`rs', `c') = ///
                    ("(`=trim("`stxt'")')"), ///
                    halign(center) italic
            }


            if `rc' != 0 {

                putdocx table `tab'(`rb', `c') = ("")

                putdocx table `tab'(`rs', `c') = ("")
            }
        }
    }


    *--------------------------------------------------------------------------
    * Count rows
    *--------------------------------------------------------------------------

    local r_raw  = 2 * `T' + 2
    local r_holm = 2 * `T' + 3

    putdocx table `tab'(`r_raw', 1) = ///
        ("Predictors differing from humans (p < .05)"), ///
        bold halign(left)

    putdocx table `tab'(`r_holm', 1) = ///
        ("Predictors differing from humans (Holm-corrected)"), ///
        bold halign(left)

    putdocx table `tab'(`r_raw', 2)  = ("-")
    putdocx table `tab'(`r_holm', 2) = ("-")


    forvalues m = 1/3 {

        local raw_count  = 0
        local holm_count = 0

        forvalues i = 1/`K' {

            if !missing(`PMAT'[`i', `m']) {

                if `PMAT'[`i', `m'] < 0.05 {
                    local ++raw_count
                }
            }

            if !missing(`QMAT'[`i', `m']) {

                if `QMAT'[`i', `m'] < 0.05 {
                    local ++holm_count
                }
            }
        }

        local c = `m' + 2

        putdocx table `tab'(`r_raw', `c') = ///
            ("`raw_count' / `K'"), ///
            halign(center)

        putdocx table `tab'(`r_holm', `c') = ///
            ("`holm_count' / `K'"), ///
            halign(center)
    }


    *--------------------------------------------------------------------------
    * Formatting
    *--------------------------------------------------------------------------

    putdocx table `tab'(1, .), ///
        border(top, single) ///
        border(bottom, single)

    putdocx table `tab'(`r_raw', .), ///
        border(top, single)

    putdocx table `tab'(`r_holm', .), ///
        border(bottom, single)

    putdocx table `tab'(., 1), width(4.0)
	putdocx table `tab'(., 1), width(4.0)
	forvalues col = 2/5 {
		putdocx table `tab'(., `col'), width(1.55)
	}


    *--------------------------------------------------------------------------
    * Panel note
    *--------------------------------------------------------------------------

    local r2text : display %5.3f `R2'

    putdocx paragraph

    putdocx text ///
        ("Note. `specnote' The Human column reports the human coefficient. The remaining columns report the model-by-predictor interaction coefficient, i.e. the synthetic-human difference. The count rows treat each conceptual predictor as one test; country and industry are evaluated using joint Wald tests. Holm correction is applied separately within each LLM and parsimony specification. Cluster-robust standard errors at the respondent/profile level are in parentheses. N = `NOBS'; R-squared = `r2text'. * p < .05, ** p < .01, *** p < .001."), ///
        italic font("Times New Roman", 7.5)

}


putdocx save ///
    "$TABLES/Table_05_Predictor_Differences.docx", ///
    replace



********************************************************************************
* 7. RETURN TO ORIGINAL LONG-FORMAT DATASET
*
* This closes the preserve used to construct mean_response.
********************************************************************************

restore



********************************************************************************
* 8. FOREST PLOT OF THE INTERACTION COEFFICIENTS
*
* Output: Fig_12_Forest_Combined
*
* Coefficients are taken from INT_HIGH, INT_MID and INT_LOW. Country
* contrasts are relative to Germany. Industry is left out because it has
* several category coefficients.
********************************************************************************

preserve



********************************************************************************
* 8.1 DEFINE SINGLE-COEFFICIENT PREDICTOR SETS
********************************************************************************


*------------------------------------------------------------------------------
* High parsimony
*------------------------------------------------------------------------------

local high_fterms ///
	2.country ///
	3.country ///
    2.gender ///
    c.age ///
    c.yos ///
    1.married ///
    c.income ///
    1.native ///
    2.time

local high_flabels `""Country: United States vs Germany" "Country: Egypt vs Germany" "Gender: Female" "Age group" "Years of schooling" "Relationship status: Married" "Income category" "Native speaker: Yes" "Timepoint: T2""'

local F_HIGH : word count `high_fterms'


*------------------------------------------------------------------------------
* Medium parsimony
*------------------------------------------------------------------------------

local mid_fterms ///
	2.country ///
	3.country ///
    2.gender ///
    c.age ///
    c.yos ///
    1.married ///
    c.income ///
    1.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    2.time

local mid_flabels `""Country: United States vs Germany" "Country: Egypt vs Germany" "Gender: Female" "Age group" "Years of schooling" "Relationship status: Married" "Income category" "Native speaker: Yes" "Institutional trust" "Market attitudes" "Environmental concern" "Timepoint: T2""'

local F_MID : word count `mid_fterms'


*------------------------------------------------------------------------------
* Low parsimony
*------------------------------------------------------------------------------

local low_fterms ///
	2.country ///
	3.country ///
    2.gender ///
    c.age ///
    c.yos ///
    1.married ///
    c.income ///
    1.native ///
    c.trust_inst ///
    c.markets ///
    c.environment ///
    c.city ///
    c.noc ///
    1.money_left ///
    c.politics ///
    c.job_satisfaction ///
    1.friends ///
    c.trust_ggen ///
    c.health_concernf ///
    2.time

local low_flabels `""Country: United States vs Germany" "Country: Egypt vs Germany" "Gender: Female" "Age group" "Years of schooling" "Relationship status: Married" "Income category" "Native speaker: Yes" "Institutional trust" "Market attitudes" "Environmental concern" "City size" "Number of children" "Able to save money: Yes" "Political ideology" "Job satisfaction" "Friends in local community: Yes" "Trust in government" "Family future health concern" "Timepoint: T2""'


local F_LOW : word count `low_fterms'



********************************************************************************
* 8.2 EXTRACT HIGH-PARSIMONY COEFFICIENTS
********************************************************************************

tempname post_high
tempfile plot_high

estimates restore INT_HIGH

local crit_high = invttail(e(df_r), 0.025)


postfile `post_high' ///
    str50 predictor ///
    int idx ///
    byte llm ///
    double b ///
    double se ///
    using `plot_high', replace


forvalues m = 1/3 {

    forvalues i = 1/`F_HIGH' {

        local tm  : word `i' of `high_fterms'
        local lab : word `i' of `high_flabels'

        capture quietly lincom `m'.model#`tm'

        local rc = _rc

        if `rc' == 0 {
            local bb = r(estimate)
            local ss = r(se)
        }

        if `rc' != 0 {
            local bb = .
            local ss = .
        }

        post `post_high' ///
            ("`lab'") ///
            (`i') ///
            (`m') ///
            (`bb') ///
            (`ss')
    }
}

postclose `post_high'



********************************************************************************
* 8.3 EXTRACT MEDIUM-PARSIMONY COEFFICIENTS
********************************************************************************

tempname post_mid
tempfile plot_mid

estimates restore INT_MID

local crit_mid = invttail(e(df_r), 0.025)


postfile `post_mid' ///
    str50 predictor ///
    int idx ///
    byte llm ///
    double b ///
    double se ///
    using `plot_mid', replace


forvalues m = 1/3 {

    forvalues i = 1/`F_MID' {

        local tm  : word `i' of `mid_fterms'
        local lab : word `i' of `mid_flabels'

        capture quietly lincom `m'.model#`tm'

        local rc = _rc

        if `rc' == 0 {
            local bb = r(estimate)
            local ss = r(se)
        }

        if `rc' != 0 {
            local bb = .
            local ss = .
        }

        post `post_mid' ///
            ("`lab'") ///
            (`i') ///
            (`m') ///
            (`bb') ///
            (`ss')
    }
}

postclose `post_mid'



********************************************************************************
* 8.4 EXTRACT LOW-PARSIMONY COEFFICIENTS
********************************************************************************

tempname post_low
tempfile plot_low

estimates restore INT_LOW

local crit_low = invttail(e(df_r), 0.025)


postfile `post_low' ///
    str50 predictor ///
    int idx ///
    byte llm ///
    double b ///
    double se ///
    using `plot_low', replace


forvalues m = 1/3 {

    forvalues i = 1/`F_LOW' {

        local tm  : word `i' of `low_fterms'
        local lab : word `i' of `low_flabels'

        capture quietly lincom `m'.model#`tm'

        local rc = _rc

        if `rc' == 0 {
            local bb = r(estimate)
            local ss = r(se)
        }

        if `rc' != 0 {
            local bb = .
            local ss = .
        }

        post `post_low' ///
            ("`lab'") ///
            (`i') ///
            (`m') ///
            (`bb') ///
            (`ss')
    }
}

postclose `post_low'



********************************************************************************
* 8.5 COMBINED FOREST PLOT: LOW | MEDIUM | HIGH
*
* One twoway graph with three equally wide regions, a shared predictor axis
* and one legend.
*
* Row order: common predictors first, timepoint in row 9, then the
* medium-only and low-only predictors.
*
* The x-axis range differs by specification. Coefficients and CIs are mapped
* linearly into their region; the tick labels show the original values.
********************************************************************************

* Stack the three coefficient datasets.
use `plot_low', clear
gen byte spec = 1
gen double crit = `crit_low'
tempfile all_forest
save `all_forest'

use `plot_mid', clear
gen byte spec = 2
gen double crit = `crit_mid'
append using `all_forest'
save `all_forest', replace

use `plot_high', clear
gen byte spec = 3
gen double crit = `crit_high'
append using `all_forest'

drop if missing(b) | missing(se)
gen double lo = b - crit*se
gen double hi = b + crit*se

* Shared predictor positions: put T2 alongside the other common predictors.
gen byte plotrow = idx
replace plotrow = idx + 1 if spec == 1 & inrange(idx, 9, 19)
replace plotrow = 9       if spec == 1 & idx == 20
replace plotrow = idx + 1 if spec == 2 & inrange(idx, 9, 11)
replace plotrow = 9       if spec == 2 & idx == 12

* Offset the three LLM estimates within each row.
gen double pos = plotrow
replace pos = plotrow - 0.37 if llm == 1
replace pos = plotrow + 0.37 if llm == 3

* Place coefficients into three equally wide horizontal regions.
* Low: [-0.35, 0.15]; Medium: [-0.35, 0.20]; High: [-0.50, 0.25].
* Each region occupies width 0.85; gaps are 0.20.
gen double x    = .
gen double xlo  = .
gen double xhi  = .

replace x   = (b  + 0.35) * (0.85 / 0.50) if spec == 1
replace xlo = (lo + 0.35) * (0.85 / 0.50) if spec == 1
replace xhi = (hi + 0.35) * (0.85 / 0.50) if spec == 1

replace x   = 1.05 + (b  + 0.35) * (0.85 / 0.55) if spec == 2
replace xlo = 1.05 + (lo + 0.35) * (0.85 / 0.55) if spec == 2
replace xhi = 1.05 + (hi + 0.35) * (0.85 / 0.55) if spec == 2

replace x   = 2.10 + (b  + 0.50) * (0.85 / 0.75) if spec == 3
replace xlo = 2.10 + (lo + 0.50) * (0.85 / 0.75) if spec == 3
replace xhi = 2.10 + (hi + 0.50) * (0.85 / 0.75) if spec == 3

* Stop if a confidence interval falls outside its region.
quietly count if (spec == 1 & (lo < -0.35 | hi > 0.15)) | ///
                 (spec == 2 & (lo < -0.35 | hi > 0.20)) | ///
                 (spec == 3 & (lo < -0.50 | hi > 0.25))
if r(N) > 0 {
    display as error "Figure 12: a CI falls outside its panel's x-axis range."
    display as error "Please extend the corresponding limits before plotting."
    exit 459
}

* Short predictor labels.
local forest_ylabs ///
    1 "US vs. Germany" ///
    2 "Egypt vs. Germany" ///
    3 "Female" ///
    4 "Age group" ///
    5 "Schooling" ///
    6 "Married" ///
    7 "Income category" ///
    8 "Native speaker" ///
    9 "Timepoint: T2" ///
    10 "Institutional trust" ///
    11 "Market attitudes" ///
    12 "Environmental concern" ///
    13 "City size" ///
    14 "Number of children" ///
    15 "Able to save money" ///
    16 "Political ideology" ///
    17 "Job satisfaction" ///
    18 "Local friends" ///
    19 "Government trust" ///
    20 "Family health concern"

* Tick positions: coefficient values mapped into each region.
local forest_xticks ///
    0.085 "-0.3"  0.255 "-0.2"  0.425 "-0.1"  0.595 "0" 0.765 "0.1" ///
    1.127273 "-0.3" 1.281818 "-0.2" 1.436364 "-0.1" 1.590909 "0" 1.745455 "0.1" ///
    2.213333 "-0.4" 2.440000 "-0.2" 2.666667 "0" 2.893333 "0.2"

twoway ///
    (rcap xlo xhi pos if llm == 1, horizontal lcolor("$COL_CLAUDE") lwidth(thin)) ///
    (scatter pos x if llm == 1, mcolor("$COL_CLAUDE") msymbol(O) msize(small)) ///
    (rcap xlo xhi pos if llm == 2, horizontal lcolor("$COL_GPT") lwidth(thin)) ///
    (scatter pos x if llm == 2, mcolor("$COL_GPT") msymbol(S) msize(small)) ///
    (rcap xlo xhi pos if llm == 3, horizontal lcolor("$COL_MISTRAL") lwidth(thin)) ///
    (scatter pos x if llm == 3, mcolor("$COL_MISTRAL") msymbol(T) msize(small)), ///
    xline(0.595 1.590909 2.666667, lcolor(gs9) lpattern(dash) lwidth(vthin)) ///
    xline(0.95 2.00, lcolor(gs13) lwidth(vthin)) ///
    xlabel(`forest_xticks', labsize(small) nogrid) ///
    xscale(range(-0.03 2.98)) ///
    ylabel(`forest_ylabs', labsize(vsmall) angle(0) nogrid) ///
    yscale(reverse range(-0.65 20.65)) ///
    ytitle("") ///
    xtitle("Difference in coefficient relative to humans", size(small)) ///
    text(-0.15 0.425 "Low parsimony" ///
         -0.15 1.475 "Medium parsimony" ///
         -0.15 2.525 "High parsimony", size(small)) ///
    legend(order(2 "Claude" 4 "GPT" 6 "Mistral") ///
        rows(1) size(vsmall) position(4) ring(0) ///
        region(lcolor(none))) ///
    graphregion(color(white)) ///
    name(fig12_forest_combined, replace) ///
    xsize(17) ysize(10)

graph export "$FIGURES/Fig_12_Forest_Combined.png", width(4800) replace
graph export "$FIGURES/Fig_12_Forest_Combined.pdf", replace

********************************************************************************
* 8.6 RETURN TO ORIGINAL DATASET
********************************************************************************
restore



********************************************************************************
* 9. SPEARMAN RANK CORRELATIONS: HUMAN VS SYNTHETIC NUDGE APPROVAL
*
* Output: Spearman_Rank_Correlations.xlsx
*
* Mean approval per nudge (N1-N15) is correlated between each synthetic
* condition and the human sample of the same country and timepoint.
********************************************************************************

preserve

keep if nudge <= 15

* Mean approval per nudge and condition
collapse (mean) approval=response, by(country time model pars nudge)

* Save human benchmark
tempfile human synthetics

save `synthetics'

keep if model == 0
keep country time nudge approval
rename approval human_approval
save `human'

* Restore synthetic observations
use `synthetics', clear
keep if model > 0

* Match human approval to synthetic approval
merge m:1 country time nudge using `human', keep(match) nogen

* Spearman correlations by condition
statsby rho=r(rho) p=r(p), by(country time model pars) clear: ///
    spearman approval human_approval

list, noobs sepby(country time)

export excel using "$TABLES/Spearman_Rank_Correlations.xlsx", ///
    firstrow(variables) replace

restore


********************************************************************************
* End of 05_analysis.do
********************************************************************************
