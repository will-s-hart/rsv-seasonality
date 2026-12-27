# Decisions

Settled choices for the project. Check here before you propose, re-check or re-derive anything. Reopen a settled decision only with new evidence, through the weekly steering meeting or by asking Will.

Who decides ([decision pipeline](../WORKFLOWS.md#decisions)):

- **Steering** (the weekly meeting, and the drift check for urgent items) decides Proposed entries and other open questions, including methods in either owner's remit.
- **Will and Torkel** decide what steering escalates as critical to the project's direction: the aim and scope (countries, regions and years), sign-off of a freeze as a whole and any later change to it, anything that would expose held-out outcomes early, and commitments outside the repository. They answer in the open `owner-decision` issue, and can decide anything directly.

Agents propose a change by PR, adding an entry under [Proposed](#proposed) with a default and the evidence, without saying who should decide. They then carry on with the default, as [R4](#reset-14-december-2026) allows.

## Settled

| ID | Date | Decision | Source |
| --- | --- | --- | --- |
| D1 | Nov 2026 | **Aim.** A joint Japan–US daily renewal model with a learned temperature–specific-humidity transmission response. Climate-dependent behaviour is a hypothesis, not an assumption. The response is shared, with limited, shrunk local deviations. Transfer is tested in both directions. | [Methodology](modelling-methodology.md#central-hypothesis-and-estimand) |
| D2 | 3 Dec | **Pilot geography.** Hokkaido, Okinawa, and HHS Regions 1 and 5. Region 2 was deferred and is now parked. | [#50](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792) |
| D3 | 6 Dec | **Retrospective design.** Use the pinned final-vintage data and complete local weeks: Japan's Monday–Sunday diagnosis weeks and the US's Sunday–Saturday MMWR weeks. Train on 1 Jan 2013–31 Dec 2016, tune on 2017 and hold out 2018–2019. Weeks that cross a boundary are propagated but not scored. | [Steering, 6 Dec](../reports/2026-12-06_steering_committee.md) · [Cutoffs](modelling-methodology.md#retrospective-surveillance-cutoffs) |
| D4 | 6 Dec | **Evaluation folds.** A temporal split on all four locations, plus four single-location hold-outs. Transfer is tested from Japan to the US and from the US to Japan. Blind transfer and one-multiplier calibrated transfer are scored separately. For the pilot, both cross-country directions are unavailable ([D11](#pilot-freeze)). | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [#67](https://github.com/will-s-hart/rsv-seasonality/pull/67) |
| D5 | Dec | **Observation streams.** Japan: the final NESID weekly reported RSV cases, with the size of the paediatric sentinel network. US: historical NREVSS PCR positives, given the reported PCR tests. Antigen tests are used only as a separate sensitivity. | [Surveillance and observation](modelling-methodology.md#how-surveillance-enters-the-comparison) |
| D6 | 13 Dec | **Weather.** Final ERA5 hourly data from the pinned snapshot. Specific humidity is derived from dewpoint and pressure for each grid cell and hour, then averaged to local days and weighted by 2010 resident counts. Region 5 keeps both of its time zones. Accepted for the pilot. Region 5 carries a caveat: before 2014 ERA5 has known Great Lakes temperature and humidity errors. | [ERA5 pilot](../data/pilots/era5/README.md) · [#22 decision](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7671813457) |
| D7 | 3 Dec | **Demography.** The committed subset, held flat outside its annual anchors. | [Demography subset](../data/pilots/demography/) |
| D8 | Dec | **Climate scaling.** Temperature and humidity are standardised, and the response centred, using training-period weather only. Within each fold, every retained location gets equal weight. | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) |
| D9 | Nov 2026 | **Model structure.** Daily renewal with susceptible depletion and births. Model output is summed to each source's native weekly intervals. The climate response enters log reproduction. The code is generic in its element type, with gradients from ForwardDiff. | [Renewal backbone](modelling-methodology.md#daily-renewal-backbone-weekly-observation) |
| D10 | 13 Dec | **Scope.** The pilot stays Japan–US. Canada is kept as an option for later expansion, not a current workstream. | [Steering, 13 Dec](../reports/2026-12-13_steering_committee.md) |
| D11 | 16–20 Dec | **Pilot freeze.** Harmonics against zero-lag linear weather on the four pilot locations, with the observation laws, fit settings, fold eligibility, score, promotion rule and access order of the [pilot freeze](#pilot-freeze), its ten fit pins and its addendum. Will tags it `pilot-freeze`, and M5 runs it unchanged. | [Approval](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502) · [Fit pins](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7891441653) · [#532](https://github.com/will-s-hart/rsv-seasonality/issues/532) |
| D12 | 22 Dec | **M5 production on Will's side.** Will's side makes the M5 blind predictions, and the ten pinned fits and the predictions are committed. Everything else in the freeze stands. | [Entry](#m5-production-on-wills-side-22-december-2026) |
| D13 | 23 Dec | **Precipitation as a rival driver.** Test rainfall against temperature and humidity in M6 with one exploratory comparison, fitted on 2013–2016 and scored on 2017. The daily series comes from the ERA5 snapshot already pinned for the pilot. | [Entry](#precipitation-as-a-rival-weather-driver-23-december-2026) |
| D14 | 24 Dec | **2018–2019 outcomes after M5.** Use is limited to two named M7 checks, the manuscript and the one-time O1 comparison. Nothing is fitted, tuned or selected on these years. | [Entry](#use-of-20182019-outcomes-after-m5-24-december-2026) |
| D15 | 27 Dec | **Checks before any future freeze.** An independent reader lists the comparators a referee would demand. They are scored on the tuning period, and bounds and fold fits are checked, before sign-off. | [Entry](#checks-before-any-future-freeze-27-december-2026) |

## Reset, 14 December 2026

Will proposed these rules in the plan-reset PR. Merging that PR approves them.

| ID | Rule |
| --- | --- |
| R1 | **The pilot inputs are final.** No further source, provenance, vintage, revision, denominator or expansion audits. The exception is work a current milestone needs, and the PR must say which *done when* it serves. The parked list is in the [plan](analysis-plan.md#parked-work). |
| R2 | **Rerun, don't excavate.** Where the producing records of archived results are missing, a rerun of committed code on the pinned inputs supersedes those results. Stop searching for the originals. |
| R3 | **Verify in proportion.** Test code, adding gradient checks for differentiable code. Back results with a committed command and a run record. Independent reimplementation is needed only for the final held-out scores in M5. Don't verify a verifier, chain receipts, or rehash pinned inputs that existing tools already check. |
| R4 | **Don't wait for the freeze.** Work on training (2013–2016) and tuning (2017) data uses the provisional defaults below. Only held-out scoring waits for M4. |
| R5 | **Protect the held-out years.** Until M4 is recorded, don't fit, score, plot or quality-check anything that uses 2018–2019 outcomes. Earlier source checks that touched those years are already logged in the [access record](pilot/pilot-evaluation-access.md), so no more access logging is needed. |

## Provisional defaults before the freeze

Use these defaults for M1–M3 unless the milestone says otherwise. Will and Torkel confirm or change them at M4.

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

The freeze's access order names Torkel as the producer of the blind distributions. In an interactive session with the mid-week drift check, Will approved moving that work to his side and committing the ten pinned fits and the predictions. The settings, fit pins, inputs, score and access order don't change.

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

- The registered M5 scores and class never change.
- Outside [O1](#one-time-post-hoc-comparison-o1), the saved M5 predictions and scores and the released outcomes may be used only for checks C3 and C4 in the [M7 specification](pilot/pilot-manuscript-checks.md), and for the manuscript's text, tables, five main figures and the supplement figures already on `main`. Anything beyond the registered M5 results is labelled post hoc.
- Nothing is fitted, tuned or selected with these years.
- Outside O1, no new or refitted model is scored on them, plotted against them or compared with them in any other way, and saved predictions aren't rescored under another dispersion, observation law, screen or set of weeks.
- A further summary of the saved M5 output needs a steering vote. Anything that loosens these limits goes to Will and Torkel in the `owner-decision` issue.
- On 27 December steering voted 4–0 to let the manuscript use three further summaries of the published M5 output: the seasonal-profile model's lead over harmonics, the yearly split of the common-dispersion scores in Hokkaido, and the share of the lead that remains under mean seasonal weather or a common dispersion. They need no new scoring. The paper doesn't compare any of the calendar or constant-transmission baselines with the frozen harmonics on 2018–2019. O5 in [#655](https://github.com/will-s-hart/rsv-seasonality/issues/655) asks Will and Torkel to allow this for constant transmission only.

**Why.** Everyone who designs a new comparison now knows the M5 result, so a new score on these years is weaker evidence than M5's, and repeated scoring would make it weaker still. The years can't serve as an untouched test again.

#### One-time post hoc comparison (O1)

The owners approved the one-time exception in [#628](https://github.com/will-s-hart/rsv-seasonality/issues/628). It addresses whether linear weather beats simple calendar baselines in the temporal hold-out. The registered M5 fits, scores and class stand.

- Use the temporal harmonic fits from [C1](pilot/pilot-manuscript-checks.md#c1-harmonic-reference) steps 1 and 2 and all four [C2](pilot/pilot-manuscript-checks.md#c2-calendar-baselines) calendar baselines (a)–(d). Keep the arms and fitting recipes fixed after seeing their 2017 scores. Report any arm that fails convergence as “not run”.
- Put every converged arm's outcome-free predictions on `main`, each identified by digest, before scoring any arm.
- Score once with the M5 scorer on the same 414 complete native weeks of the 2018–2019 temporal fold. Compare each baseline with the pinned temporal linear fit at each model's own dispersion and at both common dispersions, using the frozen temporal harmonic and linear anchors.
- Report all six arm results or statuses together, labelled post hoc. The M5 results were already known when the comparison was approved, so the comparison is weaker evidence than M5. The exception closes once the results are reported. Any later correction shows both versions.

### Checks before any future freeze (27 December 2026)

Decided 4–0 by the steering meeting. Before any future freeze, an independent reader lists the comparators a referee would demand, always including calendar regression and constant transmission. Each is fitted and scored on the tuning period before sign-off. Every bounded parameter is checked for an active bound, and each fold's fit is checked against the solutions found in the other folds.

**Why.** The pilot's simple baselines were specified on 24 December, after the held-out result of 22 December, so they could only be scored on 2018–2019 post hoc. The harmonic reference also sat on an [active bound](pilot/pilot-manuscript-checks.md#why-these-checks) that nobody had checked.

## Proposed

Agents add an entry here, once, when a choice is needed. Give its default, evidence, what it blocks and the date proposed, but not who should decide. The PR that adds an entry merges normally; label it `needs-decision` only if it can't merge until the decision is taken ([WORKFLOWS](../WORKFLOWS.md#review-and-merge)). Steering moves the entry to Settled, rejects it or escalates it to Will and Torkel; once they answer, the run that implements the answer moves it.

No open proposals.
