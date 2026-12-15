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
| D3 | 6 Dec | **Retrospective design.** Use the pinned final-vintage data and complete local weeks: Japan's Monday–Sunday diagnosis weeks and the US's Sunday–Saturday MMWR weeks. Train on 1 Jan 2013–31 Dec 2016, tune on 2017 and hold out 2018–2019. Weeks that cross a boundary are propagated but not scored. | [Steering, 6 Dec](../Reports/2026-12-06_steering_committee.md) · [Cutoffs](modelling-methodology.md#retrospective-surveillance-cutoffs) |
| D4 | 6 Dec | **Evaluation folds.** A temporal split on all four locations, plus four single-location hold-outs. Transfer is tested from Japan to the US and from the US to Japan. Blind transfer and one-multiplier calibrated transfer are scored separately. | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) · [#67](https://github.com/will-s-hart/rsv-seasonality/pull/67) |
| D5 | Dec | **Observation streams.** Japan: the final NESID weekly reported RSV cases, with the size of the paediatric sentinel network. US: historical NREVSS PCR positives, given the reported PCR tests. Antigen tests are used only as a separate sensitivity. | [Surveillance and observation](modelling-methodology.md#how-surveillance-enters-the-comparison) |
| D6 | 13 Dec | **Weather.** Final ERA5 hourly data from the pinned snapshot. Specific humidity is derived from dewpoint and pressure for each grid cell and hour, then averaged to local days and weighted by 2010 resident counts. Region 5 keeps both of its time zones. Accepted for the pilot. Region 5 carries a caveat: before 2014 ERA5 has known Great Lakes temperature and humidity errors. | [ERA5 pilot](../data/pilots/era5/README.md) · [#22 decision](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7671813457) |
| D7 | 3 Dec | **Demography.** The committed subset, held flat outside its annual anchors. | [Demography subset](../data/pilots/demography/) |
| D8 | Dec | **Climate scaling.** Temperature and humidity are standardised, and the response centred, using training-period weather only. Within each fold, every retained location gets equal weight. | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) |
| D9 | Nov 2026 | **Model structure.** Daily renewal with susceptible depletion and births. Model output is summed to each source's native weekly intervals. The climate response enters log reproduction. The code is generic in its element type, with gradients from ForwardDiff. | [Renewal backbone](modelling-methodology.md#daily-renewal-backbone-weekly-observation) |
| D10 | 13 Dec | **Scope.** The pilot stays Japan–US. Canada is kept as an option for later expansion, not a current workstream. | [Steering, 13 Dec](../Reports/2026-12-13_steering_committee.md) |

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
| P4 | **Screens:** every tested complete week. | A minimum of 100 tests; the CDC outlier flag | [PCR screens](audits/weekly-reporting-qa-2013-2019.md#pcr-screen-support-in-the-two-us-pilot-regions) |
| P5 | **Opening state:** for each location, fit the opening susceptible fraction and a constant prehistory infection rate on training weeks. The prehistory ceiling is 0.02 per resident per day. | Ceiling 0.005 | [#212](https://github.com/will-s-hart/rsv-seasonality/pull/212) |
| P6 | **Comparators**, on an identical backbone: (a) **no climate**: location intercepts plus annual and semiannual harmonic forcing; (b) **linear** in standardised temperature and specific humidity; (c) **shared neural f(T, q)**: one tanh hidden layer of 2–8 units with an L2 penalty, with size and penalty chosen on 2017; (d) country-mixed readout of (c), as a secondary model. | Fixed-feature readouts from #212 | [Comparators](modelling-methodology.md#climate-response-and-comparators) |
| P7 | **Score:** the weekly log predictive mass, summed over common complete native weeks. Report it for each location and stream, and don't pool across the Japan and US scales. Model choice uses 2017 only. | — | [Transfer design](modelling-methodology.md#climate-transfer-in-the-four-location-pilot) |
| P8 | **Optimisation:** at least 8 seeded starts, using L-BFGS then a BFGS polish (as in #212). A fit has converged when its maximum absolute gradient is at most 1e-4. Report the spread of the best starts. | — | [#212](https://github.com/will-s-hart/rsv-seasonality/pull/212) |

## Proposed

Agents add an entry here, once, when a choice is needed. Give its owner, default, evidence, what it blocks and the date proposed. The steering meeting or the owner moves it to Settled, or rejects it.

- **M2 shared-neural sensitivity candidate (14 Dec 2026, proposed by Will research).** Torkel owns the width and penalty choice. Use four units with L2 coefficient 0.1 for the matched M2 sensitivities. It led the tested neural settings in Hokkaido and both US regions in 2017. Four units with L2 coefficient 1 led Okinawa and had a smaller best-three start spread (0.049 versus 8.11). Linear weather led overall in Okinawa and both US regions. This is the working candidate pending Torkel’s decision and M3 recovery. [Grid and sensitivities](https://github.com/will-s-hart/rsv-seasonality/pull/408)

### Pilot freeze (M4 proposal, 15 December 2026)

Will and Torkel approve this proposal before M5. Use the pinned panel, weather and flat-extrapolation demography. Fit on complete native 2013–2016 weeks, select on 2017 and score 2018–2019 with fixed parameters. Propagate the daily state across crossing weeks and omit them from the likelihoods. [Freeze packet](pilot/pilot-freeze-packet.md) · [Input pins](../data/README.md#pilot-release-receipt-index)

**Models.** Compare location-specific annual and semiannual harmonics with zero-lag linear weather. The four-unit shared neural fit with L2 0.1 remains an M3 candidate. Every zero-lag shared neural candidate scored below linear in both US regions in 2017. Keep the country-mixed readout and the lag-seven and binomial PCR sensitivity results in the M2 tuning comparison. Weight retained locations equally for training-only weather scaling. Fit the native opening susceptible fraction and constant prehistory rate, capped at 0.02 per resident per day. Use the M1 optimizer with at least eight seeded starts. Use 24 starts for the all-location harmonic fit and the harmonic fits holding out Hokkaido or HHS Region 5. This search improved harmonic training likelihood by 19.65 log units with all locations and by 4.72 with Region 5 omitted. Require both models in a primary comparison to have a selected maximum absolute gradient of `1e-4` or less. Report the best-three start spread and flag any pair awaiting a converged fit. [M1 optimizer](../scripts/pilot_training_profile.jl) · [M2 results](../Reports/2026-12-14_will_pilot_comparator_scores.md) · [Start-count sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/412)

**Observations.** Apply the baseline screen throughout training, tuning, calibration and evaluation. Keep complete Japan weeks with reports and positive sentinel exposure and complete US weeks with detections recorded and positive PCR test totals. Japan NB2 uses the log sentinel-site offset and one shape fitted across retained Japanese locations. The US beta-binomial uses one concentration fitted across retained US locations. Its predicted positivity is the expected positive count divided by that count plus the reported test total, which also supplies the conditioning denominator. [Fitting implementation](../scripts/pilot_training_fit.jl) · [Positivity link](../src/observation_link.jl)

**Proposed fold eligibility.** Use the saved all-location training fits for the temporal comparison. Refit the prespecified harmonics and linear pair in each geographic fold and use only retained outcomes for fitting and tuning. Both models converged in all four provisional single-location training folds. Any later neural selection uses retained locations' 2017 scores within the fold. Same-country targets inherit the donor's intercept, per-resident opening, reporting scale and dispersion. Carry donor harmonics on the fitted calendar phase and apply climate on the retained training reference. Use target demography, weather and outcome-free exposure. [Retained-fold fits](https://github.com/will-s-hart/rsv-seasonality/pull/412) · [Donor rules](modelling-methodology.md#proposed-target-transmission-intercept-and-opening-state) · [Geographic protocol](pilot/pilot-geographic-holdouts.md#predictions-and-calibration)

| Held target | Dynamics donor | Blind | Calibrated |
| --- | --- | --- | --- |
| Hokkaido | Okinawa | Eligible | Eligible |
| Okinawa | Hokkaido | Eligible | Eligible |
| HHS Region 1 | HHS Region 5 | Eligible | Eligible |
| HHS Region 5 | HHS Region 1 | Eligible | Eligible |
| Japan from the US | Equal weight on Regions 1 and 5 | Pending Japan ascertainment and shape | Pending fixed Japan observation rule |
| US from Japan | Equal weight on Hokkaido and Okinawa | Pending US positivity mapping and concentration | Pending fixed US observation rule |

Fit one multiplier per calibrated target and model on complete target 2013–2016 weeks. Scale expected Japan reports or US PCR odds and hold transmission, opening states and dispersion fixed. Use log bounds −4 to +4. Japan requires an interior NB2 score root. For the US, use the closed interval and a beta-binomial log-likelihood tolerance of `1e-6`. Record when a US estimate reaches a bound. If either multiplier is unavailable, mark the paired calibrated score unavailable and keep the eligible blind comparison. [NB2 calibration](../src/observation_link.jl) · [Beta-binomial calibration](../src/beta_binomial_calibration.jl)

**Scoring and promotion.** Sum weekly log predictive mass on identical native keys. Report totals, paired differences, week counts and exposure by fold, location, stream and calibration role, with separate scales for Japan and the US. Show descriptive variation by evaluation year, assigning a whole week by its midpoint. The primary scores are conditional on fixed fits. A 2017 gain above 6.14 log units per 52 weeks favors linear over harmonics locally. This provisional benchmark rounds up the largest gain across 19 converged synthetic null and reporting-shift pairs. Hokkaido and both US regions clear it. Score both simple models at each eligible location.

For neural promotion, subtract the better simple model’s score at each location. For each width and penalty, take the best gain in each country, then take the smaller of the two gains. Maximize that value across the four settings. Set a provisional cutoff to the larger of zero and the highest value from complete, converged grids under the harmonic null and reporting shift. Require the empirical gain to exceed that cutoff and synthetic recovery to support the fitted response. The empirical maximum is −2.56 log units, below the lowest possible cutoff of zero. The M3 refits can refine the cutoff, while this empirical grid leaves the primary comparison at harmonics and linear weather. [Empirical grid](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Synthetic null and shift](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [Neural recovery](https://github.com/will-s-hart/rsv-seasonality/pull/409) · [Yearly reporting](../Reports/2026-12-14_will_pilot_evaluation_year_totals.md)

**Outcome access.** Record both owners’ approval and any design choices informed by prior source QA. After joint approval, the predictor receives isolated retained training and tuning exports, outcome-free target exposure, demography and weather. Torkel pins the blind predictions, their distributions, code, inputs and dated records. Will then releases eligible target calibration outcomes to a separate calibration run. Pin both models’ calibration multipliers and predictive distributions before Will releases the common 2018–2019 outcomes. Will scores them and an independent reviewer recomputes weekly masses and location totals. [Prior access](pilot/pilot-evaluation-access.md) · [Joint approval and release](https://github.com/will-s-hart/rsv-seasonality/issues/108)
