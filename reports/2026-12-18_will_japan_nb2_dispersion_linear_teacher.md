# Japan reporting dispersion with a fitted linear weather response

Synthetic. Lowering Japan’s NB2 shape from July 2016 reduced the linear-weather wins from 32 to 26 of 36 matched location–draw comparisons when a fitted linear response generated the counts. Five reversals were in Okinawa and one was in Hokkaido. Linear weather led in both US regions in all nine qualified paired draws. The same seven of nine draws crossed the descriptive 6.14-log-unit benchmark somewhere in each arm. This advances the score-interpretation item of the M4 freeze proposal. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

Gains are linear minus harmonics on 52 complete 2017-equivalent native weeks. The median paired change subtracts the control gain from the shifted gain within each draw before taking the median. Rankings and benchmark crossings use the unrounded totals.

| Location | Control linear wins | Shifted linear wins | Median control gain | Median shifted gain | Median paired change |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 5 of 9 | 4 of 9 | +0.19 | -0.84 | -0.45 |
| Okinawa | 9 of 9 | 4 of 9 | +1.91 | -0.17 | -1.03 |
| HHS Region 1 | 9 of 9 | 9 of 9 | +5.42 | +5.38 | +0.01 |
| HHS Region 5 | 9 of 9 | 9 of 9 | +8.10 | +8.13 | +0.01 |

All ten draws completed. The shifted harmonic fit in draw 10 reached a maximum absolute gradient of `1.56e-4`, above the `1e-4` cutoff. The paired summaries use the other nine draws. Okinawa’s linear gain fell in all nine qualified draws. At least one US region crossed 6.14 in six draws, and Okinawa crossed in two draws, one of which also crossed in the US. Hokkaido’s gain was below 6.14 in both arms on all nine.

<details>
<summary>Per-draw control and shifted gains</summary>

| Draw | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Both arms qualify |
| ---: | ---: | ---: | ---: | ---: | --- |
| 1 | +1.21 / +0.92 | +3.05 / +1.41 | +3.23 / +3.25 | +7.06 / +7.05 | Yes |
| 2 | -1.17 / -1.62 | +11.45 / +10.49 | +12.22 / +12.20 | +16.94 / +16.89 | Yes |
| 3 | -1.95 / -2.43 | +0.79 / -0.17 | +4.00 / +4.01 | +5.58 / +5.59 | Yes |
| 4 | +0.46 / +1.01 | +1.91 / -0.45 | +3.68 / +3.62 | +9.45 / +9.46 | Yes |
| 5 | -0.23 / -0.84 | +0.31 / -2.76 | +16.88 / +16.77 | +14.44 / +14.34 | Yes |
| 6 | -0.26 / -2.21 | +6.14 / +6.11 | +11.51 / +11.52 | +8.10 / +8.13 | Yes |
| 7 | +0.19 / -1.10 | +0.31 / -1.46 | +12.07 / +12.10 | +15.45 / +15.49 | Yes |
| 8 | +3.86 / +4.68 | +10.63 / +9.60 | +5.42 / +5.38 | +5.83 / +5.85 | Yes |
| 9 | +3.85 / +4.07 | +0.27 / -0.60 | +2.65 / +2.71 | +4.74 / +4.80 | Yes |
| 10 | +0.89 / +1.86 | +0.47 / -1.27 | +13.24 / +13.30 | +13.60 / +13.66 | No |

</details>

## Design and checks

