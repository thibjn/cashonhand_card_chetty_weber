********************************************************************************
********************************QUESTION 1**************************************
********************************************************************************

*--------------------*
* Load the dataset
*--------------------*

use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/sample_75_02.dta", clear

*-----------------------*
* Merging the datasets
*-----------------------*

*As the first question asks us to do a merge, we need to insert that question into the cleaning part of the paper, assuming that major cleaning has already been done. 

*To do a proper merge, three cumulative conditions must be met:

*1. We verify that the identifier is called and spelled the same way and contains the same number of observations in both datasets.
   
summarize penr 
   
use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/work_history.dta", clear
   
summarize penr
   
*That condition being met, we can go to the second one.

*2. Determination of the unit of observation. When we first tried to implement a merge with only penr as a key identifier, it did not work as one person can benefit multiple times from an unemployment program. To capture that information in the merge, it was necessary to find a second identifier that varies over a same person (= same penr). To do so, we identified the duplicates for penr, put them into categories (ranging from observations appearing 1 time to 9 times) and then implemented the merge with both penr and file, the unit of observation being one person potentially benefiting multiple times from a program.

use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/sample_75_02.dta", clear
   
duplicates report penr 
   
bysort penr: gen n = _N  

merge 1:1 penr file using "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/work_history.dta"

*3. Verification checks: we naturally checked if 100% of the observations matched, which was the case.

tab _merge

drop _merge

save "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_merge.dta", replace

*-----------------------------------------------------*
* Create analysis sample following the paper (p. 1523)
*-----------------------------------------------------*

* 1. Age restriction: keep workers age 20 to 49 at job termination
keep if age >= 20 & age < 50

* 2. Start from UI claimants / benefit recipients
keep if benefit == 1

* 3. Exclude individuals who take up UI more than 28 days after job loss
gen ui_delay = ustart - end
keep if ui_delay >= 0 & ui_delay <= 28

* 4. Exclude voluntary quits
drop if volquit == 1

* 5. Exclude construction workers
drop if iconstruction == 1

* 6. Exclude recalls to prior firms
drop if recall == 1

* 7. Keep workers with previous job tenure strictly between 1 and 5 years
keep if duration > 365 & duration < 1826

* 8. Keep workers employed strictly between 1 and 5 years in the past 5 years
keep if dempl5 > 365 & dempl5 < 1826

* Construct tenure-month bins as described in the paper (footnote 15 p. 1527). 
gen tenure_month = floor((duration - 1096)/31) + 36

* Save restricted analysis sample
save "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_analysis.dta", replace

********************************************************************************
********************************QUESTION 3**************************************
********************************************************************************

*====================================================*
* FIGURE II - FREQUENCY OF LAYOFFS BY JOB TENURE
*====================================================*

* Load analysis data
use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_analysis.dta", clear

* Count layoffs by tenure month
collapse (count) layoffs=penr, by(tenure_month)

* Keep only bins plotted in the paper
keep if inrange(tenure_month, 13, 58)

* Plot figure
twoway connected layoffs tenure_month, ///
	lcolor(black) mcolor(black) msymbol(o) ///
    xline(35.5, lcolor(red) lpattern(dash)) /// The vertical line is drawn between bins, here the cutoff is at 36 months, so the discountinuity lies between 35 and 36 months, hence 35.5 so that the discountinuity appears exactly between the two bins. 
    xlabel(12(6)60) ///
    xtitle("Previous Job Tenure (Months)") ///
    ytitle("Number of Layoffs") ///
    title("Frequency of Layoffs by Job Tenure")

*Save sample for figure 2
save "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_figure_2.dta", replace
	
*====================================================*
* FIGURE III - NUMBER OF JOBS HELD AND WAGE BY TENURE
*====================================================*

* Load analysis data
use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_analysis.dta", clear

* number of jobs variable 
gen jobs = last_breaks + 1 // last_breaks is the number of breaks in employment career, then the number of continuous spells since the start of the data is: last_breaks + 1

* convert monthly wage to annual thousands
gen annual_wage = (wage0*12)/1000

* Keep only bins plotted in the paper
keep if inrange(tenure_month, 13, 58)

* collapse to tenure-month cells
collapse (mean) jobs annual_wage, by(tenure_month)

