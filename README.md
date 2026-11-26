# Replication files: Predicting Approval of Nudges with Synthetic Participants

Stata code and data for the paper "Predicting Approval of Nudges with Synthetic
Participants: Accuracy and Implications for Public Governance".

## Contents

| Path | Content |
|---|---|
| `do/00_master.do` | Runs 01 to 04 |
| `do/01_create_stata.do` | Imports the Excel files and saves them as `.dta` |
| `do/02_merge_data.do` | Merges respondent profiles, human responses and synthetic responses |
| `do/03_combine_data.do` | Harmonises the variables and builds `final_wide.dta` and `final_long.dta` |
| `do/04_test.do` | Consistency checks for the data pipeline |
| `do/05_analysis.do` | All figures and tables |
| `data/real/` | Respondent profile files: the survey covariates that were passed to the language models. The US T1 file also contains the human responses. |
| `data/synth/` | Response files: human responses (`*_Human`) and synthetic responses by model (Claude, GPT, Mistral) and prompt parsimony (HP, MP, LP) |

File names use `GER`, `US` and `EGY` for the country, `T1` and `T2` for the
survey wave, and `HP`, `MP` and `LP` for high, medium and low prompt parsimony.

## Requirements

- Stata 17 or newer.
- The user-written packages `cibar`, `schemepack` and `grc1leg2`.
  `05_analysis.do` tries to install them from SSC if they are missing.

## How to run

1. Open `do/00_master.do` and set `global ROOT` to the folder that contains
   `do/` and `data/`.
2. Run `do/00_master.do`. It creates the `.dta` files, writes
   `data/out/final_wide.dta` and `data/out/final_long.dta`, and runs the checks
   in `04_test.do`. The do-file stops if a check fails.
3. Run `do/05_analysis.do` in the same Stata session. To run it in a fresh
   session, set `ROOT` in section 0 of that file first. Figures are written to
   `data/figures/`, tables to `data/Table/`.

The complete run takes a few minutes.

## Which output is which figure or table

The header of `do/05_analysis.do` lists every output file together with the
figure or table of the paper it corresponds to. In the code, each block that
writes a file is marked with `Output: <file name>`.

The numbers in the output file names and in the Word table titles follow the
do-file, not the paper.

## Use of AI tools

All analyses were designed and set up by the authors. Claude Code (Anthropic)
was used to support the implementation, formatting and optimisation of the
code.

## Notes

- Tested with StataNow 19 on Windows.
- `01_create_stata.do` converts every `.xlsx` file in `data/synth/`.
  `02_merge_data.do` refers to most of the resulting `.dta` files in lower
  case. On a case-sensitive file system (Linux) these names may not match.
