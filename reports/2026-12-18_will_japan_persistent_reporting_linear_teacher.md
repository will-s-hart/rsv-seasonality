# Persistent Japan reporting noise with a fitted linear weather response

This synthetic positive control tests whether persistent Japan reporting noise obscures a known linear temperature–humidity response in the M4 score comparison. It repeats the persistence experiment in #468 with fitted linear weather generating the expected reports. The Japan NB2 shape matches the control in #467, which changed dispersion over time. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Harmonic persistence experiment](https://github.com/will-s-hart/rsv-seasonality/pull/468) · [Linear dispersion experiment](https://github.com/will-s-hart/rsv-seasonality/pull/467)

All ten matched draws qualified. Linear weather won 36 of 40 location comparisons with independent reporting noise and 34 of 40 with persistence. In Okinawa, persistence reversed three linear wins, lowering its win count from ten to seven. Hokkaido gained one linear win. The two US win counts held with identical observations.

| Location | Linear wins, independent / persistent | Linear wins lost / gained | Median paired gain change | Range of paired gain changes | Gains above 6.14, independent / persistent |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 7 / 8 | 0 / 1 | +0.44 | −0.79 to +5.36 | 0 / 0 |
| Okinawa | 10 / 7 | 3 / 0 | −0.73 | −7.11 to +6.17 | 4 / 4 |
| HHS Region 1 | 9 / 9 | 0 / 0 | +0.03 | −0.65 to +0.51 | 4 / 4 |
| HHS Region 5 | 10 / 10 | 0 / 0 | −0.01 | −0.37 to +0.73 | 10 / 10 |

The paired change subtracts the independent-arm gain from the persistent-arm gain within each draw. Okinawa crossed in four draws in each arm. Draws 2 and 5 crossed only with independent reporting, and draws 3 and 4 crossed only with persistence. HHS Region 5 crossed on all ten draws in both arms, so every draw crossed at some location. Hokkaido’s largest gain in either arm was +4.80, below 6.14. Reporting persistence can reverse a local ranking even when linear weather generated the expected reports.

<details>
<summary>Per-draw gains on the same 52 tuning weeks</summary>

Cells show the linear-minus-harmonics gains in log units, as independent / persistent.

| Draw | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Both arms qualify |
| ---: | ---: | ---: | ---: | ---: | --- |
| 1 | +2.25 / +3.90 | +3.67 / −3.44 | +4.21 / +4.03 | +12.88 / +12.82 | Yes |
| 2 | +4.78 / +3.99 | +6.36 / +2.35 | +4.79 / +4.60 | +19.04 / +19.16 | Yes |
| 3 | +0.73 / +1.55 | +2.05 / +8.22 | +4.22 / +4.24 | +12.56 / +12.56 | Yes |
| 4 | +1.97 / +2.41 | +2.30 / +7.38 | +11.25 / +11.76 | +17.79 / +18.52 | Yes |
| 5 | +1.22 / +0.47 | +6.83 / +1.92 | +3.71 / +3.77 | +7.67 / +7.73 | Yes |
| 6 | +0.58 / +1.01 | +2.28 / +3.44 | +17.71 / +17.06 | +9.77 / +9.41 | Yes |
| 7 | +1.12 / +1.77 | +2.10 / −0.71 | +12.37 / +12.41 | +39.78 / +39.73 | Yes |
| 8 | −1.41 / −1.99 | +12.98 / +16.72 | +5.82 / +5.68 | +9.21 / +9.28 | Yes |
| 9 | −0.31 / −1.10 | +8.36 / +13.01 | −4.06 / −3.99 | +14.47 / +14.37 | Yes |
| 10 | −0.57 / +4.80 | +0.01 / −2.61 | +15.68 / +15.73 | +10.51 / +10.49 | Yes |

</details>

## Design

Both arms use the four-location temporal linear fit from #432. Its standardized temperature and specific humidity coefficients are −0.1404 and +0.1097. The generating US PCR beta-binomial concentration is 84.0440. Both arms set Japan’s NB2 shape to 8.697809862578271, the control shape in #467 and #468, and use the same weekly expected counts with sentinel-site exposure. Demography, weather, observation exposures and complete native-week calendars come from the pinned pilot design through 2017. [Generating fit and inputs](https://github.com/will-s-hart/rsv-seasonality/pull/432)

For Japan, the independent arm draws a unit-scale Gamma variable with shape `φ = 8.697809862578271` every week. The persistent arm starts from that law and retains the previous draw with probability `0.5^k` across `k` elapsed native weeks, refreshing from the same law otherwise. A week’s count is Poisson with its expected count multiplied by the Gamma draw divided by `φ`. This gives both arms the same NB2 marginal distribution for each week and gives the persistent arm’s latent reporting multiplier a lag-one autocorrelation of 0.5. The last complete training week is two native weeks before the first complete tuning week in each prefecture, with a retention probability of 0.25. The ten preselected draws reuse #468’s master Xoshiro seed `202612184` and its row substreams. The arms share the Gamma proposal, retention coin and Poisson seed for each Japan row and the realized count for each US row. [Sampler](2026-12-18_will_japan_persistent_reporting_noise.md#model-and-sampler-check)

