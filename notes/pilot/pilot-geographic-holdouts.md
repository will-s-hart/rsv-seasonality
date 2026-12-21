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

For the current M5 handoff, [score each role](#score-pinned-weekly-distributions) and keep its [independent log-mass receipt](#recompute-individual-weekly-log-masses).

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

The receiver verifies the requested fold and release pins against the record and supplied files. Keep the receipt's prediction digest as the pre-scoring pin for that prediction. Producing-run validation establishes how the inputs were consumed. [Validation report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_will_pilot_prediction_receipt.md)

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

Keep the delivery receipt and its `prediction_sha256` field with the fixed prediction. The `prediction` entry verifies the producer’s recorded screens, input hashes and output bytes. Torkel can supply the producing settings and record. Will can verify the delivered files after the joint decision on the fold and screens. [Rehearsal](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-12_will_pilot_predictor_delivery.md)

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

The receipt checks the recorded inputs, their bytes and their linkage. Scorer and model validation still establish that the prediction was fixed before held outcomes were read and how the scores were calculated. This contract applies when both scores intentionally use the same prediction, such as a fixed-mean comparison of score formulations. For independently fitted predictions, [score and recompute each role](#score-pinned-weekly-distributions). [Paired calendar verifier #217](https://github.com/will-s-hart/rsv-seasonality/pull/217) · [Validation report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_will_pilot_fixed_prediction_provenance.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Verify the complete paired-score handoff

The single-command delivery check for two scores on one prediction is historical. Its wrapper was archived in [#422](https://github.com/will-s-hart/rsv-seasonality/pull/422). [Validation replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_will_pilot_score_delivery_chain.md)

### Bind both scorer records to the released observations

After the scoring settings are frozen, export the common observation table in the scoring workspace. Use the fold and screen selected for scoring. The file contains the released counts, denominators, source versions and native model-day indices on that calendar. Give both scorers the same file and keep it with the scoring inputs.

```sh
python3 -B python/export_pilot_evaluation_observations.py \
    "$PILOT_BUNDLE" results/evaluation-exposure.json --target hhs5 --screen baseline \
    > results/evaluation-observations.csv
```

Each scorer records the digest of the file it consumed as `evaluation_observations_sha256` in its TOML. The [per-role receiver](#recompute-individual-weekly-log-masses) reconstructs the exact table from the two release pins and checks that digest in the pinned scorer record. [Validation replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_evaluation_observations.md)

### Verify scores from two prediction producers

Use a distinct producer record and published digest for each role. Give both scorers the same [released observation export](#bind-both-scorer-records-to-the-released-observations). Follow the [per-role scoring and recomputation commands](#score-pinned-weekly-distributions). The earlier two-producer delivery wrapper was archived in [#422](https://github.com/will-s-hart/rsv-seasonality/pull/422). [Historical validation report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_independent_score_delivery.md)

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

The historical paired totals command (`python/verify_pilot_evaluation_score_totals.py`) expects a paired delivery receipt with a `calendar` field from the wrapper archived in [#422](https://github.com/will-s-hart/rsv-seasonality/pull/422). For M5 scoring with the commands below, keep the [two per-role receipts](#compare-independently-recomputed-scores). [Historical command and synthetic replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_evaluation_score_totals.md)

### Score pinned weekly distributions

After the joint freeze, prediction handoff and evaluation outcome release, supply the scorer with the pinned producer record, weekly distributions and common-screen evaluation observations. Supply one distribution per released native interval using the schema in the next section. Obtain the three file digests through the handoff. Set `SCORE_CONFIG` to the matching fold, mode and role file from the approved freeze tag’s `configs/frozen/` directory. [Frozen scoring configurations](../../configs/frozen/README.md#score-the-released-outcomes) · [Observation exporter](../../python/export_pilot_evaluation_observations.py)

The configuration sets `target`, `screen`, `role` and `mode`. The scorer checks that `mode` agrees with whether the producer records a calibration run, and verifies the target, distribution digest and any required producer metadata before reading evaluation observations. The run record embeds the resolved settings and the SHA-256 of the supplied TOML.

```sh
julia --startup-file=no --project=. scripts/pilot_evaluation_score.jl \
    --config "$SCORE_CONFIG" "$BASELINE_PRODUCER" "$BASELINE_PRODUCER_SHA256" \
    "$BASELINE_DISTRIBUTIONS" "$BASELINE_DISTRIBUTIONS_SHA256" \
    "$EVALUATION_OBSERVATIONS" "$EVALUATION_OBSERVATIONS_SHA256" results/baseline-score
```

For a positional run outside M5, replace `--config "$SCORE_CONFIG"` with `TARGET SCREEN ROLE`. The positional command derives the mode from the producer record.

Run once per comparator on the same released observations. For the comparison run, select the comparison configuration and supply its own producer record, distributions and digests. Use a new output directory for each run. The scorer writes `keys.csv`, `weekly-scores.csv` and `run.toml`.

For configured blind scoring, the producer record must specify `role` and `screen` matching the configuration. A configured single-location run also requires the producer to pin the evaluation-only distribution CSV in `evaluation_score_inputs_sha256`. The temporal and positional commands accept `prediction_sha256` as the distribution digest if it pins the exact supplied CSV. Before opening observations, the scorer checks that the chosen digest matches the supplied CSV's bytes.

For a calibrated score, supply the per-role producer TOML and adjusted distribution CSV from the calibration command. The scorer checks the role, screen and adjusted distribution digest before reading observations. The score run record carries the calibration run digest. [Calibration producer](https://github.com/will-s-hart/rsv-seasonality/pull/419)

The run record timestamps this invocation’s observation read. The dated access evidence records when the distributions were pinned and when scoring access first occurred. [Access order](pilot-freeze-packet.md#evaluation-access-order)

For the pre-registered temporal secondary scores, select the configuration for [seasonal-profile linear](../../configs/m5/score-temporal-seasonal-profile-linear.toml) or [four-unit shared neural](../../configs/m5/score-temporal-shared-neural.toml). Supply the model's pinned blind producer and distribution and the same released observations used for the temporal primary pair. Use the frozen baseline and comparison scoring configurations for each common-dispersion pair. Include a secondary score only when its blind predictions were pinned before the evaluation outcome release. [Freeze addendum](../decisions.md#freeze-addendum-20-december-2026)

### Recompute individual weekly log masses

Keep the exact distribution CSV passed to each scoring run alongside its `weekly-scores.csv`. Use `target,location_id,week_start,week_end,family,expected_reports,nb2_shape,probability,concentration` as the input header. The scorer records the CSV digest as `evaluation_score_inputs_sha256` alongside `evaluation_observations_sha256` and `evaluation_scores_sha256` in `run.toml`.

| Family | Required parameters |
| --- | --- |
| `nb2` | Japan's final weekly expected report count after any exposure or reporting adjustment, plus finite positive `nb2_shape` |
| `binomial` | US PCR test-positive `probability` after any reporting or calibration adjustment |
| `beta_binomial` | The same US PCR `probability`, plus finite positive `concentration` |

Leave the unused parameter fields empty. Use round-trippable numeric precision. The released panel supplies the count and PCR test denominator. Japan's recorded expectation is already a total for the week. Configured scoring requires `nb2` for Japan and `beta_binomial` for US PCR. Positional diagnostic scoring also accepts `binomial` for US PCR. Exact boundary probabilities and zero expected reports are supported. A score on an impossible observation must be `-Inf`.

```sh
python3 -B python/verify_pilot_evaluation_log_masses.py \
    "$PILOT_BUNDLE" results/evaluation-exposure.json results/baseline-score/run.toml \
    "$BASELINE_DISTRIBUTIONS" results/baseline-score/weekly-scores.csv \
    --target none --screen baseline --run-sha256 "$BASELINE_RUN_SHA256" \
    > results/baseline-log-mass-receipt.json
python3 -B python/verify_pilot_evaluation_log_masses.py \
    "$PILOT_BUNDLE" results/evaluation-exposure.json results/comparison-score/run.toml \
    "$COMPARISON_DISTRIBUTIONS" results/comparison-score/weekly-scores.csv \
    --target none --screen baseline --run-sha256 "$COMPARISON_RUN_SHA256" \
    > results/comparison-log-mass-receipt.json
```

Run the command once per role with that role's independently published score run digest, exact distribution CSV and score output directory. It rebuilds the common observation table and checks both CSVs against the released native intervals. Its receipt gives family counts, impossible observations and the maximum absolute difference from the independent recomputation for each location. Producing-run review establishes how the distributions were obtained and when outcomes were accessed. [Synthetic verification](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-13_will_pilot_evaluation_log_mass_replay.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

### Compare independently recomputed scores

The independent recomputation handoff ends with `baseline-log-mass-receipt.json` and `comparison-log-mass-receipt.json` for the same fold and screen. Keep both receipts with the pinned inputs, native keys and weekly scores. The receiver checks each role against the same released intervals. For a single-location comparison, use the corresponding target in both recomputation commands.

### Report paired scores by fold and location

After independently recomputing both roles, pass the baseline and comparison scorer output directories in that order, along with the common observations supplied to the scorer. For a temporal secondary contrast, pass either primary role first and the secondary role second. The command reads the target, screen, role and mode from `run_configuration` in each `run.toml`. Both runs must agree on the target, screen and mode. A calibrated pair must share the same calibration run digest.

Link the freeze tag and both independent recomputation receipts in the final M5 report. Include the maximum absolute weekly discrepancy and the count of impossible weeks for each location and role from the receipts.

Sum each role's log masses over the common native weeks by location, using the same observation CSV for exposure totals. The command prints Markdown rows for the full hold-out and for each year, assigning native weeks by their midpoint.

For the primary temporal report, add `--primary-temporal "$BASELINE_PRODUCER_SHA256" "$COMPARISON_PRODUCER_SHA256"` to the command before `<<'PY'`. Use the independently published producer digests for the original frozen blind harmonic and linear-weather distributions, in that order. Run from the repository root with the frozen scorer TOMLs in `configs/frozen/`. Use the command without the option for geographic folds and temporal secondaries.

The option adds a `Benchmark B` column to the table. Each location's `All` row includes 6.14 × common weeks / 52, with the 2018 and 2019 differences on the next two rows. The command prints one support class below the rows, using the unrounded totals and benchmarks. A difference of `+Inf` exceeds both thresholds. An undefined difference leaves that location's positive-difference requirement unmet. [Registered support rule](../decisions.md#freeze-addendum-20-december-2026)

```sh
PYTHONPATH=python python3 -B - "$BASELINE_SCORE" "$COMPARISON_SCORE" \
    "$EVALUATION_OBSERVATIONS" <<'PY'
import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from itertools import groupby
from operator import itemgetter
from pathlib import Path
import sys
import tomllib

from verify_pilot_evaluation_score_totals import location_scores
from verify_pilot_training_keys import CSV_FIELDS

def read_run(directory):
    with (directory / "run.toml").open("rb") as stream:
        return tomllib.load(stream)

def read_masses(path):
    with open(path, encoding="utf-8", newline="") as stream:
        return {tuple(row[field] for field in CSV_FIELDS): float(row["log_mass"])
                for row in csv.DictReader(stream)}

def midpoint_year(key):
    return (date.fromisoformat(key[2]) + timedelta(days=3)).year

def report_row(period, keys, benchmark=None):
    totals = location_scores(keys, baseline, comparison)
    rows = [observations[key[1:]] for key in keys]
    stream, unit = rows[0]["source_id"], rows[0]["denominator_kind"]
    exposure = sum(int(row["denominator"]) for row in rows)
    gap = totals["comparison_minus_baseline"]
    benchmark_cell = f" {benchmark if benchmark is not None else ''} |" if primary_temporal else ""
    print(f"| {target} | {mode} | {keys[0][1]} | {stream} | {period} | {totals['weeks']} | "
          f"{exposure} | {unit} | {totals['baseline_log_mass']} | "
          f"{totals['comparison_log_mass']} | {'Undefined' if gap is None else gap} |{benchmark_cell}")
    return gap

def exceeds(gap, threshold):
    return gap is not None and float(gap) > threshold

parser = argparse.ArgumentParser()
parser.add_argument("baseline_dir", type=Path)
parser.add_argument("comparison_dir", type=Path)
parser.add_argument("observations_csv", type=Path)
parser.add_argument("--primary-temporal", nargs=2, metavar=("BASELINE_SHA256", "COMPARISON_SHA256"))
args = parser.parse_args()
primary_temporal = args.primary_temporal is not None
baseline_run, comparison_run = read_run(args.baseline_dir), read_run(args.comparison_dir)
baseline_settings = baseline_run["run_configuration"]
comparison_settings = comparison_run["run_configuration"]
for setting in ("target", "screen", "mode"):
    if baseline_settings[setting] != comparison_settings[setting]:
        sys.exit(f"Both score runs must use the same {setting}.")
target, mode = baseline_settings["target"], baseline_settings["mode"]
roles = baseline_settings["role"], comparison_settings["role"]
secondary_pair = (target == "none" and mode == "blind" and baseline_settings["screen"] == "baseline"
                  and roles[0] in ("baseline", "comparison")
                  and roles[1] in ("seasonal-profile-linear", "shared-neural"))
if roles != ("baseline", "comparison") and not secondary_pair:
    sys.exit("Pass a baseline and comparison pair or a temporal primary and secondary pair.")
if (mode == "calibrated" and
        baseline_run["calibration_run_sha256"] != comparison_run["calibration_run_sha256"]):
    sys.exit("Both calibrated scores must use the same calibration run.")

countries = (("JP-01", "JP-47"), ("hhs1", "hhs5"))
if primary_temporal:
    for role, run, pin in zip(("baseline", "comparison"), (baseline_run, comparison_run),
                              args.primary_temporal, strict=True):
        config = Path(f"configs/frozen/score-temporal-{role}.toml").read_bytes()
        if (run["run_configuration"] != tomllib.loads(config.decode("utf-8")) or
                run.get("run_configuration_sha256") != sha256(config).hexdigest() or
                run.get("prediction_run_sha256") != pin):
            sys.exit("Use the frozen blind temporal scores with the published primary producer digests.")

baseline = read_masses(args.baseline_dir / "weekly-scores.csv")
comparison = read_masses(args.comparison_dir / "weekly-scores.csv")
with open(args.observations_csv, encoding="utf-8", newline="") as stream:
    observations = {tuple(row[field] for field in CSV_FIELDS[1:]): row
                    for row in csv.DictReader(stream)}
expected = {(target, *key) for key in observations}
if not expected or baseline.keys() != comparison.keys() or baseline.keys() != expected:
    sys.exit("Both roles and the common observation file must cover the same native weeks for the target.")
location_keys = {location: list(weeks) for location, weeks in groupby(sorted(baseline), key=itemgetter(1))}
if primary_temporal and (
    location_keys.keys() != {location for country in countries for location in country} or
    any({midpoint_year(key) for key in keys} != {2018, 2019} for keys in location_keys.values())
):
    sys.exit("The primary temporal report needs all four pilot locations and both midpoint years.")

benchmarks, gaps = {}, {}
for location, keys in location_keys.items():
    if primary_temporal:
        benchmarks[location] = 6.14 * len(keys) / 52
    gaps[location] = report_row("All", keys, benchmarks.get(location))
    for year, year_keys in groupby(keys, key=midpoint_year):
        report_row(year, list(year_keys))

if primary_temporal:
    supported_countries = sum(
        all(exceeds(gaps[location], 0) for location in country) and
        any(exceeds(gaps[location], benchmarks[location]) for location in country)
        for country in countries
    )
    support = ("Not supported", "Supported in one country only", "Shared climate response supported")
    print(f"\n**{support[supported_countries]}**")
PY
```

Use the columns `Target`, `Mode`, `Location`, `Stream`, `Period`, `Common weeks`, `Total exposure`, `Exposure kind`, `Harmonics`, `Linear weather` and `Linear minus harmonics`. Exposure is site-weeks for Japan and reported PCR tests for the US. Keep the four temporal locations in the table under `none`, and show each same-country target (`JP-01`, `JP-47`, `hhs1`, `hhs5`) with separate blind and calibrated scores where eligible. Include the cross-country directions (`japan` for US-to-Japan, `us` for Japan-to-US). Give the reason for each unavailable fold or mode. Each sum stays on its own observation stream's scale. An impossible observation yields a `-Inf` score for its period. The gap is undefined when both scores are `-Inf`. [M5 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/426) · [Freeze decisions](https://github.com/will-s-hart/rsv-seasonality/issues/108)

For a temporal secondary contrast, name the actual models in the last three columns. The printed difference is the second role minus the first. Reverse that sign when reporting actual-weather linear minus seasonal-profile linear. For the common-dispersion pairs, identify the training fit that supplied the common dispersion.

### Verify the declared temporal score access order

Review the dated access evidence alongside the approved freeze settings, producer records and both per-role receipts. The [evaluation access order](pilot-freeze-packet.md#evaluation-access-order) specifies what to record. The temporal TOML declaration with `paired_receipt_sha256` belongs to the historical paired-delivery workflow. [Archived declaration format and access check](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-14_will_pilot_temporal_score_access.md)
