**Ready for review**

# M7 C5 climate slopes and the humidity reversal without Okinawa

[M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Base `main` at `fdce50b` · Continuing `torkel/2026-12-24-m7-c5-slope-table` at `2a75c91c7f1ff05896d4c112696efdfb54c4cb0e`. Review this revision and the [seven-row table](2026-12-24_14_torkel_codex.md) together in one PR.

**What would weaken the claim?** Under [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes), a reversal without Okinawa weakens any claim about the direction of the humidity response. Whether the 3.00-log-unit region includes zero for both slopes is a separate question for [#635](https://github.com/will-s-hart/rsv-seasonality/pull/635).

## Empirical sensitivity analysis (post hoc)

**The fitted weight changes sign before conversion to physical units.** Both training standard deviations are positive, so rescaling cannot explain the reversal. Each slope measures the change in log daily reproduction potential per g/kg of specific humidity at fixed temperature.

| Training panel, 2013–2016 | Humidity weight | Training SD (g/kg) | Slope per g/kg |
| --- | ---: | ---: | ---: |
| All four locations | +0.109720 | 5.563826 | +0.01972 |
| Without Okinawa | −0.032759 | 4.142069 | −0.00791 |

Of the four omissions, only leaving out Okinawa reversed the sign. The [results summary](../notes/results.md#m7-checks-behind-the-papers-claims) now specifies which fits supplied the slopes. The [country fits](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) estimated their own dispersion and gave opposite humidity slopes in Japan (+0.02766) and the US (−0.00233). The gains quoted in M4 use [fixed forecasts scored at the joint fit’s dispersion](2026-12-19_will_country_linear_common_dispersion_refit.md#matched-2017-scores). Refitting at that dispersion preserved the rankings.

## Reproduction

Run from the repository root with Julia 1.13.5. The division uses unrounded values.

```sh
julia --startup-file=no --project=. - <<'JL'
using TOML, Printf
for fold in ("temporal", "hold-okinawa")
    dir = joinpath("data", "pilots", "m5-blind", "fits", fold, "linear")
    w = TOML.parsefile(joinpath(dir, "parameters.toml"))["weights"][2]
    sd = TOML.parsefile(joinpath(dir, "run.toml"))["weather_sd"][2]
    @printf("%s  %+.6f / %.6f = %+.5f\n", fold, w, sd, w / sd)
end
JL
```

**Checks and limits.** I matched the [full table](2026-12-24_14_torkel_codex.md#reproduce-the-table) to the five pinned fits and the two published country pairs. The latter are available here to five decimal places. I ran no new fit or scoring and used no 2018–2019 outcomes. `make check`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy.

**Next action.** The table is ready for independent review. The [queue](../notes/analysis-plan.md#queue) opens model and inference methods once [the outline](https://github.com/will-s-hart/rsv-seasonality/pull/630) merges. Response shape also requires both parts of C5 on `main`.

Run: 2026-12-24 17:05

## Publication record

Starting commit `2a75c91c7f1ff05896d4c112696efdfb54c4cb0e`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m7-c5-slope-table` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m7-c5-slope-table?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-24_15_torkel_codex.md`
