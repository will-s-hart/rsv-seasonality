**Ready for review**

# Test whether neural fits recover a country difference on common weather

**The country-mixed model won all four tuning scores when I planted a country difference. On 4,803 common weather points, assuming no difference gave slightly lower error than the mixed model.** Restricting the comparison to closer weather matches reversed that ranking. When the true response was shared, the mixed fit estimated a difference slightly larger than the planted signal.

[M3 #425](https://github.com/will-s-hart/rsv-seasonality/issues/425) · Synthetic sensitivity for the tuning wins and response recovery criterion · Base `main` at `8744c6b9f3f625b82364777e71ac875a9e530502`. This extends the [shared-truth comparison](2026-12-15_will_pilot_country_mixed_recovery.md) to known differences and four separate local networks. It stops at recovery and leaves the promotion rule and freeze unchanged.

## Synthetic results

One draw per generating model, with the same observations given to all three fits within a draw. Each triple is ordered **shared / country-mixed / local**. The country contrast is the Japan mean curve minus the US mean curve at the same weather, centred to remove intercepts. Root mean square (RMS) measures the size of the contrast. Root mean square error (RMSE) measures how far the fitted curve is from the true one. Both use log reproduction units.

| Generating response | Tuning wins | Lowest local response RMSE | True country RMS | Fitted country RMS | Country RMSE |
| --- | ---: | ---: | ---: | ---: | ---: |
| Shared | 3 / 1 / 0 | 4 / 0 / 0 | 0 | 0 / 0.0826 / 0.1111 | 0 / 0.0826 / 0.1111 |
| Country difference | 0 / 4 / 0 | 0 / 2 / 2 | 0.0815 | 0 / 0.1006 / 0.1298 | 0.0815 / 0.0831 / 0.1151 |

**Excluded draw with local differences.** In the third simulation, the two locations in each country had opposite deviations, so the country means were identical. The mixed fit nevertheless estimated a country contrast of 0.4030 RMS. Its gradient passed, but the separate Japan fit missed the limit at `1.90e-4`. I excluded the whole draw from the table. One diagnostic Newton step brought that gradient to `2.47e-7`. The objective increased by about `1.0e-11` and each Japanese tuning score changed by less than `9e-8`. I kept the original flag.

With a country difference, mixed gained **33.02, 5.09, 1.94 and 4.02** log units over shared in the northern and southern Japan examples and the north-eastern and midwestern US examples, respectively. It lowered local response error in all four. Subtracting the two countries’ fitted curves still gave appreciable error. The separate networks also inferred within-country differences of 0.1489 RMS in Japan and 0.1432 in the US where both were zero.

**How close must weather be?** At each pooled training point I required a day in every location within the stated Euclidean radius in training-standardised temperature and specific humidity. I then evaluated and re-centred all curves on those same points, weighting each retained location-day equally. The main radius of 0.10 kept 1,239, 1,211, 1,167 and 1,186 points respectively. The other radii are post-fit sensitivities. Changing the radius also changes the weather distribution and the size of the true contrast.

| Radius | Points | Mixed RMS under shared truth | Country RMSE under country truth, shared / mixed / local |
| ---: | ---: | ---: | ---: |
| 0.05 | 4,003 | 0.0728 | 0.0772 / 0.0692 / 0.0981 |
| 0.10 | 4,803 | 0.0826 | 0.0815 / 0.0831 / 0.1151 |
| 0.20 | 5,244 | 0.0933 | 0.0856 / 0.0918 / 0.1357 |

## Design and checks

The [Julia experiment](../scripts/synthetic_neural_pooling.jl) uses [illustrative weather and demography](../scripts/synthetic_two_country.jl), with 140 and 34 sites and 300 and 1,600 weekly PCR tests. I generated the country difference by adding a fixed change to the four tanh output weights for Japan and subtracting it for the US. The fitted models use L2 0.1 per network and 0.4 on the mixed readout deviation, zero lag, local transmission intercepts, fitted openings and reporting scales. All three fit one Japan NB2 shape with a site offset and one US beta-binomial concentration. With separate networks the objective splits exactly by country, preserving these common dispersions.

Training used 830 complete native weeks in 2013–2016. The daily state carried through crossing weeks. Each tuning win compares the summed weekly log masses over 52 complete weeks in 2017 in one location. Local response error uses 1,461 training dates per location, centring each curve separately. No held outcomes entered the study.

Eleven of twelve selected fits passed the `1e-4` maximum absolute gradient check (largest passing value `6.13e-5`). Across eight starts per fit, the third-best minus best objective before selected-fit refinement ranged from 0.0000037 to 5.66. Each fit used seed 20261209 and at most 1,000 initial L-BFGS iterations, with the [standard refinements](../scripts/pilot_training_profile.jl). All fits passed the population balance check and reproduced the penalised training objective within `1e-6`. These are local convergence checks.

The original run used Julia 1.13.5 with the project manifest for Julia 1.12.6. It passed `make check`, `make test-profile`, `make docs` and the whitespace checks. The [32 pooling checks](../test/synthetic_neural_pooling.jl) cover calendar boundaries, the overlap rule, likelihood factorisation and a ForwardDiff comparison with central differences. The regional weather option was not exercised.

**Reproduction status.** The figures above come from the original run of this task. Its temporary fit files were unavailable on retry, so the twelve optima have not been independently reproduced. The retry restored the original Makefile and registered the tests inside the [existing recovery suite](../test/pilot_recovery_null_refit.jl) in an isolated Julia module. The fitting code and settings are unchanged. The retry checked the relative evidence links and whitespace and instantiated the fitting environment. The retry passed `make check` and `make test-profile`, including all 32 pooling checks through the revised registration. The separate overlap replay and final documentation check were still pending at handoff.

<details>
<summary>Reproduce the fits and vary the overlap radius</summary>

From the branch root use the [fitting environment](../environments/pilot-profile/README.md) and a fresh output directory. Outside Git, export `RSV_SOURCE_COMMIT` as the base commit above. The script records each optimiser start, selected parameters, seeds and input digests in `run.toml`. I ran the country draw in one process, then separated problem construction and output writing so I could run the same fits in batches. The default command combines them.

```sh
out=results/synthetic_neural_pooling/draw1
for s in shared country local; do
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/synthetic_neural_pooling.jl "$out" "$s" 1 1 || exit 1
  cat "$out/$s/1/locations.csv" "$out/$s/1/contrasts.csv"
done
julia --startup-file=no --project=environments/pilot-profile - . "$out" <<'JULIA'
include(joinpath(ARGS[1], "scripts", "synthetic_neural_pooling.jl"))
for s in ("shared", "country", "local")
    d = joinpath(ARGS[2], s, "1")
    isdir(d) || continue
    r = TOML.parsefile(joinpath(d, "run.toml"))
    p = pooling_problem(s, 1)
    f = r["fit_diagnostics"]
    @assert [x["mode"] for x in f] == ["shared","country","local","local"]
    nets = map(f) do x
        rows = filter(row -> row.id in x["locations"], p.draw)
        [pooling_network(row, x["weights"]) for row in pooling_panel(rows, p.ref.standardised, x["mode"])]
    end
    println(s, " complete=",r["qualified"])
    for radius in (0.05, 0.1, 0.2)
        z = pooling_support(p.draw, radius).weather
        truth = pooling_contrasts(p.teacher,z)
        println((radius, size(z,2), [contrast_metrics(truth.country,pooling_contrasts(n,z).country)
                                    for n in (nets[1], nets[2], vcat(nets[3:4]...))]))
    end
end
JULIA

# Diagnostic only, using the saved Japan fit with local networks.
julia --startup-file=no --project=environments/pilot-profile - . "$out" <<'JULIA'
include(joinpath(ARGS[1],"scripts","synthetic_neural_pooling.jl"))
BLAS.set_num_threads(1)
r = TOML.parsefile(joinpath(ARGS[2],"local","1","run.toml"))
d = r["fit_diagnostics"][3]
p = pooling_problem("local",1)
train = pooling_panel(recovery_training_row.(p.draw[1:2]),p.ref.standardised,"local")
full = pooling_panel(p.draw[1:2],p.ref.standardised,"local")
bounds = log.(JAPAN_SHAPE_BOUNDS)
z = vcat(d["weights"],reduce(vcat,encode_local.(d["local_parameters"])),
         unbound(log(d["dispersion"]["shape"]),bounds...))
decode(x) = (;weights=x[1:32],locals=[decode_local(x[i:i+3]) for i in (33,37)],
              shape=exp(bounded(x[41],bounds...)),concentration=nothing)
loss(x) = training_objective(train,decode(x),true;l2_penalty=POOL_L2)
g(x) = ForwardDiff.gradient(loss,x)
println((loss(z)-d["objective"],maximum(abs,g(z)),d["gradient_maximum"]))
H = ForwardDiff.hessian(loss,z)
println(extrema(eigvals(Symmetric(H))))
step = H \ g(z)
x = z - step
println((maximum(abs,step),loss(x)-loss(z),maximum(abs,g(x))))
scores(v) = [a.tuning_log_score for a in recovery_scores(full,decode(v),"local")]
println((scores(z),scores(x).-scores(z)))
JULIA
```

</details>

**Limits and next action.** These draws illustrate possible errors on one weather history. They cannot estimate selection probabilities or establish a Japan–US difference. The [inventory](../data/analysis-inputs.toml) lists the verified regional ERA5 file, but it was unavailable here. With access to `weather_daily.csv` for Hokkaido, Okinawa and HHS Regions 1 and 5, Torkel can pass it as the final argument and repeat draws 1–10, keeping the synthetic observation design fixed. Check recovery on the common weather before interpreting a country contrast.

Run: 2026-12-17 12:00

## Publication record

Starting commit `8744c6b9f3f625b82364777e71ac875a9e530502`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-17-m3-neural-pooling-recovery` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-17-m3-neural-pooling-recovery?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-17_3_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/synthetic_neural_pooling.jl`
- Edited `test/pilot_recovery_null_refit.jl`
- Added `test/synthetic_neural_pooling.jl`