Each arm refits location-specific annual and semiannual harmonics and shared zero-lag linear weather on 830 complete synthetic 2013–2016 weeks. The refits use the baseline screen and fit each location’s opening susceptibility and prehistory, with a prehistory cap of 0.02 per resident per day. Each model fits a constant sentinel-offset NB2 shape shared by both Japan locations and a constant PCR beta-binomial concentration shared by both US regions. Each fit uses eight starts at seed `20261209`, with up to 1,000 L-BFGS iterations per start and the existing polishing steps. The fixed fits then score 52 complete synthetic 2017 weeks per location. Gains sum linear minus harmonics weekly log predictive masses within each location. A paired draw qualifies when all four selected maximum absolute training gradients are at most `1e-4`. A linear win requires a gain above zero. For the descriptive 6.14-log-unit benchmark, a draw crosses when at least one location exceeds 6.14. All ranks and crossings use unrounded gains. The refits score weekly marginal distributions, and the experiment measures behavior for one generating trajectory, one persistence value and ten draws. Any changes in US gains arise from refitting the joint models at the same US counts. [Provisional defaults](../notes/decisions.md#provisional-defaults-before-the-freeze) · [Original score benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

## Checks

The 30,000-draw sampler fixture passed seven assertions. At an expected count of 42, the simulated marginal means ranged from 41.69 to 41.94 and variances from 237.80 to 245.55, compared with the analytic variance of 244.81. The latent correlations over one, two and three elapsed weeks were 0.501, 0.252 and 0.129. The count correlations over one and two weeks were 0.414 and 0.208. The simulated arms share all 10,380 location, week, draw and exposure keys, and all 5,200 US rows match byte for byte. The Japan arms differ at 2,487 of 5,180 rows, including 508 of 1,040 tuning rows.

Extracting and running the generation section below reproduced both weekly CSVs and the fixture byte for byte. The Julia recovery-scenario and recovery-refit tests passed 43 and 88 assertions, respectively. The shell syntax, documentation and diff checks passed.

Each of the 40 selected gradients matched its location score record, and each fit kept all eight start records and 52 tuning weeks at every location. The highest selected gradient was `9.47e-5` for independent-arm harmonics on draw 9. Across both arms, the median and maximum objective gaps between the best two starts were 0.035 and 2.794 for harmonics and `5.54e-8` and `4.25e-7` for linear weather.

## Reproduction

Use Julia 1.12.7 and the pinned pilot-profile environment at base commit `9fb3d86777f2f018c962398fdc14e2432f404dbb`. Set absolute paths `DEMOGRAPHY_DIR` for the four daily demographic tables, `TRAINING_CSV` and `TUNING_CSV` for the separate all-location baseline 2013–2016 and 2017 exports, `REGIONAL_WEATHER` for the pinned daily regional weather, and `LINEAR_FIT` for the saved eight-start temporal linear fit from #432. Set `OUTPUT` to a fresh scratch directory. The teacher’s selected training gradient was `2.82e-7`. The fit loader checks the training, weather and demography inputs against the teacher record. The refitter checks each simulated observation’s native week and exposure against the retained design. [Fit and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Input and synthetic output digests</summary>

| Input or output | SHA-256 |
| --- | --- |
| Pilot-profile `Manifest.toml` | `ac20653977175c2b06d2b7fa648e1a40a00e496060e2a4851687b4cfad3cdad0` |
| Baseline training export | `5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae` |
| Baseline tuning export | `582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9` |
| Regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Linear fit `run.toml` | `62b47a0487a01424f3b0e05eb99fae4dfdca8c1ed6abe520361b19781ffda28d` |
| Linear fit `parameters.toml` | `9224e28d1494da122950a0fb9b546323d288bed4114ffb7a9856461c9ca19821` |
| Independent `weeks.csv` | `748838881b03fc65a2e21fecb39d0f1ae7c442185b4ea83c57bb57cebe90171d` |
| Persistent `weeks.csv` | `306213f7bd510b13ce1a51e729bacea787002bfdd34d89d6d81d06247944e756` |

Each scenario run record also gives all four daily demography digests, the sampler fixture digest and the teacher’s eight start diagnostics.

</details>

<details>
<summary>Generate, refit and summarize the paired draws</summary>

Run from the repository root. The command extracts the sampler, fixture, driver and summary from #468, selects the fitted linear teacher and permits that variant as the source for the same two-model refitter. Each process writes a run record and location scores after each draw. The summary includes convergence flags, signed gains, win counts and benchmark crossings.

```bash
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
mkdir -p "$OUTPUT"
reference=reports/2026-12-18_will_japan_persistent_reporting_noise.md
extract() {
    awk -v section="<summary>$1</summary>" '
        $0 == section { selected = 1 }
        selected && /^```[a-z]+$/ { writing = 1; next }
        writing && /^```$/ { exit }
        writing { print }' "$reference"
}

# Keep the sampler, fixture, seed and row order from the harmonic experiment.
extract generate.jl | sed \
    -e 's/harmonic-temporal.toml/linear-temporal.toml/' \
    -e 's/a746091ac8ac5f7a9638fc25c4a013cacbfde2851b7186386d4823cb96099adc/62b47a0487a01424f3b0e05eb99fae4dfdca8c1ed6abe520361b19781ffda28d/' \
    -e 's/9da07a3a05105c14a56d8f14a0789e9aba3c8bf6fa6a5deace181d374dabc3a2/9224e28d1494da122950a0fb9b546323d288bed4114ffb7a9856461c9ca19821/' \
    -e 's/shape, concentration = parameters\["japan_nb2_shape"\], /shape, concentration = 8.697809862578271, /' \
    -e 's/"source_variant" => "no_climate"/"source_variant" => "linear"/' \
    > "$OUTPUT/generate.jl"

# Permit a linear scenario source in the existing two-model refitter.
sed -e 's/include("pilot_tuning_score.jl")/include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))/' \
    -e 's/teacher_directory === nothing ? "no_climate" : "shared_neural"/teacher_directory === nothing ? "linear" : "shared_neural"/' \
    scripts/pilot_recovery_null_refit.jl > "$OUTPUT/linear_source_refit.jl"
extract refit.jl | sed 's/include(joinpath(pwd(), "scripts", "pilot_recovery_null_refit.jl"))/include("linear_source_refit.jl")/' \
    > "$OUTPUT/refit.jl"
extract aggregate.py > "$OUTPUT/aggregate.py"
cat >> "$OUTPUT/aggregate.py" <<'PY'

for location in LOCATIONS:
    pairs = [(fits['control'][0][location], fits['persistent'][0][location])
             for _, fits in qualified]
    if pairs:
        print(location, 'independent/persistent linear wins',
              sum(control > 0 for control, _ in pairs),
              sum(persistent > 0 for _, persistent in pairs),
              'lost/gained linear wins',
              sum(control > 0 >= persistent for control, persistent in pairs),
              sum(persistent > 0 >= control for control, persistent in pairs),
              'independent/persistent gains above 6.14',
              sum(control > BENCHMARK for control, _ in pairs),
              sum(persistent > BENCHMARK for _, persistent in pairs))

for model in MODELS:
    gaps = []
    for arm in ARMS:
        for replicate, _, _ in paired:
            path = ROOT / arm / 'refits' / f'replicate-{replicate}' / 'run.toml'
            with path.open('rb') as stream:
                fit = next(fit for fit in tomllib.load(stream)['fit_diagnostics']
                           if fit['variant'] == model)
            best, second = sorted(start['objective'] for start in fit['starts'])[:2]
            gaps.append(second - best)
    if gaps:
        print(model, 'median and maximum gap between best two start objectives',
              median(gaps), max(gaps))
PY

jl=("${JULIA:-julia}" --startup-file=no --threads=1 --project=environments/pilot-profile)
inputs=(--retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER")
"${jl[@]}" "$OUTPUT/generate.jl" "${inputs[@]}" "$LINEAR_FIT" "$OUTPUT"
for arm in control persistent; do
    cut -d, -f1-7 "$OUTPUT/$arm/scenario/weeks.csv" > "$OUTPUT/$arm/design.csv"
    awk -F, 'NR == 1 || $2 ~ /^hhs[15]$/' "$OUTPUT/$arm/scenario/weeks.csv" > "$OUTPUT/$arm/us.csv"
done
cmp "$OUTPUT/control/design.csv" "$OUTPUT/persistent/design.csv"
cmp "$OUTPUT/control/us.csv" "$OUTPUT/persistent/us.csv"

pids=()
for arm in control persistent; do
    "${jl[@]}" "$OUTPUT/refit.jl" "${inputs[@]}" \
        "$OUTPUT/$arm/scenario" "$OUTPUT/$arm/refits" 1 10 > "$OUTPUT/$arm/refits.log" 2>&1 &
    pids+=("$!")
done
status=0
for pid in "${pids[@]}"; do
    if ! wait "$pid"; then status=1; fi
done
python3 "$OUTPUT/aggregate.py" "$OUTPUT" | tee "$OUTPUT/summary.txt"
exit "$status"
```

</details>
