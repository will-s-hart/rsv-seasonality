# Japan NB2 dispersion with matched synthetic observations

Eight of ten synthetic draws qualified in both scenarios. Lowering Japan's NB2 shape from July 2016 increased the linear-minus-harmonic score gain in every qualified draw in both prefectures. The median paired change was +13.37 log units in Hokkaido and +9.67 in Okinawa. Linear weather won once, by 0.12 in shifted Hokkaido on draw 8. Neither scenario crossed 6.14 log units. This advances the score interpretation in the M4 proposal. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

| Japan shape | Location wins for linear | Draws above 6.14 | Largest linear gain |
| --- | ---: | ---: | ---: |
| Constant | 0 of 32 | 0 of 8 | −8.78 (HHS Region 1) |
| Lower from July 2016 | 1 of 32 | 0 of 8 | +0.12 (Hokkaido) |

The table uses the same eight draws in both rows. The largest absolute shift-minus-control score gain difference across the two US targets was 0.213 log units on those draws. The shifted draw 4 linear fit had a maximum absolute gradient of `2.76e-4`, and the constant-shape draw 7 harmonic fit reached `1.03e-4`. Each arm qualified separately on nine draws. Both flagged draws are shown below and excluded from the benchmark summary.

## Change in the linear gain by draw

Positive values indicate that lowering Japan's shape increased linear weather's score relative to harmonics. Each cell subtracts the constant-shape gain from the shifted gain at the same location and draw.

| Draw | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Both arms qualify |
| ---: | ---: | ---: | ---: | ---: | --- |
| 1 | +12.46 | +9.72 | -0.19 | -0.03 | Yes |
| 2 | +12.46 | +6.11 | +0.03 | +0.13 | Yes |
| 3 | +11.86 | +9.63 | -0.21 | -0.20 | Yes |
| 4 | +13.23 | +7.52 | -0.06 | -0.01 | No |
| 5 | +13.37 | +8.17 | +0.10 | +0.16 | Yes |
| 6 | +13.82 | +11.90 | -0.04 | +0.03 | Yes |
| 7 | +12.36 | +8.89 | -0.27 | -0.23 | No |
| 8 | +16.17 | +15.01 | -0.05 | +0.00 | Yes |
| 9 | +15.42 | +8.89 | -0.14 | -0.20 | Yes |
| 10 | +13.38 | +12.33 | -0.11 | -0.06 | Yes |

## Design and checks

The generator uses the four-location 24-start harmonic fit from #432. For Japan native weeks starting on or after 1 July 2016, the shift lowers NB2 shape from `8.697809862578271` to `3.7188401909273883` at the same expected report count. The control uses the higher shape throughout. The shift covers 25 training weeks and 52 tuning weeks per prefecture. Both arms use the same fitted trajectories, sentinel offsets, PCR distributions and exposures. [Generating fit](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Earlier dispersion sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/457)

Each arm starts from a master Xoshiro with seed `202612182`. Each replicate-week gets its own Xoshiro initialized from the corresponding 64-bit master draw. Both arms therefore use the same random numbers for each untouched observation law, regardless of how many numbers an NB2 draw consumes at a changed shape. All 5,200 US and 3,640 pre-shift Japan rows match byte for byte. The 1,540 treated Japan rows have the same keys and exposures, with 1,345 changed counts. Eight direct Julia assertions confirmed the old and new shape draws and the shared untreated draws across two fixture replicates.

Each arm refits both models with time-constant dispersion, eight starts at optimizer seed `20261209`, zero weather lag and an opening cap of 0.02. The gain is the linear model's weekly log predictive mass minus the harmonic model's, summed over 52 common complete 2017-equivalent weeks per location. A paired draw qualifies when all four model fits across the two arms have maximum absolute gradient at most `1e-4`. The crossing count uses the largest location gain within each draw. Any US gain differences arise through refitting the joint models, since the US observations are identical.

The existing synthetic observation and recovery refit suites passed 106 and 88 assertions, respectively. Documentation, diff and shell syntax checks also passed.

