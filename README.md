# Replication of Card, Chetty & Weber (2007) — "Cash-on-Hand and Competing Models of Intertemporal Behavior"

This repository contains a Stata replication of the main regression-discontinuity (RD) and hazard-model results in:

> Card, D., Chetty, R., & Weber, A. (2007). *Cash-on-Hand and Competing Models of Intertemporal Behavior: New Evidence from the Labor Market*. **Quarterly Journal of Economics**, 122(4), 1511–1560.

The paper uses two sharp discontinuities in the Austrian unemployment insurance system — eligibility for **severance pay** at 36 months of job tenure and eligibility for **extended UI benefits** at 36 months worked in the past five years — to estimate the causal effect of cash-on-hand and forward-looking incentives on job-search behavior. This project was completed as an empirical assignment for a Public Economics course, with the goals of (i) replicating the paper's main descriptive/RD figures, (ii) assessing the validity of the RD design, and (iii) replicating the paper's proportional hazard (Cox) estimates.

## Contents of this repository

| File | Description |
|---|---|
| `Do_File.do` | Full Stata do-file: data cleaning, sample construction, RD figures, and Cox hazard models |
| `Assignment_Card_al.pdf` | Original assignment instructions |
| `Cash-on-Hand_and_Competing_Models...pdf` | Original paper (Card, Chetty & Weber, 2007) |
| `README.md` | This file |

**Note:** the raw data files (`sample_75_02.dta`, `work_history.dta`) are not included in this repository — see [Data](#data) below.

## Data

Two Stata datasets from the authors' replication package are used:

- `sample_75_02.dta` — the main analysis sample (job losers, 1975–2002)
- `work_history.dta` — supplementary work-history variables

The unique person identifier `penr` is common to both files. Because a single individual can appear multiple times (having drawn unemployment benefits more than once), a naive 1:1 merge on `penr` alone fails. The two files are merged on **`penr` and `file`** jointly, so that the unit of observation is a *person–unemployment spell*. The merge is verified with `duplicates report` and `tab _merge` to confirm a 100% match rate before proceeding.

## Sample construction

Following the sample restrictions described on p. 1523 of the paper, the analysis sample is built by:

1. Restricting to workers aged 20–49 at job termination
2. Keeping only individuals who filed a UI claim (`benefit == 1`)
3. Dropping individuals who took up UI more than 28 days after job loss (removes voluntary quitters)
4. Dropping voluntary quits, construction-sector workers, and recalls to a prior employer
5. Restricting to previous job tenure strictly between 1 and 5 years
6. Restricting to months employed in the past 5 years strictly between 1 and 5 years

A `tenure_month` variable is then constructed, bucketing job tenure into monthly bins centered on the 36-month severance-eligibility cutoff (following the counting convention in footnote 15, p. 1527).

## Replicated outputs

### RD figures (validity of the design)

- **Figure II** — Frequency of layoffs by job tenure (checks for manipulation/bunching at the 36-month cutoff)
- **Figure III (a, b)** — Number of prior jobs and mean wage by tenure (checks smoothness of predetermined/pre-treatment covariates through the cutoff)
- **Figure IV** — Selection on observables: a Cox model is fit on demographic/employment covariates only, predicted relative hazards are computed, and averaged by tenure-month to check that *observable-based* job-finding propensity is smooth through the cutoff
- **Figure V** — Effect of severance pay on mean nonemployment duration (raw discontinuity plot)
- **Figure VI** — Effect of severance pay on job-finding hazards, purged of the extended-benefits ("double discontinuity") effect via a Cox model with tenure-month dummies
- **Figure VII** — Weekly job-finding hazard profile for individuals just below/above the severance cutoff, constructed by expanding the spell-level data into a person-week panel and computing weekly risk sets and exits

### Hazard model (Table II)

Three Cox proportional-hazards specifications replicate columns (1)–(3) of Table II (equation 14 in the paper), with nonemployment spells censored at 140 days (20 weeks) and standard errors clustered by individual:

- **Column 1** — No controls: severance and extended-benefits indicators, cubic polynomials in job tenure and months worked, each interacted with its respective treatment indicator
- **Column 2** — Adds basic demographic controls (gender, marital status, nationality, occupation, age, log wage, month/year-of-termination dummies)
- **Column 3** — Adds the full control set (work experience, prior job characteristics, prior nonemployment history, education, industry, region, firm size)

Results are exported to `tableII_replication.tex` via `esttab`, reporting the severance-pay and extended-benefits coefficients with standard errors.

## Requirements

- Stata (tested with recent versions; uses `stcox`, `stset`, `parmest`, `esttab`)
- User-written packages: `estout`/`esttab`, `parmest`

## How to run

1. Download the raw data files from the link provided in the assignment and place them in a local folder
2. **Update the hardcoded file paths at the top of `Do_File.do`** (currently absolute paths of the form `/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/...`) to point to your local data directory
3. Run the do-file sequentially — it is organized in two blocks corresponding to the assignment's questions (data construction/RD figures, then hazard models)

## Scope and limitations

This replication covers the RD figures (Figures II–VII) and the hazard model in Table II. It does **not** currently replicate:
- Table III (match-quality regressions: subsequent wage growth and job duration)
- Figures VIII–X (extended-benefits analogues of Figures V, VI, VII, and the match-quality figures)
- The structural calibration in Section VII (the `m₂` moment and the PIH vs. credit-constrained model comparison)

Some covariates used in Table II (e.g., prior nonemployment indicator, prior job's blue-collar status) are constructed as close proxies from the available variables where the paper's exact underlying variable was not present in the data, and are flagged as such in the do-file comments.

## Author

Thibault Jannin
