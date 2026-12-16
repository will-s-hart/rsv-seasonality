# Decisions

Settled choices for the project. Check here before you propose, re-check or re-derive anything. Reopen a settled decision only with new evidence, through the weekly steering meeting or by asking Will.

These people decide:

- **Will:** aims, scope (countries, regions and years) and the held-out protocol.
- **Torkel:** methods within his remit.
- **Will and Torkel together:** the pilot freeze.

Agents propose a change by PR, adding an entry under [Proposed](#proposed) with a default and the evidence. They then carry on with the default for work before the freeze, as [R4](#reset-14-december-2026) allows.

## Settled

| ID | Date | Decision | Source |
| --- | --- | --- | --- |
| D1 | Nov 2026 | **Aim.** A joint Japan–US daily renewal model with a learned temperature–specific-humidity transmission response. Climate-dependent behaviour is a hypothesis, not an assumption. The response is shared, with limited, shrunk local deviations. Transfer is tested in both directions. | [Methodology](modelling-methodology.md#central-hypothesis-and-estimand) |
| D2 | 3 Dec | **Pilot geography.** Hokkaido, Okinawa, and HHS Regions 1 and 5. Region 2 was deferred and is now parked. | [#50](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792) |
| D3 | 6 Dec | **Retrospective design.** Use the pinned final-vintage data and complete local weeks: Japan's Monday–Sunday diagnosis weeks and the US's Sunday–Saturday MMWR weeks. Train on 1 Jan 2013–31 Dec 2016, tune on 2017 and hold out 2018–2019. Weeks that cross a boundary are propagated but not scored. | [Steering, 6 Dec](../reports/2026-12-06_steering_committee.md) · [Cutoffs](modelling-methodology.md#retrospective-surveillance-cutoffs) |
| D4 | 6 Dec | **Evaluation folds.** A temporal split on all four locations, plus four single-location hold-outs. Transfer is tested from Japan to the US and from the US to Japan. Blind transfer and one-multiplier calibrated transfer are scored separately. | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [#67](https://github.com/will-s-hart/rsv-seasonality/pull/67) |
| D5 | Dec | **Observation streams.** Japan: the final NESID weekly reported RSV cases, with the size of the paediatric sentinel network. US: historical NREVSS PCR positives, given the reported PCR tests. Antigen tests are used only as a separate sensitivity. | [Surveillance and observation](modelling-methodology.md#how-surveillance-enters-the-comparison) |
| D6 | 13 Dec | **Weather.** Final ERA5 hourly data from the pinned snapshot. Specific humidity is derived from dewpoint and pressure for each grid cell and hour, then averaged to local days and weighted by 2010 resident counts. Region 5 keeps both of its time zones. Accepted for the pilot. Region 5 carries a caveat: before 2014 ERA5 has known Great Lakes temperature and humidity errors. | [ERA5 pilot](../data/pilots/era5/README.md) · [#22 decision](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7671813457) |
| D7 | 3 Dec | **Demography.** The committed subset, held flat outside its annual anchors. | [Demography subset](../data/pilots/demography/) |
| D8 | Dec | **Climate scaling.** Temperature and humidity are standardised, and the response centred, using training-period weather only. Within each fold, every retained location gets equal weight. | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) |
| D9 | Nov 2026 | **Model structure.** Daily renewal with susceptible depletion and births. Model output is summed to each source's native weekly intervals. The climate response enters log reproduction. The code is generic in its element type, with gradients from ForwardDiff. | [Renewal backbone](modelling-methodology.md#daily-renewal-backbone-weekly-observation) |
| D10 | 13 Dec | **Scope.** The pilot stays Japan–US. Canada is kept as an option for later expansion, not a current workstream. | [Steering, 13 Dec](../reports/2026-12-13_steering_committee.md) |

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

## Proposed

Agents add an entry here, once, when a choice is needed. Give its owner, default, evidence, what it blocks and the date proposed. The PR that adds an entry merges normally; label it `needs-decision` only if it can't merge until the owner decides ([WORKFLOWS](../WORKFLOWS.md#review-and-merge)). The steering meeting or the owner moves the entry to Settled, or rejects it.

- **M2 shared-neural setting (15 Dec 2026, Torkel’s methods handoff).** Use four hidden units with L2 0.1 for the matched M2 sensitivities and M3 refits. At that penalty, four units improved the 2017 score over two in every location. At width four, L2 1 led in Okinawa and had the smaller spread across the best three starts. Keep the location-specific comparisons with linear weather for the joint promotion decision at M4. [Paired tuning scores and optimisation review](../reports/2026-12-15_torkel_codex.md)
- **Fitting code as a module (15 Dec 2026; owner Torkel; proposed by the repository maintainer).** Move the reusable fitting, scoring and recovery code out of `scripts/pilot_*.jl` (up to about 530 lines each) into a module that tests and entry points share: either a package extension on the fitting dependencies, or a small package under `environments/`. The core package stays dependency-free. Default until decided: leave the code where it is and keep new reusable code in `src/` where it needs no fitting dependency. Blocks nothing now; it makes the M4 frozen configurations and M5 runs easier to review.

### Pilot freeze (M4 proposal, 15 December 2026)

Will and Torkel approve the comparison before M5. Use the pinned panel, weather and flat-extrapolation demography. Fit on complete native 2013–2016 weeks, tune on 2017 and score 2018–2019 with fixed parameters. Propagate crossing weeks outside the likelihoods. [Input pins](../data/README.md#pilot-release-receipt-index)

**Models.** Compare location-specific annual and semiannual harmonics with zero-lag linear weather. Weight retained locations equally for training-only weather scaling. Fit each opening susceptible fraction and constant prehistory rate, capped at 0.02 per resident per day. Use the M1 optimizer with eight seeded starts, or 24 for harmonics in the temporal comparison and the folds omitting Hokkaido or Region 5. Require a selected maximum absolute gradient at most `1e-4` for both models and report the best-three start spread. Keep the country-mixed readout, lag-seven and binomial PCR sensitivities in M2. [M1 fit](../scripts/pilot_training_fit.jl) · [Start-count sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/412)

**Temporal harmonic fit selection (proposed 16 December 2026, owner Torkel).** Keep the 24-start fit as the provisional reference. Before the prediction fits are pinned, Torkel decides whether to add the deterministic lower-cap candidate. At 0.02, it improves training log likelihood by 4.72 log units, meets the gradient criterion and raises the 2017 linear gain in Okinawa from 5.94 to 6.43. [Primary-cap warm start](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md)

**Observations.** Use the baseline screen for training, tuning, calibration and evaluation. Keep complete weeks with recorded counts and positive exposure. Japan NB2 uses a sentinel-site log offset and one retained-training shape. US beta-binomial uses one retained-training concentration. Compute PCR positivity as expected positives divided by expected positives plus reported tests, and condition the likelihood on reported tests. [Observation links](../src/observation_link.jl)

The converged 100-test pair preserves linear weather's lead in every location. The unflagged linear fit exceeds the gradient threshold. Removing the Japan site offset with shape fitted preserves both prefectures' rankings. Fixing shape at 15 under the no-offset law reverses both. [PCR screens](https://github.com/will-s-hart/rsv-seasonality/blob/91c0f76ac26eebfb2776283231c3c7f89cce01d3/reports/2026-12-16_will_pilot_pcr_screen_sensitivity.md) · [Japan offset and shape comparison](https://github.com/will-s-hart/rsv-seasonality/blob/5dfabec38676ab1a0b5c1171935a4cfedde3147a/reports/2026-12-16_will_pilot_japan_offset_isolation.md)

**Folds.** Use the saved all-location training fits for the temporal comparison and refit the pair on retained outcomes in each eligible geographic fold. Use retained 2017 outcomes for any later neural selection within a fold. A same-country target inherits its donor's intercept, opening fractions, reporting scale and dispersion. Carry donor harmonics on the fitted calendar phase and use the retained reference for weather scaling. Pass only outcome-free target exposure, weather and demography to the blind predictor. [Donor rules](modelling-methodology.md#proposed-target-transmission-intercept-and-opening-state) · [Retained-fold results](https://github.com/will-s-hart/rsv-seasonality/pull/412)

| Held target | Dynamics donor | Blind | Calibrated |
| --- | --- | --- | --- |
| Hokkaido | Okinawa | Eligible | Eligible |
| Okinawa | Hokkaido | Eligible | Eligible |
| HHS Region 1 | HHS Region 5 | Eligible | Eligible |
| HHS Region 5 | HHS Region 1 | Eligible | Eligible |
| Japan from the US | Equal weight on Regions 1 and 5 | Unavailable under the proposed defaults | Unavailable under the proposed defaults |
| US from Japan | Equal weight on Hokkaido and Okinawa | Unavailable under the proposed defaults | Unavailable under the proposed defaults |

**Cross-country observation eligibility (16 December 2026, decision by Will and Torkel).** Keep both directions in the M5 fold table and record the missing observation inputs. A US-only donor fit estimates PCR concentration. The Japan target needs an NB2 shape and a mapping from delayed infections to diagnoses per sentinel. A Japan-only donor fit estimates NB2 shape. The US target needs PCR concentration and a mapping from delayed infections to positive-to-background odds. Site counts and PCR totals supply exposure. One target multiplier adjusts the mean or odds with dispersion fixed. A calibrated direction can become eligible at approval if the owners specify the target likelihood, dispersion, link and reference scale for the bounded multiplier using retained or independent external information. A blind direction also needs an observation scale justified independently of target outcomes. The temporal and four same-country scores can proceed after joint approval of their settings. [Observation inputs for blind transfer](modelling-methodology.md#observation-inputs-for-blind-transfer) · [Country donor fits](https://github.com/will-s-hart/rsv-seasonality/blob/79bbf9d1d07b3adeb00dbc7c5c94d1856fa3264f/Reports/2026-12-15_will_pilot_country_donor_fits.md)

Linear weather outscored harmonics in all four donor locations on retained 2017 weeks. Both US donor fits and the Japan donor linear fit passed. The US-from-Japan direction also requires Torkel's disposition of the Japan donor harmonic gradient of `2.81e-4`, which persisted with 24 starts. [Country donor results](https://github.com/will-s-hart/rsv-seasonality/blob/79bbf9d1d07b3adeb00dbc7c5c94d1856fa3264f/Reports/2026-12-15_will_pilot_country_donor_fits.md)

**Calibration.** Fit one multiplier per target and model on complete target 2013–2016 weeks. Scale Japan's expected reports or US PCR odds within log bounds −4 to +4. Keep dynamics, opening states and dispersion fixed. Require an interior NB2 score root in Japan. In the US include both endpoints and use an absolute `1e-6` log-likelihood tolerance. Record the selected log multiplier, the likelihood upper bound and whether the selected multiplier is on a bound. If either multiplier is unavailable, mark the calibrated pair unavailable and report the eligible blind pair. [NB2](../src/observation_link.jl) · [Beta-binomial](../src/beta_binomial_calibration.jl)

**Score and promotion.** Sum weekly log predictive mass on identical native keys. Report totals, paired differences, exposure and week counts by fold, location, stream and calibration role, with separate scales for Japan and the US. Show year subtotals by week midpoint. Favor linear locally for gains above the descriptive benchmark of 6.14 log units per 52 tuning weeks. The largest converged gain was 6.137178 across the 20 matched synthetic draws using 24 harmonic starts. Seventeen draw pairs passed the gradient criterion. Against the provisional temporal harmonic fit, linear gains 132.53 in Hokkaido, 5.94 in Okinawa, 48.76 in Region 1 and 21.91 in Region 5. Score both simple models at each eligible location. [24-start null benchmark](https://github.com/will-s-hart/rsv-seasonality/blob/23d20da730415367233da9d42ec0abcec0e50e2b/reports/2026-12-16_will_harmonic_null_temporal_budget.md) · [24-start temporal comparison](https://github.com/will-s-hart/rsv-seasonality/pull/412) · [Year subtotals](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-14_will_pilot_evaluation_year_totals.md)

The warm start reproduced the benchmark-setting gain and brought harmonic-null draw 10 below the gradient threshold. Harmonics still led all four draw-10 location scores. [Two-draw warm-start comparison](https://github.com/will-s-hart/rsv-seasonality/blob/ce2720446711b62a12b634c5d0cbe850baa541c8/reports/2026-12-16_will_harmonic_warm_start_nulls.md)

To promote a neural model, subtract the better simple score at each location. For each width and penalty, take the best gain in each country and keep the smaller of the two gains. Maximize across grid settings. Require a value above both zero and the largest value from complete, fully converged harmonic-null and reporting-shift refits. Require lower median centered response error than both simple models at each location in matched, converged positive-control draws. The empirical grid maximum of −2.56 is below the zero floor. [Empirical grid](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Null grid](https://github.com/will-s-hart/rsv-seasonality/pull/413) · [Positive-control recovery](https://github.com/will-s-hart/rsv-seasonality/pull/416)

**Access.** Record both owners' approval and any choices informed by prior source QA. Torkel pins both blind distributions from isolated retained inputs, with producing code, input digests and dated run records. Will then releases eligible calibration outcomes to a separate run. Pin both calibrated distributions and their multipliers before Will releases the 2018–2019 outcomes. Will scores them and an independent reviewer recomputes weekly masses and location totals. [Prior access](pilot/pilot-evaluation-access.md) · [Isolated inputs](https://github.com/will-s-hart/rsv-seasonality/pull/414) · [Approval](https://github.com/will-s-hart/rsv-seasonality/issues/108)
