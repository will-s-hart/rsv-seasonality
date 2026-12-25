**Ready for review**
Replaces #636

# M7 C5 climate slopes and training weeks for all seven panels

[M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Base `main` at `9008fd0` · Continued `torkel/2026-12-25-m7-c5-slope-table-revision` from `12f55490ec89d1b3337152fa6fa150226c9e22a8`.

This revision adds the training weeks to the [C5 estimates](2026-12-25_2_torkel_codex.md#empirical-sensitivity-analysis-post-hoc). It keeps the [results change](../notes/results.md#m7-checks-behind-the-papers-claims) within C5 and leaves the M4 comparison intact, as requested in the [review of #636](https://github.com/will-s-hart/rsv-seasonality/pull/636#issuecomment-8041964633).

**What would weaken the claim?** Under [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes), a sign reversal without Okinawa weakens a claim about the direction of the humidity response. A joint 3.00-log-unit profile region containing the origin would weaken evidence for a weather response.

## Empirical sensitivity analysis (post hoc)

**Only omitting Okinawa reversed the specific humidity slope.** The two fits omitting a Japanese prefecture each retained 623 location-weeks. At fixed temperature, the slope was +0.02197 per g/kg without Hokkaido and −0.00791 without Okinawa. The country estimates also differed in sign. These results weaken the case for a consistently positive humidity response. At fixed humidity, the temperature slope was negative in all seven fits.

Each slope gives the change in log daily reproduction potential per unit increase in one predictor with the other held fixed. Each location contributes its [complete local weeks in 2013–2016](../notes/pilot/pilot-geographic-holdouts.md#proposed-folds-and-exact-support).

| Training panel | Location-weeks | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: | ---: |
| All four locations | 830 | −0.01283 | +0.01972 |
| Without Hokkaido | 623 | −0.01300 | +0.02197 |
| Without Okinawa | 623 | −0.00394 | −0.00791 |
| Without HHS Region 1 | 622 | −0.01310 | +0.02036 |
| Without HHS Region 5 | 622 | −0.01558 | +0.02270 |
| Japan only | 414 | −0.02181 | +0.02766 |
| US only | 416 | −0.00529 | −0.00233 |

The first five rows divide each [shared weight](../data/pilots/m5-blind/fits/) by the [weather standard deviation](../scripts/pilot_weather_directions.jl#L50-L57) across equally weighted training locations. For humidity this gives +0.109720 ÷ 5.563826 with all four locations and −0.032759 ÷ 4.142069 without Okinawa. The fitted weight itself changed sign. Removing a location changes the whole fit, so this comparison cannot isolate an effect in Okinawa. The last two rows quote the [country fits](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) at published precision.

The [joint profiles](../data/pilots/m7-c5-slope-profile/slope-profile.svg) cover only the full panel and the fit without Okinawa. Their 3.00-log-unit regions exclude the origin and lie on opposite sides of zero humidity slope. Dependence between weeks makes both regions too narrow. [Profile analysis #635](https://github.com/will-s-hart/rsv-seasonality/pull/635)

## Reproduction and checks

From the repository root, run the [original Julia calculation](2026-12-25_2_torkel_codex.md#reproduce-the-table) and print the training counts in the same row order. The last two targets omit the US and Japan respectively.

```sh
file=reports/2026-12-25_2_torkel_codex.md
sed -n '/^using TOML, Printf$/,/^JL$/p' "$file" | sed '$d' | julia --startup-file=no --project=. -
julia --startup-file=no --project=. - <<'JL'
using TOML
include("scripts/pilot_weather_directions.jl")
weeks(ids) = sum(id -> length(training_starts(id)), ids)
for fold in ("temporal", "hold-hokkaido", "hold-okinawa", "hold-hhs1", "hold-hhs5")
    r = TOML.parsefile("data/pilots/m5-blind/fits/$fold/linear/run.toml")
    cfg = TOML.parsefile("configs/frozen/linear-$fold.toml")
    @assert r["run_configuration"] == cfg && r["locations"] == cfg["locations"]
    println(fold, " ", weeks(r["locations"]))
end
for (panel, target) in (("Japan only", "us"), ("US only", "japan"))
    println(panel, " ", weeks(retained_locations(target)))
end
JL
```

Julia 1.13.5 reproduced all seven slope pairs and the seven calendar counts. The five pinned fits matched their frozen configurations and met their gradient tolerances. `make check`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. No empirical model was refitted or scored and no 2018–2019 outcomes were used.

**Next action.** Independent review and merge of this table are the remaining steps for C5. Please close [#636](https://github.com/will-s-hart/rsv-seasonality/pull/636) as superseded. Once the table is on `main`, Will can complete C7 and Torkel can draft the M8 response-shape section.

Run: 2026-12-25 07:23

## Publication record

Starting commit `12f55490ec89d1b3337152fa6fa150226c9e22a8`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m7-c5-slope-table-revision` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-c5-slope-table-revision?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-25_5_torkel_codex.md`