Both arms use the [configured four-location linear fit](https://github.com/will-s-hart/rsv-seasonality/pull/432) as the generating response. Its standardized temperature and specific humidity coefficients are −0.1404 and +0.1097, and its US PCR beta-binomial concentration is 84.0440. The control uses Japan NB2 shape 8.6978. The shifted arm uses the same shape before July 2016 and 3.7188 from native weeks starting on or after 1 July 2016. Both arms use the same climate response, expected reports, exposures and pilot demography. The fitted harmonic and fitted linear experiments use the same shift size and date and separate simulation seeds. [Matched harmonic experiment](https://github.com/will-s-hart/rsv-seasonality/pull/462)

The master Xoshiro seed is `202612183`. Each replicate-week uses an independent substream initialized from the corresponding master draw. Both arms match on all 10,380 week and exposure keys, including 5,200 US and 3,640 pre-shift Japan rows with identical counts. There were 1,435 changed counts among the 1,540 treated Japan rows. The change affects 25 training and 52 tuning weeks per prefecture per draw. Eight direct synthetic assertions checked the same pre-shift Japan and US counts and both post-shift shape draws against the exact substreams.

Each refit uses one time-constant NB2 shape, one time-constant US PCR concentration, zero weather lag and a 0.02 opening prehistory cap. Each role uses eight starts seeded at `20261209`. A draw qualifies for the paired comparison when both models in both arms have maximum absolute training gradients at most `1e-4`. The score is the linear-minus-harmonic log predictive mass summed over the same 52 complete native weeks at each location. A positive gain is a linear win. The 6.14-log-unit benchmark is descriptive and comes from the earlier harmonic nulls. It measures a different quantity from the fraction of correctly ranked fitted-linear draws. [Original null benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

The gradient checks matched all 40 selected fit values to the location tables and confirmed eight start records per fit. The shell syntax check, documentation check and diff check passed. The study covers one fitted linear weather response, one shift date and one decrease in NB2 shape. The Japan shift can also change US score gains through re-estimation of the joint fit, even when US counts match exactly.

## Reproduction

Run at [the #462 head](https://github.com/will-s-hart/rsv-seasonality/commit/192b1fa7fea57d79abf246defb600eb1e672ca9f) in a scratch worktree with Julia 1.12.6 and the pinned pilot-profile environment. Set `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV`, `REGIONAL_WEATHER` and `LINEAR_FIT` as absolute paths. Use the separate 2013–2016 training and 2017 tuning baseline exports and the configured temporal linear fit from [#432](https://github.com/will-s-hart/rsv-seasonality/pull/432). The saved generating run and parameter SHA-256 values are `62b47a0487a01424f3b0e05eb99fae4dfdca8c1ed6abe520361b19781ffda28d` and `9224e28d1494da122950a0fb9b546323d288bed4114ffb7a9856461c9ca19821`. Set `OUTPUT` to a fresh scratch directory. The synthetic weekly SHA-256 values are `2e0d6a4e85100ffe727126d1452f8c3c268807492f86fe7ea3c0bfe30ec1f585` for the control and `b04b09b5c0a4b5a230d650afbe9a56ef634f4c7dd6ecd780058e09381f1e2a4b` for the shift.

<details>
<summary>Generate and refit the paired arms</summary>

Use the preceding paths as environment variables. The setup reuses #462's scratch sampler and refitter, accepts the linear teacher and substitutes the shared Japan shape anchors. It leaves each completed arm and draw in its own run directory.

```sh
set -euo pipefail
git fetch origin 724e4f026c8bd54da1c173899d13967f29a817b4
git show 724e4f026c8bd54da1c173899d13967f29a817b4:reports/2026-12-17_will_japan_nb2_dispersion_null.md |
  awk '/^```sh$/ { body = 1; next } body { print } body && /^PY$/ { exit }' |
  bash

python3 - <<'PY'
from pathlib import Path


def adapt(name, changes):
    path = Path(f"scripts/scratch_nb2_{name}.jl")
    source = path.read_text()
    for old, new in changes:
        assert source.count(old) == 1, old
        source = source.replace(old, new)
    path.write_text(source)


adapt("observations", [
    ("draw_observation(rng, exposure, model)",
     "draw_observation(Xoshiro(rand(rng, UInt64)), exposure, model)"),
])
adapt("scenarios", [
    ('japan_dispersion_shift === nothing || fit_record["variant"] == "no_climate" ||',
     'fit_record["variant"] == "linear" ||'),
    ("the Japan dispersion shift requires a no-climate generating fit",
     "both Japan dispersion arms require a fitted linear generating response"),
    ('japan_shape = get(parameters, "japan_nb2_shape", nothing)',
     'japan_shape = 8.697809862578271'),
    ('    if configuration === nothing\n        run["run_configuration"]',
     '    run["rng_pairing"] = "ordered per-replicate row substreams from seeded Xoshiro"\n'
     '    if configuration === nothing\n        run["run_configuration"]'),
])
adapt("null_refit", [
    ('labels = teacher_variant == "no_climate" ?', 'labels = teacher_variant == "linear" ?'),
    ('teacher_variant = teacher_directory === nothing ? "no_climate" : "shared_neural"',
     'teacher_variant = teacher_directory === nothing ? "linear" : "shared_neural"'),
])
PY

export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02

for arm in control shift; do
  scenario=fitted
  if [ "$arm" = shift ]; then scenario=japan_nb2_dispersion_shift; fi
  mkdir -p "$OUTPUT/$arm/refits"
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/scratch_nb2_scenarios.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$LINEAR_FIT" "$OUTPUT/$arm/scenario" "$scenario" 202612183 10
  cut -d, -f1-7 "$OUTPUT/$arm/scenario/weeks.csv" > "$OUTPUT/$arm/design.csv"
  awk -F, 'NR == 1 || $2 ~ /^hhs[15]$/ || $3 < "2016-07-01"' \
    "$OUTPUT/$arm/scenario/weeks.csv" > "$OUTPUT/$arm/untreated.csv"
done
cmp "$OUTPUT/control/design.csv" "$OUTPUT/shift/design.csv"
cmp "$OUTPUT/control/untreated.csv" "$OUTPUT/shift/untreated.csv"
```

Run the following in the same scratch worktree. Set `FIRST_DRAW` and `LAST_DRAW` to run a distinct batch.

```sh
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
julia --startup-file=no --threads=2 --project=environments/pilot-profile - \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
  "$REGIONAL_WEATHER" "$OUTPUT" "${FIRST_DRAW:-1}" "${LAST_DRAW:-10}" <<'JULIA'
include(joinpath(pwd(), "scripts", "scratch_nb2_null_refit.jl"))
BLAS.set_num_threads(1)
observations, args = fit_observation_args(ARGS; tuning=true)
weather, output, first_draw, last_draw = args
for draw in parse(Int, first_draw):parse(Int, last_draw), arm in ("control", "shift")
    println("$arm draw $draw")
    run_null_refit(observations, weather, joinpath(output, arm, "scenario"),
                   joinpath(output, arm, "refits", "replicate-$draw"), draw:draw)
end
JULIA
```

Both scenario records pin the generating fit, the ordered substream scheme and the design. Each arm-and-draw record pins the synthetic input and reports all eight start diagnostics per model.

</details>

<details>
<summary>Summarize completed paired draws</summary>

```sh
python3 - "$OUTPUT" <<'PY'
from pathlib import Path
from statistics import median
import csv
import sys
import tomllib

root = Path(sys.argv[1])
locations = ("JP-01", "JP-47", "hhs1", "hhs5")
arms = ("control", "shift")
qualified = []
for draw in range(1, 11):
    directories = [root / arm / "refits" / f"replicate-{draw}" for arm in arms]
    if not all((directory / "run.toml").is_file() for directory in directories):
        continue
    gains, gradients = [], []
    for directory in directories:
        record = tomllib.loads((directory / "run.toml").read_text())
        gradients.extend(fit["gradient_maximum"] for fit in record["fit_diagnostics"])
        with (directory / "locations.csv").open(newline="") as stream:
            rows = list(csv.DictReader(stream))
        assert len(rows) == 8 and all(row["tuning_weeks"] == "52" for row in rows)
        scores = {(row["location_id"], row["variant"]): float(row["tuning_log_score"])
                  for row in rows}
        gains.append([scores[loc, "linear"] - scores[loc, "no_climate"] for loc in locations])
    passing = max(gradients) <= 1e-4
    print(draw, *gains, passing, gradients)
    if passing:
        qualified.append(gains)
for arm, index in zip(arms, (0, 1), strict=True):
    gains = [row[index] for row in qualified]
    print(arm, sum(value > 0 for row in gains for value in row),
          sum(max(row) > 6.14 for row in gains))
for i, loc in enumerate(locations):
    control = [c[i] for c, _ in qualified]
    shift = [s[i] for _, s in qualified]
    if control:
        print(loc, sum(x > 0 for x in control), sum(x > 0 for x in shift),
              median(control), median(shift), median(s-c for c, s in zip(control, shift, strict=True)))
PY
```

</details>

Run: 2026-12-18 10:00