The comparison uses one harmonic generating fit, one shift size and one shift date. The result informs interpretation of the descriptive benchmark from the earlier nulls. [Original benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

## Reproduction

Use Julia 1.12.6 with the pinned profile environment, the separate 2013–2016 training and 2017 tuning exports, and the temporal 24-start harmonic fit from #432. Set absolute paths `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV`, `REGIONAL_WEATHER` and `HARMONIC_FIT` for those inputs. Set `SOURCE` and `OUTPUT` to new scratch directories whose parents exist. [Fit and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Original sampler setup](https://github.com/will-s-hart/rsv-seasonality/blob/724e4f026c8bd54da1c173899d13967f29a817b4/reports/2026-12-17_will_japan_nb2_dispersion_null.md#reproduction)

<details>
<summary>Generate, check and refit the matched arms</summary>

```sh
set -euo pipefail
git fetch origin 009f2d588bfb88c8ba09f04e9393b699dc76137f 724e4f026c8bd54da1c173899d13967f29a817b4
git worktree add --detach "$SOURCE" 009f2d588bfb88c8ba09f04e9393b699dc76137f
cd "$SOURCE"
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
git show 724e4f026c8bd54da1c173899d13967f29a817b4:reports/2026-12-17_will_japan_nb2_dispersion_null.md |
  awk '/^```sh$/ { body = 1; next } body { print } body && /^PY$/ { exit }' |
  bash

python3 - <<'PY'
from pathlib import Path

observations = Path("scripts/scratch_nb2_observations.jl")
source = observations.read_text()
old = "observation = draw_observation(rng, exposure, model)"
new = "observation = draw_observation(Xoshiro(rand(rng, UInt64)), exposure, model)"
assert source.count(old) == 1
observations.write_text(source.replace(old, new))

scenarios = Path("scripts/scratch_nb2_scenarios.jl")
source = scenarios.read_text()
old = '    pcr_concentration !== nothing && (run["pcr_concentration"] = pcr_concentration)'
assert source.count(old) == 1
scenarios.write_text(source.replace(old, old + '\n    run["rng_pairing"] = "ordered per-replicate row substreams from seeded Xoshiro"'))
PY


for arm in control shift; do
  scenario=fitted
  if [ "$arm" = shift ]; then scenario=japan_nb2_dispersion_shift; fi
  mkdir -p "$OUTPUT/$arm/refits"
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/scratch_nb2_scenarios.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$HARMONIC_FIT" "$OUTPUT/$arm/scenario" "$scenario" 202612182 10
  cut -d, -f1-7 "$OUTPUT/$arm/scenario/weeks.csv" > "$OUTPUT/$arm/design.csv"
  awk -F, 'NR == 1 || $2 ~ /^hhs[15]$/ || $3 < "2016-07-01"' \
    "$OUTPUT/$arm/scenario/weeks.csv" > "$OUTPUT/$arm/untreated.csv"
done
cmp "$OUTPUT/control/design.csv" "$OUTPUT/shift/design.csv"
cmp "$OUTPUT/control/untreated.csv" "$OUTPUT/shift/untreated.csv"

for arm in control shift; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile - \
    --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
    "$REGIONAL_WEATHER" "$OUTPUT/$arm/scenario" "$OUTPUT/$arm/refits" <<'JULIA'
include(joinpath(pwd(), "scripts", "scratch_nb2_null_refit.jl"))
BLAS.set_num_threads(1)
observations, args = fit_observation_args(ARGS; tuning=true)
weather, scenario, refits = args
for draw in 1:10
    run_null_refit(observations, weather, scenario, joinpath(refits, "replicate-$draw"), draw:draw)
end
JULIA
done
```

</details>

The two scenario run records pin the generator, design, substream method, seed and synthetic weekly table. Each refit writes the location scores and optimizer settings with all seeded objectives and gradients. For each arm, use the role-specific log scores in `refits/replicate-N/locations.csv` to compute the linear-minus-harmonics gain. Subtract the control arm's gain from the shift arm's gain for each draw and location. The following prints those gains, differences and whether both arms qualify at a gradient cutoff of `1e-4`.

```sh
python3 - "$OUTPUT" <<'PY'
import csv
from pathlib import Path
import sys

root = Path(sys.argv[1])
locations = ("JP-01", "JP-47", "hhs1", "hhs5")
for draw in range(1, 11):
    arms = []
    for arm in ("control", "shift"):
        path = root / arm / "refits" / f"replicate-{draw}" / "locations.csv"
        with path.open(newline="") as source:
            rows = list(csv.DictReader(source))
        assert len(rows) == 8 and all(row["tuning_weeks"] == "52" for row in rows)
        by_key = {(row["location_id"], row["variant"]): float(row["tuning_log_score"])
                  for row in rows}
        gains = [by_key[loc, "linear"] - by_key[loc, "no_climate"] for loc in locations]
        arms.append((gains, max(float(row["training_gradient_maximum"]) for row in rows)))
    (control, control_gradient), (shift, shift_gradient) = arms
    for location, c, s in zip(locations, control, shift, strict=True):
        print(draw, location, f"{c:+.5f}", f"{s:+.5f}", f"{s-c:+.5f}",
              max(control_gradient, shift_gradient) <= 1e-4)
PY
```

Run: 2026-12-18 07:00
