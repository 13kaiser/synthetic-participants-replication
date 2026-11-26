********************************************************************************
* 00_master.do
*
* Runs the data preparation (01-03) and the pipeline checks (04).
* The analysis itself is in 05_analysis.do and is run separately.
*
* Before running, set ROOT below to the folder that contains do/ and data/.
*
* Folder structure:
*   ROOT/do           do-files
*   ROOT/data/real    respondent profile files (.xlsx)
*   ROOT/data/synth   response files, human and synthetic (.xlsx)
*   ROOT/data/out     merged and combined datasets (written by 02 and 03)
********************************************************************************

clear all
set more off


*------------------------------------------------------------------------------
* 0. Project paths
*------------------------------------------------------------------------------

global ROOT "C:/path/to/replication-folder"
global DO   "$ROOT/do"

capture mkdir "$ROOT/data/out"


********************************************************************************
* 1. Create Stata datasets
********************************************************************************

do "$DO/01_create_stata.do"


********************************************************************************
* 2. Merge human and synthetic datasets
********************************************************************************

do "$DO/02_merge_data.do"


********************************************************************************
* 3. Harmonise and combine datasets
********************************************************************************

do "$DO/03_combine_data.do"


********************************************************************************
* 4. Run pipeline checks
********************************************************************************

do "$DO/04_test.do"


********************************************************************************
* End
********************************************************************************

display as text _newline "=============================================================="
display as result "MASTER PIPELINE COMPLETED SUCCESSFULLY"
display as text "=============================================================="