*Figure IIIa - Number of Jobs
twoway ///
	(lfit jobs tenure_month if tenure_month < 36, lcolor(navy)) ///
	(lfit jobs tenure_month if tenure_month >= 36, lcolor(cranberry)) ///
	(scatter jobs tenure_month, mcolor(black)), ///
	xline(35.5, lpattern(dash)) ///
	xlabel(12(6)60) ///
	xtitle("Previous Job Tenure (Months)") ///
	ytitle("Mean Number of Jobs") ///
	title("Number of Jobs Held by Job Tenure") ///
	legend(off)

*Figure IIIb - Wage by tenure
twoway ///
	(lfit annual_wage tenure_month if tenure_month < 36, lcolor(navy)) ///
	(lfit annual_wage tenure_month if tenure_month >= 36, lcolor(cranberry)) ///
	(scatter annual_wage tenure_month, mcolor(black)), ///
	xline(35.5, lpattern(dash)) ///
	xlabel(12(6)60) ///
	xtitle("Previous Job Tenure (Months)") ///
	ytitle("Mean Annual Wage (Euro x 1000)") ///
	title("Wage by Tenure") ///
	legend(off)
	
*Save sample for figures 3a and 3b
save "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_figure_3.dta", replace

*==================================================*
* FIGURE IV - SELECTION ON OBSERVABLES
*==================================================*

use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_analysis.dta", clear

* Keep only bins plotted in the paper
keep if inrange(tenure_month, 13, 58)

*-----------------------------*
* 1. Construct covariates
*-----------------------------*

*Based on the set of covariates listed below Figure IV in the paper (p. 1531), we built some of the covariates from the existing variables in the dataset.

* Experience in years and square
gen exp_years = experience / 365.25
gen exp_years_sq = exp_years^2

* Age square
gen age_sq = age^2

* Log previous wage and square
gen ln_wage0 = ln(wage0) if wage0 > 0
gen ln_wage0_sq = ln_wage0^2

* Prior nonemployment indicator
gen prior_nonemp = .
replace prior_nonemp = 1 if last_noneduration > 0 & !missing(last_noneduration)
replace prior_nonemp = 0 if last_noneduration == 0
replace prior_nonemp = 0 if last_job == 0

* Previous job blue collar dummy
gen last_bluecollar = (last_etyp == 2) if !missing(last_etyp)

* Last duration in years for scaling
gen last_duration_yrs = last_duration / 365.25 if !missing(last_duration)

* Previous nonemployment duration in years
gen last_nonedur_yrs = last_noneduration / 365.25 if !missing(last_noneduration)

*-----------------------------*
* 2. Inspect missingness
*-----------------------------*
misstable summarize female married austrian bluecollar ///
    age age_sq ///
    ln_wage0 ln_wage0_sq ///
    endmo endy ///
    exp_years exp_years_sq ///
    last_job last_duration_yrs ///
    last_etyp prior_nonemp last_nonedur_yrs ///
    last_breaks ///
    education industry region firms

/*
We check for missingness before running the Cox model. The model will drop the observations with missingness covariates automatically, so we want to have a rough idea of how many observations will survive the estimation. 
We have 697,359 observations at first. Missing values comes from 'married', 'education', 'industry', 'region', 'firms', 'ln_wage0' and its square.
We can expect to loose roughly 150,000-200,000 observations with the estimation of the Cox model. This will leave a dataset of rougly +500,000 observations, which is totally fine.
*/	

*-----------------------------*
* 3. Survival setup
*-----------------------------*
/*
Survival analysis studies the time before an event occurs, here the time until a worker find a new job.
The issue here is that the data is censored: some workers in the data set do not find a job before the data ends (indeed, one individual has an employement duration of 10,408 days, i.e. a worker who stayed unemployed for roughly 28.5 years, and hence who stayed censored until the end of the data). We cannot use OLS in this case because it will act like we observe the full duration of unemployment of those workers, which is not the case. 
So we use survival analysis model by modeling the hazard rate, i.e. the probability for the worker who is currently unemplyoed of finding a new job at time t. This allow for taking into account censored data.
*/

stset noneduration, failure(indnempl == 1)

