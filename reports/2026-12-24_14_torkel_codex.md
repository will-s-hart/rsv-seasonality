**Ready for review**

# M7 C5 slope table for the full panel, four omissions and each country

[M7 #626](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Item 5, slope table only · Base `main` at `fdce50bb3d748891cd3a797bf10d980d5c959c7d`.

**What would weaken the claim?** Under [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes), a change of sign when Okinawa is omitted weakens any claim about the direction of the humidity response. A 3.00-log-unit profile region containing both slopes at zero would weaken the case for a weather response. [Will’s separate profile analysis in #635](https://github.com/will-s-hart/rsv-seasonality/pull/635) addresses that question.

## Empirical sensitivity analysis (post hoc)

**Okinawa was the only location whose omission reversed the humidity slope.** The estimate fell from +0.01972 to −0.00791 per g/kg. The country estimates also had opposite signs. These results weaken the case for a consistently positive humidity response. The temperature estimate stayed negative in all seven fits and was closest to zero without Okinawa.

Each entry is the change in log daily reproduction potential for a one-unit increase in one weather variable with the other held fixed. Each row uses one pair of slopes shared across the locations retained for training in 2013–2016.

| Training panel | Temperature (per °C) | Specific humidity (per g/kg) |
| --- | ---: | ---: |
| All four locations | −0.01283 | +0.01972 |
| Without Hokkaido | −0.01300 | +0.02197 |
| Without Okinawa | −0.00394 | −0.00791 |
| Without HHS Region 1 | −0.01310 | +0.02036 |
| Without HHS Region 5 | −0.01558 | +0.02270 |
| Japan only | −0.02181 | +0.02766 |
| US only | −0.00529 | −0.00233 |

For the first five rows I divided each [pinned linear weight](../data/pilots/m5-blind/fits/) by that fold’s training weather standard deviation. Centring changes the intercept alone. The last two rows use the [country pooling report](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) at its published precision. Its full-panel pair agrees to five decimal places. The country-only parameter files are uncommitted, so those two rows cannot be recovered here at higher precision.

## Reproduce the table

Run at the repository root with Julia 1.13.5. The command prints the retained locations for each fold and extracts the country estimates from the report.

```sh
julia --startup-file=no --project=. - <<'JL'
using TOML, Printf
for fold in ("temporal", "hold-hokkaido", "hold-okinawa", "hold-hhs1", "hold-hhs5")
    dir = joinpath("data", "pilots", "m5-blind", "fits", fold, "linear")
    fit = TOML.parsefile(joinpath(dir, "run.toml"))
    pars = TOML.parsefile(joinpath(dir, "parameters.toml"))
    @assert fit["training_only"] && fit["training_bounds"] == ["2013-01-01", "2016-12-31"]
    @assert fit["variant"] == "linear" && fit["lag_days"] == 0 && fit["screen"] == "baseline"
    @assert fit["selected_fit"]["converged"]
    t, q = pars["weights"] ./ fit["weather_sd"]
    @printf("%-15s %+.5f %+.5f  %s\n", fold, t, q, join(fit["locations"], ", "))
end
JL
grep -o 'In raw units, .* for the US\.' reports/2026-12-19_will_country_linear_pooling.md
```

**Checks and limits.** I matched all seven rows to the command output and checked the [weather variable order and scaling](../scripts/pilot_weather_directions.jl#L34-L54). The five pinned fits passed their recorded convergence checks. I used no 2018–2019 outcomes and ran no refits or scoring. `make check`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy.

**Next action.** Review the table and [M7 summary](../notes/results.md#m7-checks-behind-the-papers-claims) for #626. No blocker remains for the table. The response-shape section awaits both parts of C5 and the [manuscript outline](https://github.com/will-s-hart/rsv-seasonality/pull/630).

Run: 2026-12-24 17:00

## Publication record

Starting commit `fdce50bb3d748891cd3a797bf10d980d5c959c7d`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m7-c5-slope-table` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m7-c5-slope-table?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-24_14_torkel_codex.md`
