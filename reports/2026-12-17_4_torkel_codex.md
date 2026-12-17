**Ready for review**

# Test what one reporting multiplier can repair in cross-country transfer

**In simulation, a reporting multiplier could not remove the seasonal error caused by transferring a different transmission intercept.** With the true shared linear response and exact donor parameters, equal weighting left 0.307 log units of error in the north-eastern US example and 0.004 in the Midwest. The two targets had different baseline transmission levels.

[M4 #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · Evidence for the cross-country eligibility decision in the freeze proposal · Base `main` at `3a87bf0d8ae8b3ed62ff678be2222985c7adb06c`. This [Julia experiment](../scripts/synthetic_country_transfer.jl) tests the [donor rule](../notes/modelling-methodology.md#proposed-target-transmission-intercept-and-opening-state) before specifying target observation laws. It stops at synthetic recovery through 2017. The [approved configurations](../configs/frozen/) and eligibility are unchanged.

## Synthetic results

The table gives the median **smallest possible root mean square error** in log weekly delayed infections over 52 complete 2017 weeks. Lower is better. For each location and draw I subtracted the mean log prediction error over those weeks. This is equivalent to choosing the best constant multiplier with perfect knowledge of the target trajectory. With common exposures it measures error in Japan’s log expected counts or US log positivity odds. It is a lower bound on that error for any constant multiplier, including one estimated on 2013–2016. The pilot’s predictive log score is a separate measure.

All columns use equal donor weights. “Known” uses the generating climate response and true donor parameters on every draw. The three fitted models use only draws where all three passed the gradient check in that direction.

| Shared truth | Synthetic target | Paired draws | Known | Harmonic | Linear | Neural |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Linear | Northern Japan | 10/10 | 0.163 | 0.307 | 0.188 | 0.418 |
| Linear | Southern Japan | 10/10 | 0.223 | 1.562 | 0.235 | 0.503 |
| Linear | North-eastern US | 8/10 | 0.307 | 1.365 | 0.313 | 0.259 |
| Linear | Midwestern US | 8/10 | 0.004 | 1.031 | 0.025 | 0.270 |
| Neural | Northern Japan | 9/10 | 0.163 | 0.702 | 1.111 | 0.797 |
| Neural | Southern Japan | 9/10 | 0.323 | 3.271 | 1.199 | 1.359 |
| Neural | North-eastern US | 7/10 | 0.282 | 3.039 | 0.891 | 0.349 |
| Neural | Midwestern US | 7/10 | 0.004 | 2.542 | 0.928 | 0.258 |

The Japanese examples have baseline reproduction potentials of 1.85 and 1.75. Their geometric mean, 1.7993, nearly matches the Midwest’s 1.80. The north-east has 1.85, exactly matching the northern Japanese donor. The generating opening fractions are identical, so only the intercept differs in the known-parameter comparison. It changes the timing of susceptible depletion as well as the level.

**The donor choice still mattered after fitting.** Under linear truth, the fitted linear model’s median error in the north-east fell from 0.313 to 0.022 using northern Japan alone. In the Midwest equal weighting beat both single donors on all eight paired draws (0.025 versus 0.275 and 0.257). Setting the level using the exact 2013–2016 target trajectory instead gave equal-weight errors of 0.364 and 0.031 respectively.

Under neural truth, the neural fit had the lowest median error of the three fits at both US targets and neither Japanese target. These small synthetic comparisons cannot rank the models for the real pilot.

## What to carry into M4

Keep both country directions pending as [agreed](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502). If Will and Torkel specify target reporting and dispersion rules, show the two single donors alongside the equal-weight comparison. A poor calibrated transfer can reflect an error in baseline transmission even when both countries share the same weather response. Will and Torkel still need to decide whether the Japan-only harmonic fit meets the gradient requirement for transfer.

<details>
<summary>Design, checks and reproduction</summary>

I reused the [illustrative climates, populations and local intercepts](../scripts/synthetic_two_country.jl) and [constructed exposures](../scripts/synthetic_linear_promotion.jl). Each replicate changes weather and simulated training counts. The two truths use the same weather within a replicate. The linear slopes are −0.10 and −0.05 on standardised temperature and specific humidity. The neural truth has four tanh units. The simulator centres each shared response on all four training histories. Each fit standardises and centres on just the two source locations, equally weighted over 1,461 days each.

I fitted local harmonics, shared linear weather and a shared four-unit network (L2 0.1) separately by source country. Fits use 414 Japanese NB2 weeks with a site offset or 416 US beta-binomial weeks, fitting one dispersion per country, local intercepts, openings and reporting scales. The generating shape and concentration were 15 and 350. The daily renewal uses lag zero and a 0.02 history ceiling, propagating through crossings. I averaged log intercepts, actual susceptible fractions and daily prehistory fractions before running each target on its own weather, population, calendar and delay. For the harmonic sensitivity I averaged coefficients at the same calendar phase. No reporting parameter crossed countries.

**113 of 120 fits passed** the maximum absolute gradient limit of `1e-4`, with a largest passing value of `9.52e-5`. Seven flags (`1.11e-4` to `9.53e-4`) excluded six direction–draw comparisons. Under linear truth these were US targets on draws 4 and 8. Under neural truth they were Japanese targets on draw 6 and US targets on draws 5, 6 and 8. Each fit used eight starts, seed 20261209 and up to 1,000 L-BFGS iterations before [refinement](../scripts/pilot_training_profile.jl). Before selected-fit refinement, the largest gap between the best and third-best objectives was 102.82 for harmonics, 0.00000052 for linear and 2.38 for neural. Local convergence cannot ensure the global optimum.

All selected fits reproduced their penalised objectives within `1e-6` and passed population balance. In a disposable Git copy, `make check` and `make test-profile` passed on Julia 1.13.5 with the 1.12.6 manifest. `make docs` and `git diff --check` passed. The [84 new checks](../test/synthetic_country_transfer.jl) include isolation of donor data, target reconstruction and a finite-difference gradient comparison. The continuous regional CSV was unavailable, so the optional pinned-weather mode remains untested. No empirical observations or 2018–2019 outcomes entered the experiment.

Use the [fitting environment](../environments/pilot-profile/README.md) and a fresh output directory. Outside Git set `RSV_SOURCE_COMMIT` to the base commit above. The summary prints the equal-weight error, both single-donor errors in geographic order, then the equal-weight error with the level adjustment estimated from the true 2013–2016 trajectory. The count is how often equal weighting beat both individual donors.

```sh
out=results/synthetic_country_transfer/review
for i in 1 3 5 7 9; do
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/synthetic_country_transfer.jl "$out" "$i" "$((i+1))" || exit 1
done
julia --startup-file=no --project=. - "$out" 10 <<'JULIA'
using TOML, Statistics
out, n = ARGS[1], parse(Int, ARGS[2])
fits = Dict[]
for teacher in ("linear", "shared_neural")
    draws = map(1:n) do i
        dir = joinpath(out, "$teacher-$i")
        diag = TOML.parsefile(joinpath(dir, "run.toml"))["fit_diagnostics"]
        append!(fits, diag)
        rows = split.(readlines(joinpath(dir, "errors.csv"))[2:end], ',')
        (; diag, rows)
    end
    for (target, ids, donors) in (("japan", ("JP-01","JP-47"), ("hhs1","hhs5")),
                                  ("us", ("hhs1","hhs5"), ("JP-01","JP-47")))
        paired = filter(d -> all(f["converged"] for f in d.diag if f["target"] == target), draws)
        println(teacher, " target ", target, " paired ", length(paired), "/", n)
        for id in ids, model in ("true_donors", "no_climate", "linear", "shared_neural")
            sample = model == "true_donors" ? draws : paired
            isempty(sample) && continue
            errors(rule, col) = [parse(Float64, only(filter(r -> r[2:4] == [model,id,rule], d.rows))[col])
                                 for d in sample]
            a, b, c = [errors(rule, 8) for rule in ("equal", donors...)]
            println(id, " ", model, " ", round.(median.([a,b,c,errors("equal",7)]); digits=5),
                    " equal beats both ", sum(a .< min.(b,c)))
        end
    end
end
println("Passing ", count(f -> f["converged"], fits), "/", length(fits),
        " max passing gradient ", maximum(f["gradient_maximum"] for f in fits if f["converged"]))
for model in ("no_climate", "linear", "shared_neural")
    println(model, " spread ", extrema(f["best_three_spread"] for f in fits if f["variant"] == model))
end
for f in fits
    f["converged"] || println("flag ", f["observation_seed"], " ", f["variant"], " ", f["gradient_maximum"])
end
JULIA
```

</details>

Run: 2026-12-17 17:00

## Publication record

Starting commit `3a87bf0d8ae8b3ed62ff678be2222985c7adb06c`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-17-m4-cross-country-transfer` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-17-m4-cross-country-transfer?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-17_4_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/synthetic_country_transfer.jl`
- Edited `scripts/synthetic_linear_promotion.jl`
- Edited `test/pilot_recovery_grid_summary.jl`
- Added `test/synthetic_country_transfer.jl`