/*
Here, we give to Stata the following information: this dataset contains time-to-event data, and here's what you should be aware of: 
- the time variable is 'noneduration', which is the lenght of the unemployment spell in days (number of days of unemployment of a worker before finding a new job)
- the event variable is 'indnempl' which takes the value 1 if the worker finds a new job (event occurs) and 0 if the worker never observed reemployment (censored)

We found that, on a sample of 697,359 observations, we have 633,005 failures, i.e. more than 630k workers found a job, the roughly 65k workers remaining are right censored.
*/

*-----------------------------------*
* 4. Cox model for observables only
*-----------------------------------*
*The Cox model is estimated based on the set of covariates listed in the comment below Figure IV (p.1531 of the paper)

stcox ///
    female /// gender
	married /// marital status
	austrian /// Austrian nationality
	bluecollar /// "blue collar" 
    age age_sq /// age and its square
    ln_wage0 ln_wage0_sq /// log previous wage and its square
    i.endmo i.endy /// dummies for month and year of job termination
    exp_years exp_years_sq /// total years of work experience and its square
    last_job /// indicator for having a job before the one just lost
    last_duration_yrs /// the duration of the job before the one just lost
    last_bluecollar /// "blue collar" status at job prior to the one lost
    prior_nonemp /// indicator for having a prior spell of nonemployment
    last_nonedur_yrs /// the last nonemployment duration before the current spell
    last_breaks /// total number of spells of nonemployment in career (even if last_break is defined as "number of breaks in the employment career" in the dataset, it is the best proxy available measure of repeated nonemployment spells)
	i.last_recall /// a dummy for being recalled to the job before the one just lost
    i.education /// dummy for education
    i.industry /// dummy for industry
    i.region /// dummy for region of job loss
    i.firms, /// total number of employees at firm from which the work was laid off
	nohr
gen cox_hazards_sample = e(sample)
/*
We see that the number of observations used in the Cox model is  506,852, which rougly 190,000 observations less than from the initial sample, as we expected. The estimation sample is still extremely large so this is not an issue per se. 

Moreover, the Cox model converge successfully, for each iteration the log-likelihood is -5.760.810. 

For each worker, the model has estimated the predicted job-finding ability based on observales only (the linear predictor of the Cox model: X_i \beta). From this we can now compute the predicted hazard ratio. 
*/

*-----------------------------*
* 5. Predicted hazard ratios
*-----------------------------*
predict xbhat if cox_hazards_sample, xb

summ xbhat if cox_hazards_sample

gen hr_pred = exp(xbhat) if cox_hazards_sample

save "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_hazard_ratios_figure_4.dta", replace

*-----------------------------*
* 6. Collapse by tenure month
*-----------------------------*

preserve
keep if cox_hazards_sample
collapse (mean) mean_hr_pred = hr_pred, by(tenure_month)

*-----------------------------*
* 7. Plot Figure IV
*-----------------------------*
twoway ///
    (scatter mean_hr_pred tenure_month, mcolor(black) msize(small)) ///
    (lfit mean_hr_pred tenure_month if tenure_month < 36, lcolor(navy) lwidth(medthick)) ///
    (lfit mean_hr_pred tenure_month if tenure_month >= 36, lcolor(cranberry) lwidth(medthick)), ///
    xline(35.5, lpattern(dash) lcolor(gs8)) ///
    xlabel(12(6)60) ///
    xtitle("Previous Job Tenure (Months)") ///
    ytitle("Mean Predicted Hazard Ratio") ///
    title("Selection on Observables") ///
    legend(off)

restore

*=============================================================*
* FIGURE V - EFFECT OF SEVERANCE PAY ON NONEMPLOYMENT DURATION
*=============================================================*

* Load analysis data
use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_analysis.dta", clear

* Keep only bins plotted in the paper
keep if inrange(tenure_month, 13, 58)

*Figure specific sample restrictions
drop if noneduration > 730 //exluding spells longer than 2 years (2x365 days)

*Computing tenure-months average
collapse (mean) noneduration, by(tenure_month)

