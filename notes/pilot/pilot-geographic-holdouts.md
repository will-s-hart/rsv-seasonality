# Proposed geographic holdouts for the four-location integration pilot

The first panel stages Hokkaido, Okinawa and HHS Regions 1 and 5. There are two locations per country. Holding out one location leaves a single training location in its country. A four-fold rotation makes that limitation explicit and preserves both countries in each training fold. These folds can diagnose transfer within the pilot. Final region selection and geographic validation at broader scale remain joint decisions. [First panel bundle](https://github.com/will-s-hart/rsv-seasonality/pull/60) · [Retrospective split agreement](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Proposed folds and exact support

Use complete local weeks in 2013–2016 for training, 2017 for tuning, and 2018–2019 for evaluation. Freeze the comparison before scoring the all-location temporal baseline or any geographic fold. In each geographic fold, withhold the target location's outcomes at every date from the shared fit and tuning. Estimate feature scaling and model parameters from retained training locations only. Score the final temporal window at the target location. Run the two country holdouts through the same split and report them separately.

| Held location or country | Retained training weeks | Retained tuning weeks | Held evaluation weeks | Held 2013–2016 weeks available for separate calibration |
| --- | ---: | ---: | ---: | ---: |
| None, all-location temporal baseline | 830 | 208 | 414 across four locations | — |
| Hokkaido | 623 | 156 | 104 | 207 |
| Okinawa | 623 | 156 | 104 | 207 |
| HHS Region 1 | 622 | 156 | 103 | 208 |
| HHS Region 5 | 622 | 156 | 103 | 208 |
| Japan, training in the US | 416 | 104 | 208 | 414 |
| US, training in Japan | 414 | 104 | 206 | 416 |

All staged rows have an observed count and a positive denominator. The eight unassigned crossing weeks advance the model state but enter no primary likelihood, calibration or score. The source-week-label sensitivity gives 209 training, 52 tuning and 104 evaluation weeks per location. Japan's two train-labelled crossing weeks and the US's opening and first 2018 weeks explain the differences from the primary support. The Japan 2016/17 shift test keeps its separate training cutoff through 2015. [Cutoff policy](../modelling-methodology.md#retrospective-surveillance-cutoffs)

## Predictions and calibration

- **Without target outcomes.** Specify the target's observation mapping, baseline and initialization using external assumptions or a training-location rule before looking at target outcomes. Fix these for evaluation. For conditional US positivity the reported test total can supply the conditioning denominator. Its division into positive and negative tests comes from the outcome and stays outside the blind prediction. Japan's designated sentinel count can enter as recorded exposure information. If the target stream lacks a defensible observation distribution, record the blind score as unavailable and state the missing assumption.
- **With target calibration.** Use only the target's complete 2013–2016 weeks to fit a prespecified local observation scale. Use a log-ascertainment offset for Japan or a log-odds offset for US positivity. Keep transmission, initial-state rules, climate response and scaling fixed as estimated on the retained locations. Treat a baseline adaptation fit as a separate sensitivity with its own recorded degrees of freedom. Apply the same calibration policy to the calendar comparator. Freeze target parameters before the final score.
- **Across countries.** A single-country fit supplies no data on the held country's deviation from the shared climate curve. Use the shared curve for this transfer exercise and report the conditioning or calibration level explicitly. Use the two directions separately because the source streams and climates differ.

Check held-location weather against retained training support using the fixed training transformation. Record support by season and examine the weak climate-response directions before comparing the folds. Report log-score differences from the calendar and simple climate comparators at each location, along with coverage and timing diagnostics. Show every location's result before any country-balanced summary. Peaks at the scoring window edge need their own flag. The four pilot locations provide no estimate of variability across unobserved regions. [Climate identifiability check](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Opening-state check](https://github.com/will-s-hart/rsv-seasonality/pull/62)

### Recorded exposure for target predictions

Build the [staged panel](../modelling-methodology.md#first-pilot-inputs) locally and use the exposure exporter to give a prediction run its weekly denominators and native model-day keys. Use `none` for the all-location temporal fold. Each single-location fold takes one of `JP-01`, `JP-47`, `hhs1` and `hhs5`. Use `japan` for the US-to-Japan transfer and `us` for Japan-to-US. The export preserves every native week, including the crossing weeks with an empty `strict_period`. The allowed exposure is the recorded number of designated paediatric sites in Japan or all reported PCR tests in the US.

```sh
python -B python/export_pilot_target_exposure.py "$PILOT_BUNDLE" --target hhs5 > target-exposure.csv
python -B python/export_pilot_target_exposure.py "$PILOT_BUNDLE" \
    --target none --verify-release > temporal-exposure.csv
```

The command verifies the weekly digest against the staging manifest and writes a fixed set of fields. For the retrospective release, `--verify-release` also checks the input and the selected output CSV against the [analysis manifest](../../data/analysis-inputs.toml). Record the received exposure digest in the prediction run to bind its input to the fold. Target counts, positivity, source flags and outcome-availability metadata stay in the scoring input. The target PCR background rule cannot use the observed difference between total tests and positive tests. Freeze the reporting link and other target inputs under the [transfer protocol](../modelling-methodology.md#climate-transfer-in-the-four-location-pilot) before prediction or scoring. [Source replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-06_will_pilot_blind_exposure.md) · [Pinned exposure replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_will_pilot_pinned_prediction_exposure.md)

### Verify the weekly predictor inputs against the release

From the workspace holding the pinned weekly panel, check the retained training and tuning CSVs and the target exposure CSV before handing them to the prediction run. Specify the screen used for each fitting role. This example uses the Region 5 holdout and illustrates two screen settings. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

```sh
python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
    --target hhs5 --purpose training --screen min_100_tests > results/hhs5-retained-training-min-100.csv
python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
    --target hhs5 --purpose tuning --screen baseline > results/hhs5-retained-tuning-baseline.csv
python3 -B python/export_pilot_target_exposure.py "$PILOT_BUNDLE" \
    --target hhs5 --verify-release > results/hhs5-target-exposure.csv
python3 -B scripts/verify_pilot_predictor_inputs.py "$PILOT_BUNDLE" --target hhs5 \
    --training results/hhs5-retained-training-min-100.csv --training-screen min_100_tests \
    --tuning results/hhs5-retained-tuning-baseline.csv --tuning-screen baseline \
    --target-exposure results/hhs5-target-exposure.csv > results/hhs5-predictor-input-receipt.json
```

The verifier rebuilds both fitting exports from the weekly release pin and checks the exposure file against its committed fold pin. All three files must match the exporter bytes. Pass the verified files and the digest receipt to the prediction run. Keep the staged panel, target calibration outcomes and evaluation receipt in their designated workspaces. The prediction and scorer records document which inputs their respective runs consumed. [Validation replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-11_will_pilot_predictor_input_release.md)

### Verify the prediction exposure receipt

Use the prediction run's independently published record digest and specify the intended fold. The prediction run records the following fields in TOML.

| Run record field | Required value |
| --- | --- |
| `commit` | Full Git commit identifying the producing code |
| `target` | The fold selected for prediction |
| `weekly_sha256` | SHA-256 of the staged weekly panel |
| `prediction_exposure_sha256` | SHA-256 of the exposure CSV the predictor read |
| `prediction_sha256` | SHA-256 of the resulting prediction file |

```sh
python -B scripts/verify_pilot_prediction_exposure.py \
    results/target-exposure.csv results/fixed-prediction.csv results/prediction-run.toml \
    --target hhs5 --run-sha256 "$PREDICTION_RUN_SHA256" \
    > results/prediction-exposure-receipt.json
```

The receiver verifies the requested fold and release pins against the record and supplied files. Use the receipt's prediction digest as the pre-scoring pin in the paired comparison below. Producing-run validation establishes how the inputs were consumed. [Validation report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_will_pilot_prediction_receipt.md)

### Verify a prediction against its fitting inputs

Record the screens and SHA-256 digests of the training and tuning CSVs consumed by the predictor in `training_screen`, `training_observations_sha256`, `tuning_screen`, and `tuning_observations_sha256`. Include the prediction exposure fields listed above. Publish the producing TOML digest with the prediction handoff.

From the workspace holding the staged panel, supply the three input CSVs, the delivered prediction, the record and its published digest. Use the fold and both screens selected before prediction.

```sh
python3 -B scripts/verify_pilot_predictor_inputs.py "$PILOT_BUNDLE" --target hhs5 \
    --training results/hhs5-retained-training-min-100.csv --training-screen min_100_tests \
    --tuning results/hhs5-retained-tuning-baseline.csv --tuning-screen baseline \
    --target-exposure results/hhs5-target-exposure.csv \
    --prediction results/fixed-prediction.csv --producer-run results/prediction-run.toml \
    --producer-run-sha256 "$PREDICTION_RUN_SHA256" > results/predictor-delivery-receipt.json
```

Keep the delivery receipt with the fixed prediction and use its `prediction_sha256` field for the paired scoring check. The `prediction` entry verifies the producer’s recorded screens, input hashes and output bytes. Torkel can supply the producing settings and record. Will can verify the delivered files after the joint decision on the fold and screens. [Rehearsal](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-12_will_pilot_predictor_delivery.md)

### Verify a fixed prediction across paired scores

Use this receipt for a comparison on one prediction file and one common calendar. Record the prediction file's SHA-256 before scoring. Each scorer can then record the digest of the prediction file it used, the digest of its actual native key file, and the comparison metadata in its TOML run record.

| Run record field | Required value |
| --- | --- |
| `commit` | Full Git commit identifying that scorer's code |
| `role` | `baseline` or `comparison` |
| `target`, `screen` | Fold and common scoring screen in the paired calendar receipt, including on the baseline side |
| `weekly_sha256`, `evaluation_exposure_sha256` | The weekly panel and common exposure pins |
| `evaluation_keys_sha256` | SHA-256 of that scorer's emitted native keys |
| `prediction_sha256` | SHA-256 of the fixed prediction file consumed by that scorer |

Generate the paired calendar receipt using both emitted key files and keep the receipt digest from that verification. Obtain the two scorer record digests from the producing handoff. The shared prediction pin comes from the pre-scoring record.

```sh
python3 -B python/verify_pilot_fixed_prediction.py \
    results/paired-calendar.json results/fixed-prediction.csv \
    results/baseline-score.toml results/comparison-score.toml \
    --calendar-sha256 "$CALENDAR_SHA256" --prediction-sha256 "$PREDICTION_SHA256" \
    --baseline-run-sha256 "$BASELINE_RUN_SHA256" --comparison-run-sha256 "$COMPARISON_RUN_SHA256" \
    > results/fixed-prediction-receipt.json
```

The receipt checks the recorded inputs, their bytes and their linkage. Scorer and model validation still establish that the prediction was fixed before held outcomes were read and how the scores were calculated. This contract applies when both scores intentionally use the same prediction, such as a fixed-mean comparison of score formulations. For independently fitted predictions, use [the two-producer handoff](#verify-scores-from-two-prediction-producers). [Paired calendar verifier #217](https://github.com/will-s-hart/rsv-seasonality/pull/217) · [Validation report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_will_pilot_fixed_prediction_provenance.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Verify the complete paired-score handoff

Use one command to verify the prediction producer and both scorers for the same fold and screen. Supply the predictor's exposure CSV, the released evaluation exposure JSON, the two emitted key files, and the three independently published run-record digests. The command verifies the producing record's fold, derives the shared prediction digest from the verified prediction, and uses it for both scorer records. It writes the producer, calendar and scorer receipts together.

```sh
python3 -B scripts/verify_pilot_score_delivery.py \
    --target hhs5 --screen unflagged \
    --prediction results/fixed-prediction.csv \
    --prediction-exposure results/target-exposure.csv \
    --producer-run results/prediction-run.toml --producer-run-sha256 "$PREDICTION_RUN_SHA256" \
    --evaluation-exposure results/evaluation-exposure.json \
    --baseline-keys results/baseline-keys.csv --comparison-keys results/comparison-keys.csv \
    --baseline-run results/baseline-score.toml --baseline-run-sha256 "$BASELINE_RUN_SHA256" \
    --comparison-run results/comparison-score.toml --comparison-run-sha256 "$COMPARISON_RUN_SHA256" \
    > results/score-delivery-receipt.json
```

This handoff applies to a pair that intentionally uses one fixed prediction. Keep the receipt with the original delivery. The scoring protocol and numerical score checks remain separate steps. [Validation replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_will_pilot_score_delivery_chain.md)

#### Bind both scorer records to the released observations

After the scoring settings are frozen, export the common observation table in the scoring workspace. Use the same fold and screen as the paired calendar. The file contains the released counts, denominators, source versions and native model-day indices on that calendar. Give both scorers the same file and keep it with the scoring inputs.

```sh
python3 -B python/export_pilot_evaluation_observations.py \
    "$PILOT_BUNDLE" results/evaluation-exposure.json --target hhs5 --screen unflagged \
    > results/evaluation-observations.csv
```

Each scorer records the digest of the file it consumed as `evaluation_observations_sha256` in its TOML. Add `--evaluation-bundle "$PILOT_BUNDLE" --evaluation-observations results/evaluation-observations.csv` to the paired delivery command. The verifier reconstructs the exact table from the two release pins, requires the delivered bytes to match and checks the digest in both independently pinned scorer records. Its receipt carries the shared digest. [Validation replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_evaluation_observations.md)

### Verify scores from two prediction producers

A comparison of independently fitted prediction files, such as a calendar reference and a climate fit, uses a producer record with a distinct published digest for each side. Both producers use the same released target exposure for the fold. Each scorer records its own `prediction_run_sha256`, even when the predictions coincide byte for byte. Give both scorers the same [released observation export](#bind-both-scorer-records-to-the-released-observations) and record its digest as `evaluation_observations_sha256` in both TOMLs. The other [paired scoring fields](#verify-a-fixed-prediction-across-paired-scores) also apply.

```sh
python3 -B scripts/verify_pilot_independent_score_delivery.py \
    --target hhs5 --screen unflagged \
    --prediction-exposure results/target-exposure.csv \
    --evaluation-exposure results/evaluation-exposure.json \
    --evaluation-bundle "$PILOT_BUNDLE" \
    --evaluation-observations results/evaluation-observations.csv \
    --baseline-prediction results/baseline-prediction.csv \
    --baseline-producer-run results/baseline-producer.toml --baseline-producer-run-sha256 "$BASELINE_PRODUCER_SHA256" \
    --baseline-keys results/baseline-keys.csv \
    --baseline-score-run results/baseline-score.toml --baseline-score-run-sha256 "$BASELINE_SCORE_SHA256" \
    --comparison-prediction results/comparison-prediction.csv \
    --comparison-producer-run results/comparison-producer.toml --comparison-producer-run-sha256 "$COMPARISON_PRODUCER_SHA256" \
    --comparison-keys results/comparison-keys.csv \
    --comparison-score-run results/comparison-score.toml --comparison-score-run-sha256 "$COMPARISON_SCORE_SHA256" \
    > results/independent-score-delivery-receipt.json
```

The verifier reconstructs the observation table and records its digest in the receipt. Each score record must match that digest and its own native keys, prediction bytes and producer digest. Keep the receipt with the original records for the [paired weekly score check](#reconcile-paired-weekly-score-outputs). Numerical score validation and checks of the training, tuning and evaluation sequence remain separate. [Validation report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_independent_score_delivery.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Observation files for fitting and tuning

Export one fitting role from the [staged panel](../modelling-methodology.md#first-pilot-inputs). The `training` and `tuning` exports use retained locations only. Specify `--target none` for the four-location temporal baseline. The `calibration` export uses complete 2013–2016 weeks from the held location or locations. Provide it only to the run that fits a target observation multiplier.

```sh
python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" --target hhs5 --purpose training > results/hhs5-retained-training.csv
python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" --target hhs5 --purpose tuning > results/hhs5-retained-tuning.csv
python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" --target hhs5 --purpose calibration > results/hhs5-target-calibration.csv
```

The export checks the staging digest and native weeks and keeps the source, denominator and model-day keys. Omit `--screen` to export every week assigned to the role, including missing observations as blanks. Crossing weeks and 2018–2019 outcomes stay in the staged bundle for their designated roles. [Default export replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-06_will_pilot_fit_observations.md)

Supply `--screen` to use the corresponding eligible keys from the [fold receipt](#observation-screen-support-by-fold). The options are `baseline`, `unflagged`, `min_25_tests`, `min_100_tests`, `unflagged_min_25_tests` and `unflagged_min_100_tests`. Each sensitivity uses the baseline mask for Japan. Use the original `first_model_day` and `last_model_day` to link the retained intervals to the daily predictor table. Will and Torkel still need to agree the reporting and propagation rules before scoring. [Screened export verification](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_screened_fit_observations.md)

```sh
python3 -B python/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
    --target hhs5 --purpose training --screen min_100_tests > results/hhs5-retained-training-min-100.csv
```

For a one-multiplier calibration, the [calibration delivery receipt](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-11_will_pilot_calibration_delivery_receipt.md) verifies the prediction, its independently pinned producer record and the exact screened calibration observation CSV. It records the held training weeks and denominators separately from the common evaluation receipt. Keep that receipt with the calibrated scoring record.

#### Verify the native keys supplied to a training profile

Have the profile write its native training intervals as a CSV with `target,location_id,week_start,week_end`. Use the existing target names and inclusive ISO dates. The verifier compares the exact interval set against the selected screen on the pinned panel, independent of row order. Omit `--target` to check all seven folds, or give one target for a single-fold file. The receipt contains the weekly panel and key file digests, the screen and the verified counts. Save it with the run to bind the recorded training support to the inputs. [Baseline and screened replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_verify_pilot_training_keys.md)

```sh
python3 -B python/verify_pilot_training_keys.py "$PILOT_BUNDLE" "$PROFILE_KEYS" \
    --screen baseline > results/pilot-training-key-receipt.json
```

The baseline weather diagnostic already emits this key format. Use the key file emitted at the likelihood input once the profile is available. The key receipt covers the weekly observation terms. Daily predictor dates, propagation through screened weeks and the lag belong in the profile's separate run record. [Daily support check](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_fixed_lag_weather_support.md) · [Pilot freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Add `--training-denominators` to record each retained location’s exposure under `training_denominators_by_target`. The entry gives the sum on baseline-eligible training weeks, the sum on the verified native keys, and the baseline sum minus the retained sum. Japan sums designated paediatric sentinel sites as site-weeks. The US sums reported PCR tests. Each fold's entries cover its retained locations. [Measured replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_pilot_training_denominators.md)

```sh
python3 -B python/verify_pilot_training_keys.py "$PILOT_BUNDLE" "$PROFILE_KEYS" \
    --screen baseline --training-denominators > results/pilot-training-denominator-receipt.json
```

#### Verify paired PCR log probabilities

Save a separate CSV from each reporting law at the point where the likelihood sums the weekly PCR terms. Each file uses the header `target,location_id,week_start,week_end,reported_tests,reported_positives,probability,log_mass`. Use the fitted probability and finite full observation log probability with enough precision to round-trip. Record an impossible point mass or other nonfinite log probability in the profile’s fit diagnostics. At a common profile coordinate, nuisance refits may give different probabilities under the two laws.

```sh
python3 -B python/verify_pilot_pcr_profile_scores.py "$PILOT_BUNDLE" \
    "$BINOMIAL_SCORES" "$BETABINOMIAL_SCORES" --target none --screen baseline \
    --concentration "$FITTED_CONCENTRATION" > results/pilot-paired-pcr-profile-scores.json
```

Supply the concentration shared by the retained US locations, or `inf` for the binomial limit. The command verifies both interval sets and reported counts against the same pinned training export. It independently recomputes the full weekly log probabilities and sums them by region. Save one receipt for the common zero coordinate and one for the two selected optima, with the corresponding coordinates and nuisance settings in the profile run record. Use the separate key verifier above for the full Japan–US likelihood and retain the joint evaluation freeze. [Verification report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_paired_pcr_profile_scores.md)


#### Verify the direct country profile with Hokkaido held out

For a direct profile fitted on Okinawa and HHS Regions 1 and 5, pass `--target JP-01` to both receiving checks. The input check requires the three retained daily demographic files and compares the observation export with the pinned weekly panel. The score check takes `--profile-path country` and sums the selected paired log probabilities over those same three locations. Both commands take an independently published run-record digest. The optimizer's retained weather scaling and daily propagation need their own producing evidence. [Verified 623-week receipt and commands](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-11_will_hokkaido_retained_profile_receipt.md) · [Proposed fit and rationale](https://github.com/will-s-hart/rsv-seasonality/blob/a9d3a08014f7cb43e283d2dd7aaa9e0fbc1610f3/Reports/2026-12-11_2_torkel_codex.md)

### Observation screen support by fold

Run the fold receipt on the same staged bundle. It projects the [existing observation screens](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-reporting-qa-2013-2019.md#eligibility-on-the-staged-four-location-panel) onto retained training, retained tuning, target calibration and evaluation. The temporal baseline uses all four locations for training, tuning and evaluation. Each geographic fold uses held locations for evaluation and separate calibration. Japan keeps baseline eligibility under every US PCR sensitivity.

```sh
python3 -B python/audit_pilot_fold_screen_support.py "$PILOT_BUNDLE" > results/pilot-fold-screen-support.json
```

The receipt gives calendar and eligible week totals, baseline exclusion reasons, and screen exclusions for each role. Join the `[location_id, week_start]` keys to the fitting or scoring file from the same weekly digest. `common_evaluation_keys` intersects the baseline and each sensitivity's evaluation masks so both scores use the same native weeks. The receipt also lists the unassigned crossing weeks outside the roles.

Keep this receipt with the scoring and fit-input checks. Its masks use response availability and the supplied source flag, which may depend on detections. Use the [target exposure file](#recorded-exposure-for-target-predictions) for blind prediction. [Fold replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-07_will_pilot_fold_screen_support.md)

### Recorded exposure on common evaluation weeks

Add `--evaluation-exposure` to record the screening loss in exposure units as well as weeks. For each fold and scoring location, `evaluation_exposure_by_location` gives the baseline weeks and summed denominators, followed by the shared and excluded weeks and denominators for each baseline-to-screen intersection. Japan sums weekly designated paediatric sites as site-weeks. The US sums reported PCR tests. Use the weekly SHA-256 to match the [native weather join](../data-sources.md#check-the-first-daily-weather-join) and keep the receipt on the scoring side.

```sh
python3 -B python/audit_pilot_fold_screen_support.py "$PILOT_BUNDLE" \
    --evaluation-exposure > results/pilot-evaluation-exposure.json
```

The measured-panel replay verifies 414 baseline weeks and 35 common-key intersections. The flag sensitivities remove one HHS Region 5 evaluation week and its 6,758 PCR tests. The volume-only screens retain every evaluation week. [Exact input pins and replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_pilot_evaluation_exposure.md)

### Verify the keys summed in a paired evaluation

Once the scoring protocol is agreed, have each scorer write `target,location_id,week_start,week_end` for the intervals it actually sums. For a baseline-to-screen comparison, both files must use the common evaluation weeks for that screen and fold. For a comparison on full baseline support, pass `--screen baseline`. The screen here selects the scoring calendar. Record each fit's training screen separately.

```sh
python3 -B python/verify_pilot_evaluation_keys.py results/pilot-evaluation-exposure.json \
    results/baseline-evaluation-keys.csv results/comparison-evaluation-keys.csv \
    --target hhs5 --screen unflagged > results/pilot-paired-evaluation-keys.json
```

The command verifies the pinned exposure receipt and weekly panel identity, then matches both files to the exact seven-day intervals. Its JSON records the two input file digests and the common week and exposure totals by location. Use it in the scoring workspace. The verification covers interval support. The producing score records must identify the run, fitted prediction and observation method. [Validation and measured panel replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_paired_evaluation_keys.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Verification and decision

The count replay used PR #60 head `3a87232df0af08653b78165c066cd8c8ac109bc0` and the staged `weekly.csv` with SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. An independent date-containment check reproduced each row's primary assignment. To reproduce the support counts, group the staged rows by `location_id` and `strict_period`. Sum the training and tuning counts over the retained locations, and count target `holdout` rows. Use target `train` rows only for the separate calibration variant. [Exact panel review](https://github.com/will-s-hart/rsv-seasonality/pull/60#pullrequestreview-6186342013)

The [agreed four-location protocol](../modelling-methodology.md#climate-transfer-in-the-four-location-pilot) uses these four single-location diagnostics and the two separate directional transfers. The counts here describe calendar support before observation screening. Will owns the blind observation inputs and the separate one-multiplier calibration. Torkel owns the continuous weather, training-only transformation, support diagnostics and fold-specific climate fit. The broader geographic reserve and joint freeze remain open.

### Reconcile paired weekly score outputs

After verifying the paired delivery, record the verifier's receipt digest for the receiver. Each scorer can emit a CSV with `target,location_id,week_start,week_end,log_mass` and put its SHA-256 in `evaluation_scores_sha256` in the scorer record. The weekly value is the log predictive probability mass of the observed count. Use `-Inf` when the scorer assigns zero probability to an observed count. Emit one row per evaluated native interval in each scorer's verified key file.

```sh
python3 -B python/verify_pilot_evaluation_score_totals.py \
    results/score-delivery-receipt.json results/evaluation-exposure.json \
    --delivery-sha256 "$SCORE_DELIVERY_SHA256" \
    --baseline-keys results/baseline-keys.csv --baseline-run results/baseline-score.toml \
    --baseline-scores results/baseline-weekly-scores.csv \
    --comparison-keys results/comparison-keys.csv --comparison-run results/comparison-score.toml \
    --comparison-scores results/comparison-weekly-scores.csv > results/paired-score-totals.json
```

The verification rechecks the released evaluation calendar, the two exact scorer records and the weekly score files named in them. It pairs rows by native interval and reports each location's two totals, comparison minus baseline, and common weeks and exposure on the same support. The JSON uses `"-Inf"` for an impossible observation's location total, `"+Inf"` or `"-Inf"` for a one-sided infinite gap, and `null` when both totals are `"-Inf"`. Keep numerical results in the scoring workspace through the joint freeze. This step verifies delivered values and aggregation. The producing runs must establish the common scoring rule, actual evaluation sequence and calculation of each mass. [Synthetic verification](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_evaluation_score_totals.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Score pinned weekly distributions

After the joint freeze and the prediction handoff, supply the scorer with the pinned producer record, weekly distributions and common-screen evaluation observations. Supply one distribution per released native interval using the schema in the next section. Obtain the three file digests through the handoff. [Observation exporter](../../python/export_pilot_evaluation_observations.py)

Use `--config RUN.toml` to set `target`, `screen`, `role` and `mode` together. Set `mode` to `blind` for an unadjusted producer record or `calibrated` for a producer record from target calibration. The scorer checks the configured mode before reading observations. Paths and published artifact digests are command arguments. Each score record embeds the settings, and a configured run also records the SHA-256 of its TOML. The provisional configurations can be used with synthetic inputs before the freeze. [Provisional calibration and scoring configurations](../../configs/m4/evaluation.md)

```sh
julia --startup-file=no --project=. scripts/pilot_evaluation_score.jl \
    --config "$RUN_CONFIG" "$BASELINE_PRODUCER" "$BASELINE_PRODUCER_SHA256" \
    "$BASELINE_DISTRIBUTIONS" "$BASELINE_DISTRIBUTIONS_SHA256" \
    "$EVALUATION_OBSERVATIONS" "$EVALUATION_OBSERVATIONS_SHA256" results/baseline-score
```

For positional use, replace `--config "$RUN_CONFIG"` with `TARGET SCREEN ROLE`. The positional command derives the mode from the producer record.

Run once per comparator on the same released observations, using the roles `baseline` and `comparison`. Each output directory contains `keys.csv`, `weekly-scores.csv` and `run.toml`. Pass the exact distribution CSV used by the scorer to the numerical replay. For a configured same-country blind score, give the scorer the original producer TOML used by target calibration and the evaluation-only blind CSV pinned in `evaluation_score_inputs_sha256`. The scorer checks a declared evaluation distribution pin before reading observations in either invocation form. For the calibrated score, supply the per-role producer TOML emitted by the calibration command and the calibrated distribution CSV it pins. Use a new scoring output directory. The scorer checks the calibrated pair's role, screen and distribution digest before reading the evaluation observations and carries the calibration run digest into the score run record. Use the paired receiving commands to report totals by location. [Blind producer records and calibration](../../scripts/README.md#produce-a-calibrated-pair)

The run record timestamps this invocation’s observation read. The dated access declaration records when the distributions were pinned and when scoring access first occurred. [Access order](pilot-freeze-packet.md#evaluation-access-order)

### Recompute individual weekly log masses

Ask each scorer to emit the distribution inputs it used, alongside its existing weekly score CSV. Use `target,location_id,week_start,week_end,family,expected_reports,nb2_shape,probability,concentration` as the input header. Record the input file digest as `evaluation_score_inputs_sha256` in the same independently pinned scorer record as `evaluation_observations_sha256` and `evaluation_scores_sha256`.

| Family | Required parameters |
| --- | --- |
| `nb2` | Japan's final weekly expected report count after any exposure or reporting adjustment, plus finite positive `nb2_shape` |
| `binomial` | US PCR test-positive `probability` after any reporting or calibration adjustment |
| `beta_binomial` | The same US PCR `probability`, plus finite positive `concentration` |

Leave the unused parameter fields empty. Use round-trippable numeric precision. The released panel supplies the count and PCR test denominator. Japan's recorded expectation is already a total for the week. Use `binomial` when the scorer selects the binomial limit. Exact boundary probabilities and zero expected reports are supported. A score on an impossible observation must be `-Inf`.

```sh
python3 -B python/verify_pilot_evaluation_log_masses.py \
    "$PILOT_BUNDLE" results/evaluation-exposure.json results/baseline-score.toml \
    results/baseline-score-inputs.csv results/baseline-weekly-scores.csv \
    --target hhs5 --screen unflagged --run-sha256 "$BASELINE_RUN_SHA256" \
    > results/baseline-log-mass-receipt.json
```

Run the same check for the comparison scorer. The audit rebuilds the released observation table and checks the coverage of both emitted files by native interval. It reports each location's family counts, impossible observations and maximum absolute discrepancy. It checks the reported masses conditional on the declared distribution inputs. The paired receipts still establish prediction and scorer linkage. Producing-run review must establish how the means and probabilities were obtained and when the held outcomes were read. [Synthetic verification](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_evaluation_log_mass_replay.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Verify both numerical scores in one receipt

For a comparison with two independent prediction producers, supply the same prediction and scorer records as in the [paired delivery check](#verify-scores-from-two-prediction-producers), plus each scorer's weekly distribution inputs and log masses. Run this in the scoring workspace after the joint freeze.

Add `--by-evaluation-year` for descriptive paired totals by location and year under `totals.by_location_and_year`. Assign each complete native week to the calendar year of its local midpoint, three days after its inclusive start. Count the week and all of its site-weeks or PCR tests once. The baseline Region 5 interval from 30 December 2018 through 5 January 2019 belongs to 2019. Flag-based screens remove it from that year's common totals. Use the two blocks to describe how the paired result varies over time. Both owners still need to agree any inferential procedure. [Year-block check](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-14_will_pilot_evaluation_year_totals.md)

```sh
python3 -B scripts/verify_pilot_paired_numerical_scores.py \
    --target hhs5 --screen unflagged \
    --prediction-exposure results/hhs5-prediction-exposure.csv \
    --evaluation-exposure results/evaluation-exposure.json \
    --evaluation-bundle "$PILOT_BUNDLE" --evaluation-observations results/evaluation-observations.csv \
    --baseline-prediction results/baseline-prediction.csv \
    --baseline-producer-run results/baseline-producer.toml --baseline-producer-run-sha256 "$BASELINE_PRODUCER_SHA256" \
    --baseline-keys results/baseline-keys.csv \
    --baseline-score-run results/baseline-score.toml --baseline-score-run-sha256 "$BASELINE_SCORE_SHA256" \
    --baseline-score-inputs results/baseline-distributions.csv --baseline-scores results/baseline-weekly-scores.csv \
    --comparison-prediction results/comparison-prediction.csv \
    --comparison-producer-run results/comparison-producer.toml --comparison-producer-run-sha256 "$COMPARISON_PRODUCER_SHA256" \
    --comparison-keys results/comparison-keys.csv \
    --comparison-score-run results/comparison-score.toml --comparison-score-run-sha256 "$COMPARISON_SCORE_SHA256" \
    --comparison-score-inputs results/comparison-distributions.csv --comparison-scores results/comparison-weekly-scores.csv \
    > results/paired-numerical-scores.json
```

The receipt contains the verified delivery, both numerical checks and the location totals of the checked weekly values on common exposure. The command emits a receipt only after both sets of log masses agree with the declared distributions. A failed numerical check identifies the baseline or comparison role. The producing-run review separately establishes how each prediction was converted to these distributions, which rules were frozen and when held outcomes were accessed. [Verification report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_paired_numerical_scores.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Verify the declared temporal score access order

For the all-location temporal comparison (`target = "none"`), Will can verify the recorded chronology after receiving both independently produced sets of scores. Use the [paired numerical receipt](#verify-both-numerical-scores-in-one-receipt), the approved freeze settings file, and the dated access declaration. Obtain the SHA-256 digest of each file through the independent handoff.

```sh
python3 -B scripts/verify_pilot_temporal_score_access.py access.toml paired-numerical.json freeze-settings.md \
  --access-sha256 "$PUBLISHED_ACCESS_SHA256" \
  --paired-sha256 "$PUBLISHED_PAIRED_RECEIPT_SHA256" \
  --freeze-sha256 "$PUBLISHED_FREEZE_SETTINGS_SHA256"
```

Set the TOML declaration’s top-level `target`, `screen`, `paired_receipt_sha256`, `freeze_settings_sha256` and `evaluation_observations_sha256` fields to the matching values. Add a `prior_evaluation_access` string describing the relevant source QA and any other previously declared access. Use `[freeze]` and `[observation_export]` tables for the agreed settings publication and common observation export. Every event table contains a nonempty `actor` and a quoted UTC `at_utc` with seconds and a trailing `Z`.

In each `[baseline]` and `[comparison]` table, record the SHA-256 of the prediction (`prediction_sha256`), producer record (`prediction_run_sha256`), weekly distribution file (`evaluation_score_inputs_sha256`), weekly log masses (`evaluation_scores_sha256`), and scorer record (`score_run_sha256`). Add four event subtables for each role. The baseline scorer’s first-access entry uses the following fields.

```toml
[baseline.first_evaluation_access]
actor = "Actual scorer"
at_utc = "2026-12-20T14:00:00Z"
```

- `prediction_publication` records publication of the pinned producer and prediction files after the freeze and before the observation export.
- `distribution_pin` records the pin for the weekly distributions of that role. Use the same timestamp as prediction publication if the files were published together. Require both roles to record their pins before either scorer's first evaluation access.
- `first_evaluation_access` records that role's first access to the scoring observations, at or after export.
- `score_completion` records completion of the pinned scoring output, at or after that role's first access.

The receipt verifies the declared timestamps and their artifact bindings. Delivery review still needs the dated evidence for actual data access and the producing records for the prediction-to-distribution mapping. This command covers the temporal pair, where neither role uses a separate target calibration. Will and Torkel can record eligibility and design decisions for geographic comparisons under [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108). [Validation](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-14_will_pilot_temporal_score_access.md)
