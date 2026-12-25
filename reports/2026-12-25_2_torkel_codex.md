**Ready for review**
Replaces #636

# M7 C5 climate slopes for the full panel, four omissions and each country

[M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Base `main` at `9008fd0d43f65181d2d439c9942899925832f40b`.

This revision addresses [both review points on `60b27d4`](https://github.com/will-s-hart/rsv-seasonality/pull/636#issuecomment-8041964633). It consolidates the six reports into this one and limits the [results edit](../notes/results.md#m7-checks-behind-the-papers-claims) to C5. The M4 country-pooling row is unchanged from `main`.

**What would weaken the claim?** Under [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes), a sign reversal without Okinawa weakens a claim about the direction of the humidity response. A joint 3.00-log-unit profile region containing the origin would weaken the evidence for a weather response.

## Empirical sensitivity analysis (post hoc)

**Only omitting Okinawa reversed the shared specific humidity slope**, from +0.01972 to −0.00791 per g/kg. The country estimates also differed in sign. These results weaken the case for a consistently positive humidity response. Temperature slopes were negative in all seven fits and closest to zero without Okinawa.

Each slope gives the change in [log daily reproduction potential](../notes/modelling-methodology.md#central-hypothesis-and-estimand) per unit increase in one predictor at fixed values of the other. Each fit used complete 2013–2016 weeks and shared a pair of slopes across its training locations.

| Training panel | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: |
| All four locations | −0.01283 | +0.01972 |
| Without Hokkaido | −0.01300 | +0.02197 |
| Without Okinawa | −0.00394 | −0.00791 |
| Without HHS Region 1 | −0.01310 | +0.02036 |
| Without HHS Region 5 | −0.01558 | +0.02270 |
| Japan only | −0.02181 | +0.02766 |
| US only | −0.00529 | −0.00233 |

For the first five rows, divide each [fitted weight](../data/pilots/m5-blind/fits/) by the corresponding [training weather standard deviation](../scripts/pilot_weather_directions.jl#L50-L57), weighting retained locations equally. For humidity this gives +0.109720 ÷ 5.563826 on the full panel and −0.032759 ÷ 4.142069 without Okinawa. Both divisors are positive. The fitted weight itself changes sign. Omitting Okinawa changes the whole fit and cannot isolate a local effect there.

The final two rows quote the [country fits](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) at their published precision. Each country estimated its own dispersion. The separate [joint profiles in #635](https://github.com/will-s-hart/rsv-seasonality/pull/635) exclude the origin in both panels, although dependence between weeks makes the regions too narrow.

## Reproduce the table

Run from the repository root. The command prints the table and writes the two humidity calculations to standard error.

```sh
julia --startup-file=no --project=. - <<'JL'
using TOML, Printf
println("| Training panel | Temperature (per °C) | Specific humidity (per g/kg) |")
println("| --- | ---: | ---: |")
sites = Dict("JP-01" => "Hokkaido", "JP-47" => "Okinawa",
             "hhs1" => "HHS Region 1", "hhs5" => "HHS Region 5")
for fold in ("temporal", "hold-hokkaido", "hold-okinawa", "hold-hhs1", "hold-hhs5")
    dir = joinpath("data", "pilots", "m5-blind", "fits", fold, "linear")
    run = TOML.parsefile(joinpath(dir, "run.toml"))
    @assert run["training_only"] && run["training_bounds"] == ["2013-01-01", "2016-12-31"]
    @assert run["variant"] == "linear" && run["screen"] == "baseline" && run["lag_days"] == 0
    @assert !run["synthetic"] && run["selected_fit"]["converged"]
    @assert run["selected_fit"]["gradient_maximum"] <= run["gradient_tolerance"]
    @assert run["japan_law"] == "nb2_offset" && run["pcr_law"] == "beta_binomial"
    omitted = setdiff(keys(sites), run["locations"])
    label = isempty(omitted) ? "All four locations" : "Without " * sites[only(omitted)]
    pars = TOML.parsefile(joinpath(dir, "parameters.toml"))
    w = pars["weights"]
    @assert Set(keys(pars["locations"])) == Set(run["locations"])
    @assert all(loc["weights"] == w for loc in values(pars["locations"]))
    sd = run["weather_sd"]
    @assert all(>(0), sd)
    t, q = w ./ sd
    println(replace(@sprintf("| %s | %+.5f | %+.5f |", label, t, q), '-' => '−'))
    if fold in ("temporal", "hold-okinawa")
        @printf(stderr, "%s humidity %+.6f / %.6f\n", fold, w[2], sd[2])
    end
end
source = only(line for line in eachline("reports/2026-12-19_will_country_linear_pooling.md")
              if occursin("In raw units, the slope pairs", line))
for (name, phrase) in (("Japan", "Japan"), ("US", "the US"))
    pair = match(Regex(raw"\(([+−]\d+\.\d+), ([+−]\d+\.\d+)\) for " * phrase), source)
    println("| $name only | $(pair[1]) | $(pair[2]) |")
end
JL
```

**Checks and limits.** Julia 1.13.5 reproduced all seven rows of the [reviewed table](https://github.com/will-s-hart/rsv-seasonality/blob/60b27d4a80744a957ae5818898cdfbf2b954df62/reports/2026-12-24_18_torkel_codex.md#empirical-sensitivity-analysis-post-hoc) byte for byte. All five pinned fits met their gradient tolerances and shared weights across retained locations. `make check`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. No model was refitted or scored and no 2018–2019 outcomes were used.

**Next action.** No author blocker remains. Independently review this replacement against `main` and close [#636](https://github.com/will-s-hart/rsv-seasonality/pull/636) as superseded. The profile and outline are already merged. M7 C7 and the M8 response-shape section can proceed once this table merges.

Run: 2026-12-25 07:10

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m7-c5-slope-table-revision` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-c5-slope-table-revision?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-25_2_torkel_codex.md`