*Figure V
twoway ///
    (qfit noneduration tenure_month if tenure_month < 36, ///
        lcolor(navy) lwidth(medium)) ///
    (qfit noneduration tenure_month if tenure_month >= 36, ///
        lcolor(cranberry) lwidth(medium)) ///
    (scatter noneduration tenure_month, ///
        mcolor(black) msize(small)), ///
    xline(35.5, lpattern(dash)) ///
    xlabel(12(6)60) ///
    xtitle("Previous Job Tenure (Months)") ///
    ytitle("Mean Nonemployment Duration (Days)") ///
    title("Effect of Severance Pay on Nonemployment Durations") ///
    legend(off)
	
*Save sample for Figure V
save "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_figure_5.dta", replace

*=============================================================*
* FIGURE VI - EFFECT OF SEVERANCE PAY ON JOB-FINDING HAZARDS
*=============================================================*

use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_analysis.dta", clear

* Keep only bins plotted in the paper
keep if inrange(tenure_month, 13, 58)

*-----------------------------*
* 1. Construct covariates
*-----------------------------*

* months worked in past 5 years polynomial
gen mw = dempl5/30.4375
gen mw2 = mw^2
gen mw3 = mw^3

* centered months worked at 36
gen mw_c  = mw - 36
gen mw_c2 = mw_c^2
gen mw_c3 = mw_c^3

*-----------------------------*
* 2. Survival setup
*-----------------------------*

stset noneduration, failure(indnempl==1) exit(time 140) // restrict at the 20 weeks (140 days) after the job loss

/*
Here, we give to Stata the following information: this dataset contains time-to-event data, and here's what you should be aware of: 
- the time variable is 'noneduration', which is the length of the unemployment spell in days (number of days of unemployment of a worker before finding a new job)
- the event variable is 'indnempl' which takes the value 1 if the worker finds a new job (event occurs) and 0 if the worker never observed reemployment (censored)
- censor any individuals for which the length of the unemployment spell is above 140 days (20 weeks).
Hence, if an individual find a job before 140 days after job loss, it is a failure/event, and if an individual is still unemployed after 140 days after job loss the observation is censored. 

We found that, on a sample of 697,359 observations, we have 347,864 failures, i.e. more than 345k workers found a job, the roughly 350k workers remaining are right censored.
*/

*-----------------------------*
* 3. Cox model
*-----------------------------*
*The Cox model is estimated based on the set of variables described in equation 13 (p. 1535)

stcox ///
	ib35.tenure_month /// tenure-months dummy with 35 months as control group
	mw /// months worked (MW)
	mw2 /// months worked squared (MW^2)
	mw3 /// months worked cube (MW^3)
    eligible30 /// extended benefits dummy (E)
	c.mw_c#i.eligible30 /// interaction term months worked (MW) x extended benefits dummy (E)
    c.mw_c2#i.eligible30 /// interaction term months worked squared (MW^2) x extended benefits dummy (E)
    c.mw_c3#i.eligible30, /// interaction term months worked cube (MW^3) x extended benefits dummy (E)
	nohr

/*
Stata indicates that 'note: 1.eligible30#c.mw_c omitted because of collinearity.' and 'note: 1.eligible30#c.mw_c2 omitted because of collinearity.' => this is expected as mw and mw_c are linearly related. By interacting them with the dummy, some combination might be redundant, but this is not an issue for our specification here. 
*/

*-----------------------------*
* 4. Coefficients from the tenure-months dummies
*-----------------------------*

*Storing the estimated coefficients of the Cox Model
estimates store fig6

*Extracting the coefficients of the tenure-months dummy into a dataset
parmest, norestore // storing the estimates into a dataset
keep if strpos(parm, "tenure_month") // keeping only the coefficients of the tenure-month dummy

*Recovering the tenure-month number => now in the dataset the variable is named "12.tenure_month", we only need the number of month for the name of the variable, so we extract it
gen tenure_month = real(substr(parm,1,strpos(parm,".")-1))
keep tenure_month estimate stderr

*Add the ommited category (35 months) => since ib35.tenure_month makes month 35 as the reference group its coefficient is 0 and not reported in our dataset, so we add it.
expand 2 if _n==1
replace tenure_month = 35 if _n==_N
replace estimate = 0 if _n==_N
replace stderr = 0 if _n==_N

sort tenure_month

