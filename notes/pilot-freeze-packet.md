# Four-location retrospective pilot freeze packet

Status for the 20 December 2026 review. The staged inputs and retrospective cutoff rule have been accepted. Will and Torkel still need to record the settings and eligibility for each comparison before final scoring. The release receipt reports `analysis_freeze_status = pending` and `analysis_ready = false`. [Release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Cutoff decision #34](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7671813448) · [13 December steering decision](../Reports/2026-12-13_steering_committee.md)

## Inputs and observation support

Japan uses the final JIHS NESID/IDWR annual archive, with RSV case reports from Table 8-1 and same-edition paediatric sentinel-site counts from Table 14-1. The US uses PCR detections and reported PCR tests from the CDC historical public-use file `52kb-ccu2`, with SHA-256 `157893051636c43a29b7a881e6d031dc2381ce157c553b33c3586f992e7348cc`. The source list pins all 28 audited Japanese workbooks and the CDC file. The exact first publication and revision times remain incomplete for both streams. [Source checksums](../scripts/surveillance_sources.sha256) · [Source inventory](../data/analysis-inputs.toml)

| Released item | Verified identifier |
| --- | --- |
| Weekly panel | `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` |
| Receiving receipt | `60e89dbd835529d18cd3d9e52e445cd5d65ea44908e461c2a3e1344740921d46` |
| Common evaluation exposure receipt | `0b89df2cd83048168ff9a35cd0b1cec9362940264aeee56fff5e2de0849e57a2` |
| Regional daily weather used for the accepted baseline inputs | ERA5 `VKGPX45BPEQJMVZZXZEG`, regional CSV `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |

The receiving receipt also verifies the four native-calendar daily demography members built with flat extrapolation, 10,224 rows including the four terminal population rows, and the daily cell-clock and regional weather joins. Record the daily demography pins and any agreed sensitivity in the producing settings. [Release receipt index](../data/README.md#pilot-release-receipt-index) · [Demography and weather pins](../data/analysis-inputs.toml)

Assign only complete local weeks to 2013–2016 training, 2017 tuning and 2018–2019 evaluation. Japan uses Monday–Sunday diagnosis weeks. The US uses Sunday–Saturday reporting weeks. Match on location and the inclusive local week start and end. Keep the original first and last model-day indices. The eight crossing rows remain in the staged panel and daily propagation and stay outside the primary training, tuning, calibration and scoring likelihoods. Preserve source-week labels for a separate sensitivity. A historical as-of analysis requires compatible dated outcome and predictor vintages and a jointly agreed availability rule. [Cutoff method](modelling-methodology.md#retrospective-surveillance-cutoffs)

The crossing intervals occur twice per source, once per location. Japan starts with 31 December 2012–6 January 2013 and crosses the training cutoff on 26 December 2016–1 January 2017. The US starts with 30 December 2012–5 January 2013 and crosses the evaluation boundary on 31 December 2017–6 January 2018.

Each cell gives **native weeks / reported outcomes / recorded exposure**. Exposure is paediatric sentinel site-weeks in Japan and reported PCR tests in the US. Totals are given by location so the two exposure units stay distinct.

| Location | Training | Tuning | Evaluation |
| --- | ---: | ---: | ---: |
| Hokkaido | 207 / 23,173 / 29,519 | 52 / 6,346 / 7,302 | 104 / 14,028 / 14,450 |
| Okinawa | 207 / 6,401 / 7,035 | 52 / 2,315 / 1,768 | 104 / 5,063 / 3,532 |
| HHS Region 1 | 208 / 3,091 / 53,365 | 52 / 1,866 / 29,409 | 103 / 6,139 / 82,779 |
| HHS Region 5 | 208 / 24,548 / 344,733 | 52 / 9,959 / 171,356 | 103 / 30,104 / 405,646 |

The primary comparison uses every eligible tested PCR interval. The 25- and 100-test floors retain 813 and 794 of the 830 baseline training intervals across the four locations, and all 414 baseline evaluation intervals. All three flag-based sensitivities omit the same Region 5 week, 30 December 2018–5 January 2019, leaving 102 weeks with 28,861 detections and 398,888 tests there. That exclusion also affects the temporal and Japan-to-US common calendars. Compare both models on identical native keys for each sensitivity. Keep CDC flags scoring-side for target weeks. The season-wide source flag can depend on detections and later weeks, including across the training cutoff. Japan retains its baseline support under each of these PCR screens. [Existing screen support](weekly-reporting-qa-2013-2019.md#pcr-screen-support-in-the-two-us-pilot-regions) · [Flag reconstruction](surveillance-audit-2013-2019.md#historical-outlier-flag-reconstruction) · [Common evaluation keys](pilot-geographic-holdouts.md#recorded-exposure-on-common-evaluation-weeks)

## Fold support and eligibility decisions

The table gives baseline complete weeks by role. Each geographic fold withholds all target outcomes from the retained fit and tuning. The calibration column gives available support for a separately eligible comparison.

| Target | Retained training | Retained tuning | Target calibration | Evaluation | Eligibility status |
| --- | ---: | ---: | ---: | ---: | --- |
| All-location temporal | 830 | 208 | — | 414 | Retrospective design accepted. Await frozen comparisons and audited access order. |
| Hokkaido | 623 | 156 | 207 | 104 | Blind and calibrated comparisons pending agreed target rules. Proposed same-country donor is Okinawa. |
| Okinawa | 623 | 156 | 207 | 104 | Blind and calibrated comparisons pending agreed target rules. Proposed same-country donor is Hokkaido. |
| HHS Region 1 | 622 | 156 | 208 | 103 | Blind and calibrated comparisons pending agreed target rules. Proposed same-country donor is Region 5. |
| HHS Region 5 | 622 | 156 | 208 | 103 | Blind and calibrated comparisons pending agreed target rules. Proposed same-country donor is Region 1. |
| Japan from the US | 416 | 104 | 414 | 208 | Blind and calibrated comparisons pending a justified Japan observation mapping, target inputs and approved country-transfer rule. |
| US from Japan | 414 | 104 | 416 | 206 | Blind and calibrated comparisons pending a justified US test-positivity mapping, target inputs and approved country-transfer rule. |

For blind transfer, document the independently justified target initialization, intercept, reporting scale and dispersion or concentration, and background if used. The denominator-only exposure exports contain native dates, model-day indices and either designated sites or total tests. Test totals minus PCR positives use target outcomes. For a separately calibrated comparison, approve one prespecified reporting multiplier per target location, including both locations separately in a country fold. Use only that location's complete 2013–2016 calibration keys. The multiplier acts on expected reports in Japan or positive-to-background odds in the US. Hold background shape, opening, dynamics and climate response fixed. Record each multiplier, calibration receipt and degrees of freedom, and apply the same policy to the calendar comparator. [Geographic protocol](pilot-geographic-holdouts.md#predictions-and-calibration) · [Target opening proposal](modelling-methodology.md#proposed-target-transmission-intercept-and-opening-state) · [Calibration delivery #283](https://github.com/will-s-hart/rsv-seasonality/pull/283)

## Decisions for Will and Torkel

| Decision | Evidence and next action |
| --- | --- |
| Exact fits and comparator pair | Will and Torkel specify the calendar comparator and simple climate benchmark, any additional eligible climate comparisons, model and code references, and common observation and nuisance freedom. The calendar dispersion and transfer checks used held years within the training window. [Calendar evidence](pilot-reporting-dispersion.md#calendar-baseline) |
| Observation choices and screens | Will proposes the exact Japan count link and dispersion, US PCR probability link, background and binomial or beta-binomial law, calibration bounds and target assumptions. Will and Torkel record the training, tuning and evaluation screen separately for each comparison. [Observation methods](modelling-methodology.md#aggregate-observation-interface) |
| Weather, opening and fit settings | Torkel supplies lag, measured field pins, retained-location scaling, daily propagation support, opening and donor settings, and original producing records for the wide, narrow and lag-seven runs. Will reconciles the native keys and regional contributions. Both owners select the final settings. [Weather #22](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Training #65](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7671813440) |
| Recovery and numerical acceptance | Will and Torkel specify the recovery scenarios, convergence and gradient criteria, and dispositions for unresolved fits before promoting any exploratory comparison. Torkel supplies the exact #212 and #284 producer receipts and any matched refits. [Opening-ceiling receipt](../Reports/2026-12-13_will_pilot_opening_score_comparison.md) · [Draft #212](https://github.com/will-s-hart/rsv-seasonality/pull/212) · [Draft #284](https://github.com/will-s-hart/rsv-seasonality/pull/284) |
| Final score and eligibility | Will and Torkel name the score, scoring window, pooling, uncertainty and reporting rules, and record the disposition of each blind and calibrated fold. Will verifies the observed rows and common native intervals. Torkel supplies actual score inputs and producer evidence after the freeze. [Release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) |

## Evaluation access order

1. Document prior access. The earlier Japan vintage analyses and US PCR revision QA examined evaluation-period source values. Observation delivery rehearsals matched released evaluation observations against synthetic predictor and scorer records. This packet uses aggregate source counts and exposure. The final temporal comparison can reserve the scoring stage and document decisions made after source QA. [Paired Japan vintage QA #103](https://github.com/will-s-hart/rsv-seasonality/pull/103) · [Japan revisions #341](https://github.com/will-s-hart/rsv-seasonality/pull/341) · [US revisions #345](https://github.com/will-s-hart/rsv-seasonality/pull/345) · [Observation receipt #336](https://github.com/will-s-hart/rsv-seasonality/pull/336)
2. Record the settings and data access by role. Confirm the permitted fitting and tuning data, target-independent inputs, selected screens and named fold eligibility. Record the time, owner, exact settings and source pins, together with any declared use of evaluation-period source QA. Publish each agreed decision in #108 or a linked record before final evaluation begins.
3. Deliver and pin predictions. Provide the predictors the verified retained training and tuning files, allowed target exposure, demography and weather. Torkel records producing code, settings, input and prediction digests, and the time of publication of each independently recorded prediction. Supply target calibration outcomes only to the separately eligible calibration run. Pin its calibration receipt and resulting prediction before opening evaluation observations. [Predictor delivery #329](https://github.com/will-s-hart/rsv-seasonality/pull/329) · [Calibration delivery #283](https://github.com/will-s-hart/rsv-seasonality/pull/283)
4. Release the common observations to scoring after the prediction records are pinned. Record how the frozen observation link and pinned predictions determine the final weekly distribution parameters before outcome access. Will records when and by whom the common observation file was exported and accessed. Each scorer records its SHA-256 alongside its own native keys and prediction digest. Use the fixed-prediction path for an agreed fixed-prediction comparison. For separate predictions, require both independently pinned producer records and the matching scorer assignments. [Common outcomes #336](https://github.com/will-s-hart/rsv-seasonality/pull/336) · [Independent prediction delivery #339](https://github.com/will-s-hart/rsv-seasonality/pull/339)
5. Verify the actual scores. Keep independently pinned scorer records, distribution inputs and weekly log masses. Check the production record linking the declared distributions to the pinned predictions. Recompute the weekly log masses and location totals on the common calendar, report exposure and exclusions, and publish each fold's eligibility disposition. Commit and file hashes establish byte identity. The dated production and access records establish the sequence. [Weekly totals #349](https://github.com/will-s-hart/rsv-seasonality/pull/349) · [Log-mass replay #352](https://github.com/will-s-hart/rsv-seasonality/pull/352)

For each comparison, retain the agreed freeze reference, fold and roles, exact code and settings, three screen choices, data and producer pins, and UTC timestamps with actors for prediction publication, calibration if applicable, observation export and access, and scoring. Record missing evidence against the relevant eligibility requirement.

[Input validation and reproduction](../Reports/2026-12-13_will_pilot_freeze_packet.md)
