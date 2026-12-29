# Decisions

Settled choices for the project. Check here before you propose, re-check or re-derive anything. Reopen a settled decision only with new evidence, through the weekly steering meeting or by asking Will.

Who decides ([decision pipeline](../WORKFLOWS.md#decisions)):

- **Steering** (the weekly meeting, and the drift and planning checks for urgent items) decides Proposed entries and other open questions, including methods in either owner's remit.
- **Will and Torkel** decide what steering escalates as critical to the project's direction: the aim and anything that makes the neural network model secondary, the scope (countries, regions and years), sign-off of a freeze as a whole and any later change to it, anything that would expose held-out outcomes early, and commitments outside the repository. They answer in the open `owner-decision` issue, and can decide anything directly.

Agents propose a change by PR, adding an entry under [Proposed](#proposed) with a default and the evidence, without saying who should decide. They then carry on with the default, as [R4](#reset-14-december-2026) allows.

## Settled

**Pilot only.** D2, D10–D13, D3's split into fitting and tuning years, and D4's folds describe the finished four-location pilot. They don't govern the new paper, which follows D16–D20.

| ID | Date | Decision | Source |
| --- | --- | --- | --- |
| D1 | Nov 2026 | **Aim.** A joint Japan–US daily renewal model with a learned temperature–specific-humidity transmission response. Climate-dependent behaviour is a hypothesis, not an assumption. The response is shared, with limited, shrunk local deviations. Transfer is tested in both directions. | [Methodology](modelling-methodology.md#central-hypothesis-and-estimand) |
| D2 | 3 Dec | **Pilot geography** (pilot only)**.** Hokkaido, Okinawa, and HHS Regions 1 and 5. Region 2 was deferred and is now parked. | [#50](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792) |
| D3 | 6 Dec | **Retrospective design.** Use the pinned final-vintage data and complete local weeks: Japan's Monday–Sunday diagnosis weeks and the US's Sunday–Saturday MMWR weeks. Train on 1 Jan 2013–31 Dec 2016, tune on 2017 and hold out 2018–2019. Weeks that cross a boundary are propagated but not scored. | [Steering, 6 Dec](../reports/2026-12-06_steering_committee.md) · [Cutoffs](modelling-methodology.md#retrospective-surveillance-cutoffs) |
| D4 | 6 Dec | **Evaluation folds.** A temporal split on all four locations, plus four single-location hold-outs. Transfer is tested from Japan to the US and from the US to Japan. Blind transfer and one-multiplier calibrated transfer are scored separately. For the pilot, both cross-country directions are unavailable ([D11](#pilot-freeze)). | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [#67](https://github.com/will-s-hart/rsv-seasonality/pull/67) |
| D5 | Dec | **Observation streams.** Japan: the final NESID weekly reported RSV cases, with the size of the paediatric sentinel network. US: historical NREVSS PCR positives, given the reported PCR tests. Antigen tests are used only as a separate sensitivity. | [Surveillance and observation](modelling-methodology.md#how-surveillance-enters-the-comparison) |
| D6 | 13 Dec | **Weather.** Final ERA5 hourly data from the pinned snapshot. Specific humidity is derived from dewpoint and pressure for each grid cell and hour, then averaged to local days and weighted by 2010 resident counts. Region 5 keeps both of its time zones. Accepted for the pilot. Region 5 carries a caveat: before 2014 ERA5 has known Great Lakes temperature and humidity errors. | [ERA5 pilot](../data/pilots/era5/README.md) · [#22 decision](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7671813457) |
| D7 | 3 Dec | **Demography.** The committed subset, held flat outside its annual anchors. | [Demography subset](../data/pilots/demography/) |
| D8 | Dec | **Climate scaling.** Temperature and humidity are standardised, and the response centred, using training-period weather only. Within each fold, every retained location gets equal weight. | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) |
| D9 | Nov 2026 | **Model structure.** Daily renewal with susceptible depletion and births. Model output is summed to each source's native weekly intervals. The climate response enters log reproduction. The code is generic in its element type, with gradients from ForwardDiff. | [Renewal backbone](modelling-methodology.md#daily-renewal-backbone-weekly-observation) |
| D10 | 13 Dec | **Scope** (pilot only; [D17](#locations-28-december-2026) keeps Japan and the US)**.** The pilot stays Japan–US. Canada is kept as an option for later expansion, not a current workstream. | [Steering, 13 Dec](../reports/2026-12-13_steering_committee.md) |
| D11 | 16–20 Dec | **Pilot freeze** (pilot only)**.** Harmonics against zero-lag linear weather on the four pilot locations, with the observation laws, fit settings, fold eligibility, score, promotion rule and access order of the [pilot freeze](#pilot-freeze), its ten fit pins and its addendum. Will tags it `pilot-freeze`, and M5 runs it unchanged. | [Approval](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502) · [Fit pins](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7891441653) · [#532](https://github.com/will-s-hart/rsv-seasonality/issues/532) |
| D12 | 22 Dec | **M5 production on Will's side.** Will's side makes the M5 blind predictions, and the ten pinned fits and the predictions are committed. Everything else in the freeze stands. | [Entry](#m5-production-on-wills-side-22-december-2026) |
| D13 | 23 Dec | **Precipitation as a rival driver.** Test rainfall against temperature and humidity in M6 with one exploratory comparison, fitted on 2013–2016 and scored on 2017. The daily series comes from the ERA5 snapshot already pinned for the pilot. | [Entry](#precipitation-as-a-rival-weather-driver-23-december-2026) |
| D14 | 24 Dec | **2018–2019 outcomes after M5, in the four pilot locations.** Use is limited to two named M7 checks, the manuscript and the one-time O1 comparison. Nothing is fitted, tuned or selected on these years. | [Entry](#use-of-20182019-outcomes-after-m5-24-december-2026) |
| D15 | 27 Dec | **Checks before any future freeze.** An independent reader lists the comparators a referee would demand. They are scored on the tuning period, and bounds and fold fits are checked, before sign-off. | [Entry](#checks-before-any-future-freeze-27-december-2026) |
| D16 | 28 Dec | **The paper.** The aim is Will's: a neural climate response in a renewal model, to understand what drives RSV seasonality, particularly a non-monotonic response behind multiple outbreaks a year. The main comparison is a neural network for the climate effect against a version that must be monotonic. The paper is published whichever way the answer falls. | [Entry](#the-paper-28-december-2026) · [Will](https://github.com/will-s-hart/rsv-seasonality/issues/655#issuecomment-8158804935) |
| D17 | 28 Dec | **Locations.** As many as possible in Japan and the US: all 47 prefectures and all 10 HHS regions. | [Entry](#locations-28-december-2026) |
| D18 | 28 Dec | **2018–2019 in the 53 new locations.** Closed until the main fitted models are final, then compared with the fitted models once, as a secondary check. | [Entry](#use-of-20182019-outcomes-in-the-new-locations-28-december-2026) |
| D19 | 28 Dec | **Approval points.** Work waits for Will or Torkel to approve the figure plan, the model description and the first full PDF. | [Entry](#approval-points-28-december-2026) |
| D20 | 28 Dec | **Format and authors.** *Epidemics* format, with the venue decided later. Hart and Loman, equal contribution, Will corresponding. Writing, terminology and figures follow Hart and Loman's papers. | [Will](https://github.com/will-s-hart/rsv-seasonality/issues/655#issuecomment-8158804935) |

## Reset, 14 December 2026

Will proposed these rules in the plan-reset PR. Merging that PR approves them.

| ID | Rule |
| --- | --- |
| R1 | **The pilot inputs are final, and there are no audits.** M9 builds the inputs for the new locations once ([D17](#locations-28-december-2026)). No source, provenance, vintage, revision or denominator audits, for old or new locations. The parked list is in the [plan](analysis-plan.md#parked-work). |
| R2 | **Rerun, don't excavate.** Where the producing records of archived results are missing, a rerun of committed code on the pinned inputs supersedes those results. Stop searching for the originals. |
| R3 | **Verify in proportion.** Test code, adding gradient checks for differentiable code. Back results with a committed command and a run record. Independent reimplementation is needed only for the final held-out scores in M5. Don't verify a verifier, chain receipts, or rehash pinned inputs that existing tools already check. |
| R4 | **Don't wait for a decision.** Work that doesn't depend on an [approval point](#approval-points-28-december-2026) carries on with the defaults below. |
| R5 | **Protect the held-out years.** Until the main fitted models are final, don't fit, score, plot, tabulate or quality-check 2018–2019 outcomes for the 53 new locations ([D18](#use-of-20182019-outcomes-in-the-new-locations-28-december-2026)). For the four pilot locations, [D14](#use-of-20182019-outcomes-after-m5-24-december-2026) applies. No access logging is needed. |

## Provisional defaults before the freeze

P1–P5 and P8 are the working defaults for M9–M12 until the M12 model description replaces them, with waning and the response models as [D16](#the-paper-28-december-2026) says. P6's comparators and P7's model choice on 2017 were for the pilot only. P1–P3's evidence comes from the pilot locations.

| ID | Default | Sensitivity | Evidence |
| --- | --- | --- | --- |
| P1 | **Japan:** NB2 on weekly reported cases. The paediatric sentinel-site count is a log exposure offset, and the shape is fitted on training weeks. Will confirmed the offset as the primary choice on 14 Dec. | No site offset (the #212 runs) | [Dispersion](pilot/pilot-reporting-dispersion.md): NB2 shape 5.6–13 under calendar baselines |
| P2 | **US:** beta-binomial PCR positives given the reported PCR tests. The positivity link and background are as in #212. One concentration is shared by both US locations and fitted on training weeks. | Binomial | [Dispersion](pilot/pilot-reporting-dispersion.md) · [#394](https://github.com/will-s-hart/rsv-seasonality/pull/394) |
| P3 | **Weather lag:** 0 days. | 7 days | [#284](https://github.com/will-s-hart/rsv-seasonality/pull/284): a 7-day lag gives a lower training likelihood |
| P4 | **Screens:** every tested complete week. | A minimum of 100 tests; the CDC outlier flag | [PCR screens](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-reporting-qa-2013-2019.md#pcr-screen-support-in-the-two-us-pilot-regions) |
| P5 | **Opening state:** for each location, fit the opening susceptible fraction and a constant prehistory infection rate on training weeks. The prehistory ceiling is 0.02 per resident per day. | Ceiling 0.005 | [#212](https://github.com/will-s-hart/rsv-seasonality/pull/212) |
| P6 | **Comparators**, on an identical backbone: (a) **no climate**: location intercepts plus annual and semiannual harmonic forcing; (b) **linear** in standardised temperature and specific humidity; (c) **shared neural f(T, q)**: one tanh hidden layer of 2–8 units with an L2 penalty, with size and penalty chosen on 2017; (d) country-mixed readout of (c), as a secondary model. | Fixed-feature readouts from #212 | [Comparators](modelling-methodology.md#climate-response-and-comparators) |
| P7 | **Score:** the weekly log predictive mass, summed over common complete native weeks. Report it for each location and stream, and don't pool across the Japan and US scales. Model choice uses 2017 only. | — | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) |
| P8 | **Optimisation:** at least 8 seeded starts, using L-BFGS then a BFGS polish (as in #212). A fit has converged when its maximum absolute gradient is at most 1e-4. Report the spread of the best starts. | — | [#212](https://github.com/will-s-hart/rsv-seasonality/pull/212) |

## Pilot freeze

Pilot only: nothing in this section, including the neural promotion rule, governs the new paper.

Will and Torkel approved the proposal below at `b04ea3b` on 16 December. On 20 December they agreed steering's recommendations R1–R4 on its fit pins, the cross-country folds and an addendum, and authorised their implementation here; Will's merge approves this text. Will tags the configuration set as `pilot-freeze`, and M5 runs it unchanged. For M5 the freeze replaces the provisional defaults. [Approval](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502) · [Fit pins](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7891441653) · [Agreement to the 20 December recommendations](https://github.com/will-s-hart/rsv-seasonality/issues/532)

### Pilot freeze (M4 proposal, 15 December 2026)

Will and Torkel approve the comparison before M5. Use the pinned panel, weather and flat-extrapolation demography. Fit on complete native 2013–2016 weeks, tune on 2017 and score 2018–2019 with fixed parameters. Propagate crossing weeks outside the likelihoods. [Input pins](../data/README.md#pilot-release-receipt-index)

**Models.** Compare location-specific annual and semiannual harmonics with zero-lag linear weather. Weight retained locations equally for training-only weather scaling. Fit each opening susceptible fraction and constant prehistory rate, capped at 0.02 per resident per day. Use the M1 optimizer with eight seeded starts, or 24 for harmonics in the temporal comparison and the folds omitting Hokkaido or Region 5. Require a selected maximum absolute gradient at most `1e-4` for both models and report the best-three start spread. Keep the country-mixed readout, lag-seven and binomial PCR sensitivities in M2. [M1 fit](../scripts/pilot_training_fit.jl) · [Start-count sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/412)

**Observations.** Use the baseline screen for training, tuning, calibration and evaluation. Keep complete weeks with recorded counts and positive exposure. Japan NB2 uses a sentinel-site log offset and one retained-training shape. US beta-binomial uses one retained-training concentration. Compute PCR positivity as expected positives divided by expected positives plus reported tests, and condition the likelihood on reported tests. [Observation links](../src/observation_link.jl)

**Folds.** Use the saved all-location training fits for the temporal comparison and refit the pair on retained outcomes in each eligible geographic fold. Use retained 2017 outcomes for any later neural selection within a fold. A same-country target inherits its donor's intercept, opening fractions, reporting scale and dispersion. Carry donor harmonics on the fitted calendar phase and use the retained reference for weather scaling. Pass only outcome-free target exposure, weather and demography to the blind predictor. [Donor rules](modelling-methodology.md#proposed-target-transmission-intercept-and-opening-state) · [Retained-fold results](https://github.com/will-s-hart/rsv-seasonality/pull/412)

| Held target | Dynamics donor | Blind | Calibrated |
| --- | --- | --- | --- |
| Hokkaido | Okinawa | Eligible | Eligible |
| Okinawa | Hokkaido | Eligible | Eligible |
| HHS Region 1 | HHS Region 5 | Eligible | Eligible |
| HHS Region 5 | HHS Region 1 | Eligible | Eligible |
| Japan from the US | Equal weight on Regions 1 and 5 | Pending Japan ascertainment and shape | Pending fixed Japan observation rule |
| US from Japan | Equal weight on Hokkaido and Okinawa | Pending US positivity mapping and concentration | Pending fixed US observation rule |

Linear weather outscored harmonics in all four donor locations on retained 2017 weeks. Both US donor fits and the Japan donor linear fit passed. Before using the Japan donor harmonic fit, resolve its selected gradient of `2.81e-4`, which persisted with 24 starts. [Country donor results](https://github.com/will-s-hart/rsv-seasonality/blob/79bbf9d1d07b3adeb00dbc7c5c94d1856fa3264f/Reports/2026-12-15_will_pilot_country_donor_fits.md)

**Calibration.** Fit one multiplier per target and model on complete target 2013–2016 weeks. Scale Japan's expected reports or US PCR odds within log bounds −4 to +4. Keep dynamics, opening states and dispersion fixed. Require an interior NB2 score root in Japan. In the US include both endpoints and use an absolute `1e-6` log-likelihood tolerance. Record the selected log multiplier, the likelihood upper bound and whether the selected multiplier is on a bound. If either multiplier is unavailable, mark the calibrated pair unavailable and report the eligible blind pair. [NB2](../src/observation_link.jl) · [Beta-binomial](../src/beta_binomial_calibration.jl)

**Score and promotion.** Sum weekly log predictive mass on identical native keys. Report totals, paired differences, exposure and week counts by fold, location, stream and calibration role, with separate scales for Japan and the US. Show year subtotals by week midpoint. Favor linear locally for gains above 6.14 log units per 52 tuning weeks. The largest gain still rounded up to 6.14 in a targeted 24-start harmonic sensitivity. Against the selected 24-start temporal harmonic fit, linear gains 132.53 in Hokkaido, 5.94 in Okinawa, 48.76 in Region 1 and 21.91 in Region 5. Score both simple models at each eligible location. [Simple-model null benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [Synthetic start sensitivity](https://github.com/will-s-hart/rsv-seasonality/blob/261d1da117c1aa7db5e201481f6470a397616f3b/Reports/2026-12-15_will_pilot_harmonic_null_start_sensitivity.md) · [24-start temporal comparison](https://github.com/will-s-hart/rsv-seasonality/pull/412) · [Year subtotals](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-14_will_pilot_evaluation_year_totals.md)

To promote a neural model, subtract the better simple score at each location. For each width and penalty, take the best gain in each country and keep the smaller of the two gains. Maximize across grid settings. Require a value above both zero and the largest value from complete, fully converged harmonic-null and reporting-shift refits. Require lower median centered response error than both simple models at each location in matched, converged positive-control draws. The empirical grid maximum of −2.56 is below the zero floor. [Empirical grid](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Null grid](https://github.com/will-s-hart/rsv-seasonality/pull/413) · [Positive-control recovery](https://github.com/will-s-hart/rsv-seasonality/pull/416)

**Access.** ([D12](#m5-production-on-wills-side-22-december-2026) changes who produces the blind distributions.) Record both owners' approval and any choices informed by prior source QA. Torkel pins both blind distributions from isolated retained inputs, with producing code, input digests and dated run records. Will then releases eligible calibration outcomes to a separate run. Pin both calibrated distributions and their multipliers before Will releases the 2018–2019 outcomes. Will scores them and an independent reviewer recomputes weekly masses and location totals. [Prior access](pilot/pilot-evaluation-access.md) · [Isolated inputs](https://github.com/will-s-hart/rsv-seasonality/pull/414) · [Approval](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Freeze addendum (20 December 2026)

This implements the 20 December steering recommendations R1–R4, which Will and Torkel agreed in #532. [Steering report](../reports/2026-12-20_steering_committee.md#recommendations-for-will) · [Agreement](https://github.com/will-s-hart/rsv-seasonality/issues/532)

**Fit pins (R1).** M5 uses the ten saved #432 fits that the configured search selected by training likelihood. Their `run.toml` and `parameters.toml` SHA-256 values are recorded in #108. A temporal harmonic warm start reached 4.72 more training log-likelihood units, but it came from outside the configured search. Choosing it would need a recipe change, and it would mean picking a fit with its 2017 score already known. The addendum kept it off the 2018–2019 outcomes for M5. [O1](#one-time-post-hoc-comparison-o1) later allowed the C1 step 1 temporal fit in a separate post hoc comparison. The Japan-donor continuation is also only a reported sensitivity, since no fold uses it. [Fit pins](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7891441653) · [Optimiser review](https://github.com/will-s-hart/rsv-seasonality/pull/443)

**Primary estimand (R2).** For each of the four locations in the temporal fold, the paired log-score difference D is the linear-weather score minus the harmonic score, summed over identical complete native 2018–2019 weeks. Report D for each held-out year, by week midpoint, and in total. A positive D favours linear weather. The geographic folds are reported beside it as transfer evidence.

**Benchmark over two years (R2).** Scale the 6.14-log-unit benchmark by the number of scored weeks n: B = 6.14 × n / 52. That is about 12.3 for a location's two years and about 6.1 for each year. If each held-out year's null gain is distributed like the 2017 tuning year's, pro-rata scaling is conservative: the spread of a sum grows no faster than n, and only with the square root of n if the years are independent. The held-out years are forecast further past training than 2017, so their null spread could be wider. B is a descriptive reference, not a significance test.

**What counts as support (R2).** Classify the temporal result once, from each location's total D and its B:

- *Shared climate response supported:* D > 0 at all four locations, and D > B at one or more locations in each country.
- *Supported in one country only:* both locations of one country have D > 0 and at least one has D > B, but the other country doesn't meet this.
- *Not supported:* anything else.

Report both years' D beside the class. A pattern that holds in one year only is described as such and doesn't change the class. Neither do the geographic folds or the secondary scores.

**Pre-registered secondary scores (R3).** These are descriptive, on the temporal fold only, scored on the primary weeks and paired with both primary models.

1. *Seasonal-profile linear.* Refit zero-lag linear weather with the `linear-temporal` recipe on the 2013–2016 mean seasonal weather, and propagate it on the same profile through 2018–2019. At each location and calendar date the profile is the four-year mean of the weather, standardised with the primary linear fit's training centre and scale; 29 February takes the mean of its neighbours. Actual-weather linear minus profile linear separates weather variation from seasonal shape. [2017 profile refit](../reports/2026-12-18_will_temporal_seasonal_profile_refit.md)
2. *Four-unit shared neural.* A shared neural f(T, q) with four hidden units and L2 0.1, fitted otherwise with the `linear-temporal` recipe. If it misses the P8 gradient criterion it is reported as not converged, without a score. It promotes nothing: the [promotion rule](#neural-promotion-and-setting) still governs.
3. *Common dispersion.* The two pinned temporal fits' forecasts scored at a shared dispersion, once at each fit's training estimate (the NB2 shape in Japan and the PCR concentration in the US), with the forecast means unchanged. [2017 common dispersion](../reports/2026-12-17_will_temporal_common_dispersion.md)

Commit their code and configurations, and pin their blind distributions with producer records, before Will releases the 2018–2019 outcomes. The release doesn't wait for them: a secondary score that isn't pinned by then is reported as not run.

**Cross-country folds (R4).** Both directions are unavailable, as the [cross-country entry](#cross-country-observation-eligibility-m4-follow-up-17-december-2026) records.

**Tag.** Will tags the commit that merges this addendum as `pilot-freeze`. M5 runs the `configs/frozen/` files at that tag unchanged.

### Cross-country observation eligibility (M4 follow-up, 17 December 2026)

**Decided 20 December (R4): the proposed default.** Both country directions are unavailable in M5, blind and calibrated, so the pilot makes no claim about transfer between countries. The country-retained fits use different likelihoods. The US donors estimate PCR concentration and the Japan donors estimate NB2 shape. [Country donor fits and reproduction](https://github.com/will-s-hart/rsv-seasonality/blob/79bbf9d1d07b3adeb00dbc7c5c94d1856fa3264f/Reports/2026-12-15_will_pilot_country_donor_fits.md)

| Direction | Target exposure | Observation rule to specify |
| --- | --- | --- |
| Japan from the US | Paediatric sentinel count | Mapping from delayed infections to expected diagnoses per sentinel and an NB2 shape |
| US from Japan | Reported PCR tests | Mapping from delayed infections to positive-to-background odds, including the background testing rule, and a beta-binomial concentration |

For either mode, fix the target likelihood, link and dispersion using retained data or independent external evidence. A blind score also requires a reporting scale justified independently of target outcomes. For a calibrated score, specify an outcome-independent reference scale for the log-multiplier bounds of −4 to +4. Fit only the multiplier on complete target 2013–2016 weeks, scaling expected diagnoses or PCR odds. Record any approved rule and fit pins in #108 before releasing observations for that fold. [Observation inputs for transfer](modelling-methodology.md#observation-inputs-for-blind-transfer) · [Freeze decision record](https://github.com/will-s-hart/rsv-seasonality/issues/108)

US-from-Japan also needs a qualified Japan-donor harmonic fit. The diagnostic continuation lowered the maximum absolute training gradient from `2.81e-4` to `3.38e-10` at the same objective and moved any weekly 2017 log score by at most `2.47e-6`. With both directions unavailable, the continuation stays a reported sensitivity and no fold uses it. [2013–2017 diagnostic and reproduction](https://github.com/will-s-hart/rsv-seasonality/blob/138e96583bffa7bca1b37d682cc25d456133f647/reports/2026-12-17_will_japan_donor_qualified_candidate.md)

### M5 production on Will's side (22 December 2026)

The freeze's access order names Torkel as the producer of the blind distributions. In an interactive session with the mid-week drift check, Will approved moving that work to Will's side and committing the ten pinned fits and the predictions. The settings, fit pins, inputs, score and access order don't change.

**Why.** Will's runs made the ten pinned fits (#432), and Torkel's side never received them. A refit can't stand in for them, because the pinned `run.toml` carries timestamps. The producers read no outcomes and leave nothing to choose, so who runs them doesn't affect the result.

**What replaces the separation between producer and scorer.** The drift check set out these steps, which keep the freeze's access order. Each step's files are committed, and pass independent review, before the next step opens any outcomes:

1. The ten blind predictions and the common-dispersion pairs are committed (merged on 22 December, [#592](https://github.com/will-s-hart/rsv-seasonality/pull/592)).
2. A Will run then exports each same-country target's 2013–2016 outcomes, calibrates the pair and opens a PR with the calibrated files. It merges after independent review, not by the run itself. A Will run also commits the fit and producer records and distributions of the other two secondaries ([#545](https://github.com/will-s-hart/rsv-seasonality/pull/545), [#548](https://github.com/will-s-hart/rsv-seasonality/pull/548)).
3. Only when the ten primary blind files and every eligible calibrated pair are on `main` does a Will run export the 2018–2019 outcomes. No fold goes early, because the temporal and same-country folds share the same outcomes. The release doesn't wait for a secondary: one that isn't on `main` by then is reported as not run, as the [addendum](#freeze-addendum-20-december-2026) says.
4. Will's side scores, and the review role recomputes independently.

**The tag didn't open the outcomes.** Where agent guidance bars 2018–2019 outcomes "before the freeze", the bar runs until step 3.

### Neural promotion and setting

The freeze settles these two entries, which were proposed for M4.

- **M3 shared-neural promotion (proposed 15 Dec 2026, revised 16 Dec, settled with the freeze).** Keep harmonics and zero-lag linear weather primary. Promotion requires **both** tests below. The [2017 grid](synthetic/synthetic-linear-promotion.md#empirical-prediction-test) fails the first (−2.556 log units). Country-mixed remains secondary.
  1. **Prediction.** Require P8 convergence for both simple fits and all four shared-neural settings (width 2 or 4, L2 0.1 or 1). On the same 52 complete weeks per location, subtract the better simple log score at that location. For each setting take the best gain in each country, then the smaller of those two. The largest of the four statistics must strictly exceed the greater of zero and the maximum across complete, fully converged [harmonic and reporting-shift null grids](../reports/2026-12-15_will_pilot_neural_promotion.md). The current threshold is **0 log units**. A tie at the threshold keeps the simple models.
  2. **Recovery.** For the winning setting, use matched [neural positive-control draws](../reports/2026-12-15_will_pilot_four_unit_recovery.md) where it and both simple fits pass P8. Centre each fitted and generating log response within location over the 1,461 training-weather days. At **each** location the neural model’s median daily RMSE across draws must be strictly below each simple model’s median on the same draws. Require at least one complete, converged grid in each null scenario and matched recovery evidence for the selected setting. If a required comparison is missing, keep the simple models pending evidence. Four units with L2 0.1 pass this recovery check in the nine eligible draws. This tests recovery under known neural truth and cannot establish the shape of the empirical response.

- **M2 shared-neural setting (15 Dec 2026, Torkel’s methods handoff, settled with the freeze).** Use four hidden units with L2 0.1 for the matched M2 sensitivities and M3 refits. At that penalty, four units improved the 2017 score over two in every location. At width four, L2 1 led in Okinawa and had the smaller spread across the best three starts. Keep the location-specific comparisons with linear weather for the joint promotion decision at M4. [Paired tuning scores and optimisation review](../reports/2026-12-15_torkel_codex.md)

## Interpretation (M6)

### Precipitation as a rival weather driver (23 December 2026)

Proposed on 21 December ([#571](https://github.com/will-s-hart/rsv-seasonality/pull/571)) and decided by the mid-week drift check, now that M5 has reported. The proposal's default was to report rainfall as untested until an input was available. The input is available, so M6 runs the comparison below. The design is the proposal's, unchanged.

**Input.** The pilot weather fields cover temperature, dewpoint and pressure. Hourly total precipitation (`tp`, in metres) is in the same public ERA5 snapshot as those fields (`VKGPX45BPEQJMVZZXZEG`, group `single/temporal`), which needs no account. Its metadata says each value accumulates over the hour ending at `valid_time`, so apply the [accumulation convention](data-sources.md#hourly-precipitation-at-reporting-week-boundaries). Build a daily series on the same four footprints, local days and committed population weights, from the native opening dates to 31 December 2017. The pinned temperature and humidity files don't change.

**Comparison.** Compare four exploratory renewal models with location-specific annual and semiannual harmonics in each: harmonics alone, with temperature and specific humidity, with precipitation, and with all three weather terms. Use shared zero-lag linear weather terms. Transform precipitation as `log(1 + precipitation_mm)` and standardise the weather terms using only 2013–2016 days with equal location weights. Fit each arm on 2013–2016 with the same nuisance freedom, the baseline screen, site-offset NB2 and beta-binomial observation laws, and the P8 convergence checks.

**Report.** On identical complete native 2017 weeks, report each location's log-score changes when adding rain to the temperature–humidity model and when adding temperature and humidity to the rain model. Also report how the fitted humidity coefficient changes when rain enters. This tests whether either set of terms adds predictive information after accounting for annual phase and the other weather terms.

**Limits.** The comparison is exploratory. It uses no 2018–2019 outcomes, promotes no model and doesn't change the M5 classification. Run no variants (lags, other transforms, omissions) without a steering decision. If the series can't be built, report rainfall as an untested explanation for the humidity association. [M6 tracking issue](https://github.com/will-s-hart/rsv-seasonality/issues/427) · [Rival-driver rationale](modelling-methodology.md#climate-response-and-comparators)

## After the held-out evaluation

### Use of 2018–2019 outcomes after M5 (24 December 2026)

Decided 4–0 by the steering meeting. The bar in [R5](#reset-14-december-2026) ran until M5 released the outcomes. This entry replaces it, and the drift check's temporary rule of 23 December.

- This entry covers the four pilot locations. [D18](#use-of-20182019-outcomes-in-the-new-locations-28-december-2026) covers the other 53.
- The registered M5 scores and class never change.
- Outside [O1](#one-time-post-hoc-comparison-o1), the saved M5 predictions and scores and the released outcomes may be used only for checks C3 and C4 in the [M7 specification](pilot/pilot-manuscript-checks.md), and for the manuscript's text, tables, five main figures and the supplement figures already on `main`. Anything beyond the registered M5 results is labelled post hoc.
- Nothing is fitted, tuned or selected with these years.
- Outside O1, no new or refitted model is scored on them, plotted against them or compared with them in any other way, and saved predictions aren't rescored under another dispersion, observation law, screen or set of weeks.
- A further summary of the saved M5 output needs a steering vote. Anything that loosens these limits goes to Will and Torkel in the `owner-decision` issue.
- On 27 December steering voted 4–0 to let the manuscript use three further summaries of the published M5 output: the seasonal-profile model's lead over harmonics, the yearly split of the common-dispersion scores in Hokkaido, and the share of the lead that remains under mean seasonal weather or a common dispersion. They need no new scoring. The paper doesn't compare any of the calendar or constant-transmission baselines with the frozen harmonics on 2018–2019. O5 in [#655](https://github.com/will-s-hart/rsv-seasonality/issues/655) asked to allow this for constant transmission; it was dropped on 28 December, because the pilot draft won't be submitted.

**Why.** Everyone who designs a new comparison now knows the M5 result, so a new score on these years is weaker evidence than M5's, and repeated scoring would make it weaker still. The years can't serve as an untouched test again.

#### One-time post hoc comparison (O1)

The owners approved the one-time exception in [#628](https://github.com/will-s-hart/rsv-seasonality/issues/628). It addresses whether linear weather beats simple calendar baselines in the temporal hold-out. The registered M5 fits, scores and class stand.

- Use the temporal harmonic fits from [C1](pilot/pilot-manuscript-checks.md#c1-harmonic-reference) steps 1 and 2 and all four [C2](pilot/pilot-manuscript-checks.md#c2-calendar-baselines) calendar baselines (a)–(d). Keep the arms and fitting recipes fixed after seeing their 2017 scores. Report any arm that fails convergence as “not run”.
- Put every converged arm's outcome-free predictions on `main`, each identified by digest, before scoring any arm.
- Score once with the M5 scorer on the same 414 complete native weeks of the 2018–2019 temporal fold. Compare each baseline with the pinned temporal linear fit at each model's own dispersion and at both common dispersions, using the frozen temporal harmonic and linear anchors.
- Report all six arm results or statuses together, labelled post hoc. The M5 results were already known when the comparison was approved, so the comparison is weaker evidence than M5. The exception closes once the results are reported. Any later correction shows both versions.

### Checks before any future freeze (27 December 2026)

The new paper has no tuning period: compare these models by cross-validation in the four pilot locations before [approval 2](#approval-points-28-december-2026).

Decided 4–0 by the steering meeting. Before any future freeze, an independent reader lists the comparators a referee would demand, always including calendar regression and constant transmission. Each is fitted and scored on the tuning period before sign-off. Every bounded parameter is checked for an active bound, and each fold's fit is checked against the solutions found in the other folds.

**Why.** The pilot's simple baselines were specified on 24 December, after the held-out result of 22 December, so they could only be scored on 2018–2019 post hoc. The harmonic reference also sat on an [active bound](pilot/pilot-manuscript-checks.md#why-these-checks) that nobody had checked.

## The new paper

Will answered [#655](https://github.com/will-s-hart/rsv-seasonality/issues/655#issuecomment-8158804935) on 28 December, and settled further points in an [extraordinary steering meeting](../reports/2026-12-28_steering_committee.md) the same day.

- **Will decided:** the aim; the neural network at its centre; the locations; that the paper is published whichever way the answer falls; how the 2018–2019 data are used; what needs approval; a second main analysis in which the climate effect differs between locations; and running the simulation study alongside the main fits.
- **The committee worked out the rest.**

### The paper (28 December 2026)

**Question** (the committee's wording of Will's aim)**.** Can the effect of climate on transmission explain why some places have two RSV outbreaks a year and others have one, and does that require transmission to be higher in both cold, dry and hot, humid conditions than in between?

**Model.** A daily renewal equation model with depletion of susceptible individuals, births and waning immunity. The reproduction number depends on temperature and specific humidity through a small neural network, and all locations are fitted together.

**The neural network is the paper's model.** The estimated climate effect, with its uncertainty, is the main result whatever the comparisons below show. They say how strongly to interpret it. They can't replace it with a simpler model, even one that fits or predicts equally well: in [Loman and Baker](https://arxiv.org/abs/2510.14140) (section 3.7), an epidemic model with the wrong formula fits as well as the others, but its estimates are precise and somewhat biased. The paper reports them in full. The figure of the estimated climate effect also shows the monotonic estimate, and the abstract says whether a non-monotonic effect was supported. If an alternative fits or predicts as well or better, the main text says so.

**What is new.** Two things, side by side in the abstract and introduction. Will asked for the neural network to be one of them.

1. *The explanation.* We test whether the effect of climate on transmission explains why some places have two outbreaks a year and others one, and whether that needs a non-monotonic effect, in 57 locations in two countries. [Park et al. (2025)](https://doi.org/10.1038/s41467-025-66184-y) already found that transmission in most of Japan's island groups is lowest at intermediate humidity and temperature. They estimated one repeating yearly pattern of transmission for each island group, then compared it with average climate. [Baker et al. (2019)](https://doi.org/10.1038/s41467-019-13562-y) found, in the US and Mexico, that transmission fell with humidity and rose with rainfall, and that the effect of humidity had a minimum at intermediate values only when rainfall was left out. So we test rainfall too.
2. *The neural network.* A neural network learns the effect of climate on transmission while the renewal equation model is fitted, from daily weather in many locations and climates at once, without choosing its shape beforehand. We then test how far the learned effect can be trusted. Neural networks have been used inside epidemic models before, including with weather, for influenza in Italy ([Ziarelli et al., 2024](https://arxiv.org/abs/2410.11545)) and influenza-like illness in one Chinese city ([Wang et al., 2025](https://doi.org/10.1016/j.jtbi.2025.112047)), so we don't claim to be the first to do that. We found no such model for RSV, and none that uses a renewal equation, but the search was short. Search properly before the paper says "to our knowledge".

To support the second, the main text shows: that the network recovers known climate effects of different shapes from simulated data, with any cases where a simple formula fits about as well but gets the climate effect wrong; which parts of the estimated effect the real data determine; and that the estimate holds for larger networks. If one of these fails, the paper says so and claims less. The network doesn't have to fit or predict best, and the effect doesn't have to be non-monotonic. We say it is more accurate than simple formulas only where the simulations show it.

**Two main analyses.** Park et al. found a different relationship in Hokkaido, and one curve for all of Japan fitted Okinawa poorly, so we don't assume that every location responds in the same way.

1. *One climate effect everywhere.* The same network applies in every location, with a separate baseline reproduction number for each.
2. *A climate effect that differs between locations.* The network takes one extra input, a single number fitted for each location, which can change the shape of the climate effect. These numbers are penalised towards zero, so locations differ only where the data call for it. This shows whether places respond differently to the same weather. Differences in reporting could be mistaken for this, so the simulation study tests it.

**What the neural network adds.** On simulated data where we know the true climate effect, compare the network with linear and quadratic formulas, with and without a term that lets the effect of temperature depend on humidity. Report the error in the estimated climate effect and in the number of outbreaks a year, including where the network does worse. Fit the same formulas to the real data. Also show the estimated effect of humidity at several temperatures, only where there are data.

**Network size.** Torkel's side proposes it, and shows that the results hold for larger networks.

**Is the climate effect non-monotonic?** Using one climate effect everywhere, fit the model twice:

- with the neural network free to take any shape;
- with the same network constrained so that transmission can only increase, or only decrease, as temperature and humidity rise. Fit both directions and keep the better one. (For the code: every hidden unit's effects of temperature and of humidity have the same sign, and it is the same sign for all units; zero is allowed. Use a mixture of activation functions, as Loman and Baker do, because a monotonic network with only one is biased towards that function's shape. Check on simulated data with a monotonic effect that it fits about as well as the free network.)

Both versions are smoothed, by penalising rapid changes in the climate effect over the weather that occurs. The amount of smoothing is chosen in the same way for both.

**Alternative models.**

- A climate effect in which transmission is lowest at intermediate conditions.
- A linear or quadratic effect of temperature and humidity. Even the linear one can be non-monotonic in practice, because humidity rises steeply with temperature.
- No seasonal or climate effect.
- Annual seasonality with no climate.
- Annual and six-monthly seasonality with no climate: the same everywhere, and different in each location.
- Rainfall as an extra input to the network, in both the unconstrained and monotonic versions. Its own effect can take either direction.

**The change in Japan in 2016–2017.** Outbreaks moved from winter to autumn in most prefectures. Park et al. could explain this by more susceptible individuals, or by a 14–23% rise in transmission. A model with a constant baseline could wrongly attribute the change to climate. So refit both main analyses, and the monotonic version, with a baseline reproduction number that can change once in each prefecture: in mid-2016, or mid-2017 in Shikoku, the dates Park et al. used. Also refit the first main analysis with only 2013–2015 data from Japan, and compare the estimated climate effect. With so few years, a weaker result there doesn't count against a non-monotonic effect.

**Duration of immunity.** Estimate it, with an informative prior, and report the estimates with it fixed at 200, 300 and 400 days, taken from its likelihood profile. This matters because short-lived immunity can itself produce two outbreaks a year.

**Cross-validation.** Leave out groups of neighbouring locations within 2013–2017. Choose the smoothing using only the locations being fitted, so that the locations left out give a fair comparison.

**Do the data determine the climate effect?** Adapt the method of [Loman and Baker](https://arxiv.org/abs/2510.14140). Fit each main analysis from many random starting points (about 100 if run times allow), keep every fit whose log-likelihood is close to the best (they suggest within 1.92), and plot all their climate effects together. They used no smoothing penalty, so remove ours for this check, or make it as weak as the fitting allows, and show the smoothed estimate on top. Otherwise the fits could agree because of the smoothing, not the data. If they differ, the data don't determine that part of the curve, and the paper says so. Agreement doesn't prove the reverse. Their plots are for functions of one input, so show ours along the weather that occurs in each location. Show likelihood profiles for the duration of immunity, the reporting rate and the initial susceptible proportion, because these can trade off against the climate effect.

**Uncertainty.** Carry it through to the number and timing of outbreaks. Refit to resampled data, resampling blocks of consecutive weeks and keeping neighbouring prefectures together. Also show the estimates when each Japanese island group, each HHS region, and Kyushu and Okinawa together are left out.

**What produces the second outbreak?** Simulate the fitted model four ways: with no climate effect, with the monotonic effect, with the rise in hot, humid conditions removed, and without depletion of susceptible individuals. (For the last, fix the susceptible proportion at its mean and adjust the baseline so that cases neither grow nor decline on average.) Count outbreaks a year by a rule fixed beforehand.

**Practical message.** For each location, report when outbreaks are likely and how large the second is relative to the first, with uncertainty, and discuss what this means for the timing of infant immunisation. Use the fitted models; add no new analysis.

**Interpreting the results.** Report the evidence on each point below, starting with point 1. We use the word "supported" for a non-monotonic effect only if all four hold, and points 2 and 3 still hold when rainfall is added to both versions and when the baseline in Japan can change in 2016–2017. The model description sets the thresholds, including how many locations point 1 needs.

1. The fitted model has two outbreaks a year where they occur, and one elsewhere.
2. Estimated transmission rises towards both the coldest and the hottest conditions in the data.
3. The unconstrained version fits better than the monotonic one by more than chance would explain, as judged from the [simulation study](#simulation-study).
4. The monotonic version doesn't predict the left-out locations better. If it does, we conclude that the data can't tell us.

We say that a non-monotonic effect isn't needed only if the monotonic version also gives two outbreaks a year where they occur and one elsewhere, and fits about as well. In every other case we say that the data can't tell us. If adding rainfall removes the rise in hot, humid conditions, the paper says that rainfall may explain the second outbreak. Whichever it is, the paper presents the neural network's estimate.

**Main text and supplement.** The main text tells one story: where outbreaks happen once or twice a year, the estimated climate effect, how it differs between locations, what produces the second outbreak, and what the neural network adds. One figure covers the alternative models, and shows the climate effect with and without rainfall. The 2016–2017 change, fixed durations of immunity and the leave-one-region-out estimates go in the supplement, unless one of them changes the conclusion.

**What we can't claim.** Temperature and humidity are strongly correlated, so describe how transmission varies over the conditions that occur, not separate effects of each. The hypothesis came partly from these data and from earlier studies, and the paper says so.

### Simulation study

Simulate cases using the real weather in all 57 locations, with plausible reproduction numbers and durations of immunity, then fit the unconstrained and monotonic versions.

- **Timing:** it runs alongside the main fits. The approved model description fixes how it is done and how its results are used, and none of that changes once real fits have been seen. The paper draws no conclusion about a non-monotonic effect until it is finished.

- **True climate effects:** none; monotonic; monotonic with an effect of rainfall; monotonic with a one-off rise in transmission in Japan, of the size Park et al. estimated; high in both cold and hot conditions; an effect of temperature that depends on humidity; a shape that none of the formulas can reproduce; and seasonality unrelated to climate. For part D, fit the formulas to the same simulated data.
- **Seasonal reporting:** also simulate reporting that varies through the year, because it can look like an effect of climate.
- **Differences between locations:** also simulate the same climate effect everywhere with different reporting, and check how often the second main analysis finds differences that aren't there.
- **When we say the method has found a non-monotonic effect:** the estimate has a minimum within the conditions that occur, and the improvement in fit over the monotonic version exceeds a threshold. Set the threshold from separate simulations with a monotonic effect, choosing the smoothing and the direction exactly as in the real analysis.
- **Number of simulations:** about 100 with a monotonic effect and 100 with a moderate non-monotonic effect, whose size is fixed beforehand; 20 for each other case. Count the separate simulations that set the threshold. If choosing the smoothing for every simulated dataset takes too long, choose it on ten datasets per case and reuse it. Settle the numbers from M10's run times, before seeing any results.
- **Report:** how often the method finds a non-monotonic effect when there isn't one (aim: at most 5%) and when there is a moderate one (aim: at least 80%), each with its 95% interval, and how far point 4 above could reduce the second.

### Locations (28 December 2026)

Will wants as many locations as possible, in Japan and the US for this paper. Use all 47 prefectures and all 10 HHS regions. Exclude one only if its weather, population or testing data are missing, never because of its case pattern. HHS Region 2 uses New York and New Jersey only, and other regions with territories use their states only. For HHS regions, average the climate effect over states, not the weather. Neighbouring locations aren't independent, so don't present 57 locations as 57 independent tests.

**Before approval 2,** fit models to real case data from the four pilot locations only. Plotting the 2013–2017 data from all 57 is fine.

### Use of 2018–2019 outcomes in the new locations (28 December 2026)

The main fits use 2013–2017. For the 53 locations outside the pilot, nobody fits, scores, plots, tabulates or quality-checks the 2018–2019 case data until the model description is approved and M13's fitted models are final, independently reviewed and merged. The models are then compared with those data once, as a secondary check that doesn't decide the conclusion. The four pilot locations are reported separately, because their 2018–2019 data have already been used ([D14](#use-of-20182019-outcomes-after-m5-24-december-2026)). Published studies, including Park et al., already describe these years in Japan, so the paper doesn't call this a blind test. Only Will or Torkel can loosen this.

### Approval points (28 December 2026)

Work that depends on these waits until Will or Torkel approves them, in the `owner-decision` issue or directly:

1. **the figure plan** (M11): the main figures and what each would show;
2. **the model description** (M12);
3. **the first full PDF** (M14).

Torkel is asked in particular about the neural network part of the model description. The main fits need approvals 1 and 2. Polishing the paper needs approval 3. Everything else continues. Will and Torkel are shown the first joint fit, but work doesn't wait for them.

## Proposed

**Removing the hot, humid rise (proposed 29 December 2026).** Use the same supported intermediate temperature and specific humidity as the comparison of rises toward cold, dry and hot, humid conditions. At temperatures and humidities at or above that pair, cap the fitted log climate effect at its value at the pair. Keep all lower effects and all other weather conditions as fitted. For HHS regions, cap each state's log climate effect before taking the daily population-weighted mean. Report the comparison as unavailable without a supported intermediate pair. This change isolates the rise during jointly hot and humid weather. Removing all climate dependence sets the log effect to zero. Substituting the monotonic effect uses the same training weather and weights to centre each original fit's log climate effect by its own mean. The cap retains the original fit's centre. These choices set the climate comparisons for the second-outbreak figure.

**Fixing susceptibility in the second-outbreak simulations (proposed 29 December 2026).** Hold the susceptible proportion at the mean of its fitted daily values through the last complete seasonal year in the comparison, measured from the common opening day. Use whole seasonal years so both ends are at the same time of year. Keep the fitted climate effect, incidence link, importation and infection prehistory. Apply one multiplier to the fitted baseline transmission so that mean daily infections at the closing end equal mean daily infections in the opening prehistory. Each mean covers as many days as the last generation lag with positive probability. Keep the original baseline if it balances incidence exactly. Then test the lower and upper bounds in that order for an exact match, and otherwise bisect the interval. Report the result as unavailable if the opening mean is zero or no solution can be found with a multiplier from exp(−10) to exp(10), inclusive. The calibration is for forward simulation. Differentiation through the multiplier is unsupported. This rule balances infection incidence from one end of the window to the other while allowing outbreaks within it. Matching mean reproduction numbers can miss growth because each day's incidence inherits earlier infections through the generation interval. The comparison tests whether depletion is needed for the fitted model to produce two outbreaks.

### Other proposals

Agents add an entry here, once, when a choice is needed. Give its default, evidence, what it blocks and the date proposed, but not who should decide. The PR that adds an entry merges normally; label it `needs-decision` only if it can't merge until the decision is taken ([WORKFLOWS](../WORKFLOWS.md#review-and-merge)). Steering moves the entry to Settled, rejects it or escalates it to Will and Torkel; once they answer, the run that implements the answer moves it.

**Geographic cross-validation (proposed 29 December 2026).** Compare the unconstrained and monotonic networks by leaving out one group of neighbours at a time. Use Hokkaido, Tohoku, Kanto, Chubu, Kinki, Chugoku, Shikoku, Kyushu and Okinawa in Japan, and HHS Region pairs 1–2, 3–4, 5–7, 6–8 and 9–10 in the US. Each US pair shares a border in the contiguous US. These fixed groups reduce the influence of immediate neighbours in the training data while retaining other locations in the same country. The separate checks on the estimated climate effect leave out Hokkaido, Honshu, Shikoku, Kyushu, Okinawa, each individual HHS region, and Kyushu and Okinawa together.

Choose smoothing by the same procedure in both models, initially using 2017 weeks from the retained locations for tuning. Estimate weather scaling and centring, select the monotonic direction, and fit all parameters within the retained data. Refit with the selected settings on the retained complete weeks in 2013–2017. Predict every location in the omitted group using its daily weather, resident population and births, and weekly sentinel sites or PCR tests.

Take equal-location means from the retained fits in the target's country. Average the baseline reproduction number and reporting scale on the log scale. Average the opening susceptible fraction and constant prehistory infection rate per resident per day on their original scales. With a common recovery delay, the resulting susceptible and infected fractions still fit within the opening population. Keeping reporting scales within each country respects the two surveillance systems. For a model with a prescribed change in baseline in Japan, average the retained log changes and apply the result at the target's prescribed date. Use zero for the new location's penalised neural input. Dispersion and other shared parameters come from the retained fit for that model.

Sum log predictive masses conditional on the fitted parameters over the same complete native weeks wholly within 2013–2017. Keep separate scores for Japan's sentinel case counts and the US PCR positives given reported tests. Report the number of expected, observed and paired weeks for each location. Retain impossible observations as zero predictive mass, with an undefined difference if both models assign zero mass. Report any gaps in predictions on observed weeks. This specifies the geographic comparison for the model description. The code and synthetic example can proceed before the main fits are available.

**HHS climate effect aggregation (proposed 28 December 2026).** Use the mean of the state log climate effects, weighted by daily resident population, as the M10 working default. The renewal model already uses the climate response on the log reproduction-number scale. Taking the mean of the state transmission multipliers instead would give higher-transmission states more influence on the regional multiplier. The choice affects the US regional response and belongs in the M12 model description. Both use the same M9 files, so staging and implementation can proceed. [M9 format](../data/m9/README.md#reading-the-bundle-for-fitting)

**Daily transmission in the simulation study (proposed 29 December 2026).** Define a moderate climate effect as a 20% rise in reproduction potential in both joint cold, dry and joint hot, humid conditions relative to intermediate conditions. The reference points are one standard deviation below both training means, at both means, and one standard deviation above both means. Use the same temperature and specific-humidity scale for all locations, and check the joint support of these points on the 2013–2017 weather before using them to interpret detection power. The 20% is a working contrast fixed before any detection results, comparable in size to the baseline changes [Park et al.](https://www.nature.com/articles/s41467-025-66184-y) estimated. The climate effect increases with the average squared standardised temperature and humidity deviations. The increase levels off towards twice the reference contrast on the log scale so rare extreme weather cannot dominate through this term.

Use the same decreasing linear climate effect for the monotonic simulations, including calibration. At the joint cold, dry point its multiplier is 1.20 relative to the middle, with equal slopes for temperature and humidity. Add a positive rainfall effect in the rainfall simulation, with a multiplier of 1.10 per standard deviation of daily rainfall in mm. These give comparable weather contrasts while letting wetter days raise transmission even when warmer or more humid days lower it.

In the Japan baseline-change simulation, multiply the baseline by 1.18, inside the published 14–23% range. Apply the change after the midyear surveillance boundary specified below. Use the same monotonic climate effect in Japan and the US.

Use the first day after Japanese surveillance week 26 of 2016, and the same boundary in 2017 for Shikoku. Pass the first changed day to the simulator for each prefecture and keep the baseline constant in the US. [Park et al., Methods](https://www.nature.com/articles/s41467-025-66184-y)

The interaction alone uses the product of standardised temperature and humidity, with a multiplier of 1.05 per unit increase in their product. This gives opposite temperature slopes on humid and dry days within the quadratic family the simple formulas can fit. A separate peaked surface has its maximum at the joint warm, humid reference point, with a multiplier of 1.20 versus the middle and a Gaussian width of one standard deviation in each coordinate. Its rise and fall can level off in both tails, which a linear or quadratic formula cannot reproduce.

The calendar-only simulation has annual and semiannual cosine terms on log reproduction, with coefficients of log(1.10) and log(1.15). Use the annual phase from the fitting code, which starts at zero at the beginning of the reference period. This makes two seasonal rises possible with zero climate effect. The flat simulation has constant reproduction potential.

Supply the weather scale, the daily population shares for HHS regions, and each location's baseline reproduction potential. Subtract a single training mean of the daily log climate effects, weighting locations equally and days equally within locations. Use the same generating weather effect for calibration and evaluation of the monotonic scenario, with distinct replicate IDs and random seeds for calibration and for each evaluation scenario. The final replicate counts and the generating susceptibility, immunity and reporting settings belong in the model description. These choices are needed for that description and for interpreting recovery and detection. The synthetic checks can proceed with these working contrasts.

**Generating inputs for the simulation study (proposed 29 December 2026).** Use the [four-location linear fit to 2013–2016](../data/pilots/m5-blind/fits/temporal/linear/parameters.toml) to set plausible scales. In each country, give all locations the geometric mean baseline reproduction number and the arithmetic mean opening susceptible and daily prehistory fractions from the two pilot locations. Use the baseline for the centred weather effect. Open at the first native week whose midpoint falls in 2013. Multiply the two fractions by the opening population to obtain the opening susceptible count and the daily infections on each of the preceding 40 days. Calculate the infected pool from the recovery delay and assign the remaining residents to the recovered pool. Use each location's daily population and births. Take the hazard link, generation and recovery distributions, reporting delays, daily importation pressure of two per million residents and 300-day mean immunity setting from the [pilot settings](../scripts/pilot_training_profile.jl). The daily waning probability is `1 − exp(−1/300)`. The country averages and common immunity are assumptions for the simulations. All locations in a country use the same two donors. The four pilot fits are the only source of RSV outcome information for the generating parameter values. Transmission varies between scenarios according to the specified climate effect, calendar terms or Japanese baseline increase.

Use the fit's negative-binomial shape in Japan and beta-binomial concentration in the US. For Japan, multiply each donor's fitted reporting scale by its opening population, take the geometric mean of the two products, and divide by the target's opening population. This gives comparable expected cases per sentinel at the same infection rate per resident. For the US, also divide each donor product by its median weekly PCR test total, and multiply the target's resulting scale by its own median. Calculate each median over complete native weeks in 2013–2017 with at least one reported PCR test. This gives comparable positivity odds at that test volume and infection rate per resident. Retain actual weekly exposures, observation eligibility and zero-test weeks. Both scaling rules assume transfer within a surveillance system.

Use constant reporting for the eight transmission scenarios, with identical generating inputs for the independent monotonic calibration and the reference monotonic evaluation. For each monotonic evaluation trajectory, also draw two reporting variants with the same shared climate effect. In the seasonal variant, add a six-monthly cosine to log reporting, with maxima near January and July and a twofold peak-to-trough ratio. Use twice the annual phase of the calendar scenario and a coefficient of `log(2)/2`. This tests whether reporting timed to both weather extremes can mimic a two-sided transmission effect. In the between-location variant, give locations evenly spaced constant log reporting offsets from `−log(2)/2` to `log(2)/2` within each country (zero for a single location). Shuffle the offsets within each country once, in sorted location order, using one `Xoshiro(11)` stream, Japan first. Reuse the assignments across replicates. This tests whether differences in reporting level can look like local climate responses. The twofold contrasts are working assumptions. Keep daily infections, reporting delays, exposures and dispersion fixed across the three reporting versions. Label the two extra draws by their reporting variant and seed them with `16 × replicate index + 9` and `16 × replicate index + 10`, respectively.

Freeze these inputs before fitting the simulated datasets. Recovery and detection rates will be conditional on the chosen opening states, immunity and reporting contrasts. The fitting rules for identifying differences in climate response and the replicate counts still depend on the final network specification and fitting times.

**Prior for duration of immunity (proposed 28 December 2026).** Use a lognormal prior on the mean duration of immunity, with a median of 300 days and a standard deviation of 0.20 on the log scale. This puts the central 95% of prior mass between about 203 and 444 days. The centre follows the existing 300-day working value, and the spread accommodates durations close to the 200- and 400-day likelihood-profile checks specified for this paper. These are modelling assumptions about loss of protection against reinfection. Finalising the prior is required for model-description approval. The Methods can be reviewed with this candidate in place.

**Uncertainty in annual outbreak counts and peak dates (proposed 29 December 2026).** As a working default for D16, use non-overlapping blocks of consecutive native weeks and sample the occupied blocks within each group of neighbours with replacement. Keep shorter final blocks and gaps on the original calendar. Each block's expected multiplicity is one. Apply its multiplicity to the weekly log likelihood at the same dates in every location in its group. This keeps the original daily renewal history, weather, population and surveillance exposure and avoids joining weeks from unrelated dates. Keep the same priors and penalties in each refit. Report the frequency of each annual count among draws with a known count, and give peak date intervals conditional on the corresponding peak being dated. Report the number of failed fits, unavailable counts and undated peaks. Fixed block boundaries and short time series limit the temporal dependence this procedure can capture. The approved model description sets the block length and number of refits once fit costs are known. The prototype can proceed with synthetic settings.

**What counts as agreement in the climate model comparison (proposed 29 December 2026).** Use the same annual outbreak rule on observed and fitted reports per sentinel in Japan and PCR positivity in the US. Fix the planned eligible locations and count years before comparing the models. Report excluded locations and reasons with the data coverage. An omitted planned location-year leaves count agreement unresolved. An explicitly unavailable observed count follows the annual outbreak rule and is reported separately. In each country, require each observed class (one or two outbreaks) to match exactly in at least four out of five location-years with that count. Also require at least four out of five locations with that count to match in at least one such year. This requires most years to agree and gives an occasional agreement at one location less influence over the country result. Require evidence of both annual counts overall, with two-outbreak years in at least two locations and some observed one- or two-outbreak years in each country. If a count does not occur in one country, report that gap and assess those years where it does occur. Report observed and fitted counts by location and year, with totals for eligible years and locations and their matches by country and observed count. Record missing observations and observed counts outside one or two separately. Any missing fitted count for an observed one- or two-outbreak year makes that model's count comparison unresolved.

Use paired complete native weeks from 2013–2017 for each comparison. Report coverage and gains separately for Japan and the US. A practical training tie requires the absolute mean difference in unpenalised log mass per paired week to be at most log(1.05) in each country, corresponding to a ratio of geometric mean masses between 1/1.05 and 1.05. This is a provisional tolerance for a small average difference. The test for a gain beyond chance compares the joint total unpenalised gain with the upper-tail cutoff from independent monotonic simulations using the corresponding fitting procedure. The gain must be positive and strictly exceed the cutoff in the simulation detection rule and in each training comparison, including the rainfall and Japan baseline-change fits. Geographic prediction must score at least as well for the unconstrained fit in each country. A monotonic advantage in either country leaves the conclusion unresolved. Use one native reporting calendar and eligible-observation status from surveillance for all comparisons. Report weeks known to be unavailable separately. A comparison requires a score summary for every scheduled location and the exact native week keys at each location. It is incomplete if it disagrees with the planned observation status, leaves any eligible observed week unpaired, has a location without paired observations, or has an undefined joint score. A model assigning zero probability to an observed count retains that score. Training equivalence and calibration require finite scores from both fits.

Apply the four criteria in the order given under [D16](#the-paper-28-december-2026) and report the shape and calibrated fit gain for each sensitivity. If all criteria hold, including the two sensitivity repeats, report support. This takes precedence even if the gain lies within the practical tie margin. If a support criterion is known to fail, the monotonic model's counts agree, the training fits are practically equivalent, and geographic prediction permits a conclusion, report that non-monotonicity is unnecessary. If a support criterion is unavailable and none is known to fail, the conclusion is unresolved. If a support criterion is known to fail, other missing evidence about support leaves the conclusion open only when it is also needed to determine whether monotonicity is sufficient. Report if the hot, humid rise disappears with rainfall. The study must be complete before any empirical conclusion. These thresholds were chosen before the main fits and need to be fixed in the model description. The synthetic tests use constructed counts, scores and shape indicators.