*-----------------------------*
* 5. Plot Figure VI
*-----------------------------*
twoway ///
    (scatter estimate tenure_month, mcolor(black) msize(small)) ///
    (qfit estimate tenure_month if tenure_month < 36, lcolor(navy) lwidth(medthick)) ///
    (qfit estimate tenure_month if tenure_month >= 36, lcolor(cranberry) lwidth(medthick)), ///
    xline(35.5, lpattern(dash)) ///
    xlabel(12(6)60) ///
    xtitle("Previous Job Tenure (Months)") ///
    ytitle("Average Daily Job Finding Hazard in First 20 Weeks") ///
    title("Effect of Severance Pay on Job-Finding Hazards") ///
    legend(off)

save "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_figure_6.dta", replace

*====================================================================*
* FIGURE VII - EFFECT OF SEVERANCE PAY ON JOB-FINDING HAZARDS BY WEEK
*====================================================================*

use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_analysis.dta", clear

*--------------------------------------------------*
* 1. Keep only workers close to the severance cutoff
*--------------------------------------------------*

*Restricting the sample to 33-38 months
keep if inrange(tenure_month, 33, 38)

*Defining the treatment group
gen sev_group = .
replace sev_group = 0 if inrange(tenure_month, 33, 35)
replace sev_group = 1 if inrange(tenure_month, 36, 38)

label define sevgrp 0 "No Severance" 1 "Severance"
label values sev_group sevgrp

*--------------------------------------------------*
* 2. Restricted subsample to avoid double discontinuity
*--------------------------------------------------*

* We restrict the sample to individuals with at least one month of work at another employer in the past five years. In the datasets, the best proxy is the variable empllast5y which captures days employed since last unemployment or five years before end
 
keep if empllast5y >= 30

*--------------------------------------------------*
* 3. Keep spells up to 30 weeks for the graph
*--------------------------------------------------*

*The original data is at the individual-spell level. But we want a week-by-week hazard profile, i.e. we need to evaluate for each individuals if he is still unemployed at the end of each week or not from week 1 to week 30.

* Save individual-spell data as a base
tempfile base weeks
save `base', replace

*Create a file with 30 observations: one for each week from week 1 to week 30
clear
set obs 30
gen week = _n
save `weeks', replace

*Expansion of the sample to observe every individuals at every week
use `base', clear
cross using `weeks' // N individuals x from week 1 to week 30

*--------------------------------------------------*
* 4. Construct weekly risk set and weekly exits
*--------------------------------------------------*

* The weekly risk set is composed of the individuals that are still unemployed at the beginning of a week. In week w, an individual is at risk if his unemployment spell last beyond (w-1)*7 days
gen at_risk = noneduration > (week-1)*7

* The weekly exit set is composed of the individuals that are still unemployed at the beginning of a week but not at the end of that same week, i.e. an individual who finds a job within the interval ((w-1)*7, w*7]
gen fail_week = indnempl == 1 & ///
                noneduration > (week-1)*7 & ///
                noneduration <= week*7

collapse (sum) at_risk fail_week, by(sev_group week)

*Hazard rate for each week and group: among the worker still unemployed at the beginning of week w, what fraction finds a job by the end of that week w?
gen weekly_hazard = fail_week / at_risk

*--------------------------------------------------*
* 5. Plot Figure VII
*--------------------------------------------------*
twoway ///
    (connected weekly_hazard week if sev_group == 0, ///
        lcolor(navy) mcolor(black) msymbol(none)) ///
    (connected weekly_hazard week if sev_group == 1, ///
        lcolor(cranberry) mcolor(cranberry) msymbol(o) msize(small)), ///
    xline(20.5, lpattern(dash) lcolor(gs8)) ///
    xlabel(0(10)30) ///
    xtitle("Weeks Elapsed since Job Loss") ///
    ytitle("Weekly Job Finding Hazard") ///
    title("Effect of Severance Pay on Job Finding Hazards by Week") ///
    legend(order(1 "No Severance" 2 "Severance") ///
           rows(1) ring(0) pos(6))

save "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_figure_7.dta", replace

********************************************************************************
********************************QUESTION 4**************************************
********************************************************************************

use "/Users/thibaultjannin/Desktop/DATA TASK/cashonhand_qje_code_data/data_analysis.dta", clear

*====================================================================*
* 1. CONSTRUCT COVARIATES
*====================================================================*

*There is no severance eligibility indicator in the dataset, we create one from tenure. From the paper, we know that individuals are eligible for the severance if they have worked at least 36 months in the past five years. So we use the measure of tenure in month, captured by the variable tenure_month and restrict to observations greater or equal to 36 months. 
gen severance = tenure_month >= 36

* job tenure polynomial
gen jt  = tenure_month
gen jt2 = jt^2
gen jt3 = jt^3

* centered tenure at 36
gen jt_c  = jt - 36
gen jt_c2 = jt_c^2
gen jt_c3 = jt_c^3


* months worked in past 5 years polynomial
gen mw = dempl5/30.4375
gen mw2 = mw^2
gen mw3 = mw^3

* centered months worked at 36
gen mw_c  = mw - 36
gen mw_c2 = mw_c^2
gen mw_c3 = mw_c^3

*Based on the set of covariates listed below Table II in the paper (p. 1541), we built some of the covariates from the existing variables in the dataset.

* Experience in years and square
gen exp_years = experience / 365.25
gen exp_years_sq = exp_years^2

* Age square
gen age_sq = age^2

* Log previous wage and square
gen ln_wage0 = ln(wage0) if wage0 > 0
gen ln_wage0_sq = ln_wage0^2

* Prior nonemployment indicator
gen prior_nonemp = .
replace prior_nonemp = 1 if last_noneduration > 0 & !missing(last_noneduration)
replace prior_nonemp = 0 if last_noneduration == 0
replace prior_nonemp = 0 if last_job == 0

* Previous job blue collar dummy
gen last_bluecollar = (last_etyp == 2) if !missing(last_etyp)

* Last duration in years for scaling
gen last_duration_yrs = last_duration / 365.25 if !missing(last_duration)

* Previous nonemployment duration in years
gen last_nonedur_yrs = last_noneduration / 365.25 if !missing(last_noneduration)

*====================================================================*
* 2. SURVIVAL SET UP
*====================================================================*

stset noneduration, failure(indnempl==1) exit(time 140) // restrict at the 20 weeks (140 days) after the job loss

/*
Here, we give to Stata the following information: this dataset contains time-to-event data, and here's what you should be aware of: 
- the time variable is 'noneduration', which is the length of the unemployment spell in days (number of days of unemployment of a worker before finding a new job)
- the event variable is 'indnempl' which takes the value 1 if the worker finds a new job (event occurs) and 0 if the worker never observed reemployment (censored)
- censor any individuals for which the length of the unemployment spell is above 140 days (20 weeks).
Hence, if an individual find a job before 140 days after job loss, it is a failure/event, and if an individual is still unemployed after 140 days after job loss the observation is censored. 

We found that, on a sample of 726,885 observations, we have 362,516 failures, i.e. more than 360k workers found a job, the roughly 365k workers remaining are right censored.
*/

*================*
* 3. COX MODELS 
*================*

*--------------------------------------------------*
* Table II - Column 1: without controls
*--------------------------------------------------*

eststo clear

*The Cox model is estimated based on the set of variables described in equation 14 and the description of column 1 below Table II (p. 1540-1541)

stcox ///
    severance /// indicator for eligibility for severance pay (S) 
	eligible30 /// indicator for extended benefits (E)
    jt jt2 jt3 /// third-order polynomials in job tenure (JT)
    c.jt_c#i.severance /// interaction term job tenure (JT) x severance pay dummy (S)
    c.jt_c2#i.severance /// interaction term job tenure squared (JT^2) x severance pay dummy (S)
    c.jt_c3#i.severance /// interaction term job tenure cube (JT^3) x severance pay dummy (S)
    mw mw2 mw3 /// third-order polynomials in months of work in the previous five years (MW)
    c.mw_c#i.eligible30 /// interaction term months worked (MW) x extended benefits dummy (E)
    c.mw_c2#i.eligible30 /// interaction term months worked squared (MW^2) x extended benefits dummy (E)
    c.mw_c3#i.eligible30, /// interaction term months worked cube (MW^3) x extended benefits dummy (E)
	nohr vce(cluster penr)

eststo col1

*--------------------------------------------------*
* Table II - Column 2: with basic controls
*--------------------------------------------------*

*The Cox model is estimated based on the set of variables described in equation 14 and the description of covariates of column 2 below Table II (p. 1540-1541)

stcox ///
    severance /// indicator for eligibility for severance pay (S) 
	eligible30 /// indicator for extended benefits (E)
	female /// gender
	married /// marital status
	austrian /// Austrian nationality
	bluecollar /// "blue collar"
	age age_sq /// age and its square
	ln_wage0 ln_wage0_sq /// log previous wage and its square
	i.endmo i.endy /// dummies for month and year of job termination
    jt jt2 jt3 /// third-order polynomials in job tenure (JT)
    c.jt_c#i.severance /// interaction term job tenure (JT) x severance pay dummy (S)
    c.jt_c2#i.severance /// interaction term job tenure squared (JT^2) x severance pay dummy (S)
    c.jt_c3#i.severance /// interaction term job tenure cube (JT^3) x severance pay dummy (S)
    mw mw2 mw3 /// third-order polynomials in months of work in the previous five years (MW)
    c.mw_c#i.eligible30 /// interaction term months worked (MW) x extended benefits dummy (E)
    c.mw_c2#i.eligible30 /// interaction term months worked squared (MW^2) x extended benefits dummy (E)
    c.mw_c3#i.eligible30, /// interaction term months worked cube (MW^3) x extended benefits dummy (E)
	nohr vce(cluster penr)

eststo col2

*--------------------------------------------------*
* Table II - Column 3: with full controls
*--------------------------------------------------*

*The Cox model is estimated based on the set of variables described in equation 14 and the description of covariates of column 3 below Table II (p. 1540-1541)

stcox ///
	severance /// indicator for eligibility for severance pay (S) 
	eligible30 /// indicator for extended benefits (E)
    female /// gender
	married /// marital status
	austrian /// Austrian nationality
	bluecollar /// "blue collar" 
    age age_sq /// age and its square
    ln_wage0 ln_wage0_sq /// log previous wage and its square
    i.endmo i.endy /// dummies for month and year of job termination
    exp_years exp_years_sq /// total years of work experience and its square
    last_job /// indicator for having a job before the one just lost
    last_duration_yrs /// the duration of the job before the one just lost
    last_bluecollar /// "blue collar" status at job prior to the one lost
    prior_nonemp /// indicator for having a prior spell of nonemployment
    last_nonedur_yrs /// the last nonemployment duration before the current spell
    last_breaks /// total number of spells of nonemployment in career (even if last_break is defined as "number of breaks in the employment career" in the dataset, it is the best proxy available measure of repeated nonemployment spells)
	i.last_recall /// a dummy for being recalled to the job before the one just lost
    i.education /// dummy for education
    i.industry /// dummy for industry
    i.region /// dummy for region of job loss
    i.firms /// total number of employees at firm from which the work was laid off
	jt jt2 jt3 /// third-order polynomials in job tenure (JT)
    c.jt_c#i.severance /// interaction term job tenure (JT) x severance pay dummy (S)
    c.jt_c2#i.severance /// interaction term job tenure squared (JT^2) x severance pay dummy (S)
    c.jt_c3#i.severance /// interaction term job tenure cube (JT^3) x severance pay dummy (S)
    mw mw2 mw3 /// third-order polynomials in months of work in the previous five years (MW)
    c.mw_c#i.eligible30 /// interaction term months worked (MW) x extended benefits dummy (E)
    c.mw_c2#i.eligible30 /// interaction term months worked squared (MW^2) x extended benefits dummy (E)
    c.mw_c3#i.eligible30, /// interaction term months worked cube (MW^3) x extended benefits dummy (E)
	nohr vce(cluster penr)

eststo col3

*Exporting the table in latex

esttab col1 col2 col3 using "tableII_replication.tex", ///
    replace ///
    keep(severance eligible30) ///
    b(%9.3f) se(%9.3f) ///
    nostar ///
    stats(N, fmt(%9.0fc) labels("Sample Size")) ///
    mtitles("No controls" "Basic controls" "Full controls") ///
    title("Effects of Severance Pay and EB on Nonemployment Duration: Hazard Model Estimates") ///
    label
