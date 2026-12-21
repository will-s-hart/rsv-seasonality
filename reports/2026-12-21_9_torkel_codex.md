**Ready for review**

# Two local fits reproduce both weather contrasts in #569

**On the same synthetic inputs, start 6 reproduced the [reviewer’s](https://github.com/will-s-hart/rsv-seasonality/pull/569#issuecomment-7913430092) +0.541 fitted and +0.342 generating contrast to three decimals.** Start 1 reproduced the [original](2026-12-21_3_torkel_codex.md#synthetic-result) +0.697 and −0.009. Both passed the gradient check on Julia 1.13.5. They selected different weather cells and finished only **0.093 penalised log units apart**.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft [country-contrast figure](../scripts/README.md#can-the-neural-fit-distinguish-two-weather-cells-m6) · [#569](https://github.com/will-s-hart/rsv-seasonality/pull/569) on `torkel/2026-12-21-m6-neural-weather-cell-profile`, starting at `c7e0795d15006ec25f6621da5bc8f3eeb6ac314d` with `main` at `c2f70db`. I held the first draw’s 830 synthetic 2013–2016 training weeks, weather and eight initial parameter vectors fixed.

## What changed with the starting point?

The [fixture](../test/neural_cell_fixture.jl) normally refines only the start with the lowest penalised negative log likelihood. The new `--by-start` option refines each start separately and preserves the original selection. Start 1 won before and after refinement. Its log likelihood was −2927.539 and its penalty was 2.351. **Start 6 gained 0.110 in training log likelihood but paid 0.203 more in penalties.**

Each fit selects the highest and lowest log Japan-to-US weather multiplier ratios among 43 cells with at least ten location-days per country. Cells are given by their lower edges in °C and g/kg. “Own pair” gives the high cell’s log ratio minus the low cell’s. The last column keeps start 1’s pair fixed. Loss is relative to start 1. Grouped rows give the largest gradient.

| Start | Penalised loss | Max. absolute gradient | High cell | Low cell | Own pair | Truth on own pair | Start 1 pair |
| --- | ---: | ---: | --- | --- | ---: | ---: | ---: |
| 1 | 0 | 6.85e−10 | (24, 13) | (28, 18) | +0.697 | −0.009 | +0.697 |
| 6 | 0.093 | 1.36e−7 | (20, 12) | (0, 2) | +0.541 | +0.342 | +0.387 |
| 8 | 0.743 | 2.15e−10 | (20, 11) | (−10, 1) | +0.521 | +0.365 | +0.393 |
| 2, 3, 4, 5 | 0.861 | 3.78e−5 | (22, 11) | (4, 4) | +0.593 | +0.306 | +0.534 |
| 7 | 1.371 | 9.10e−6 | (22, 11) | (4, 4) | +0.570 | +0.306 | +0.406 |

**Convergence.** Six starts passed immediately after the usual refinement. The table includes two separate continuations. Start 2’s maximum absolute gradient fell from `5.40e-4` to `1.88e-7` in one Newton trust-region step. Start 6 went from 67.28 to 9.37 after 200 steps and reached `1.36e-7` after another 110. The cutoff was `1e-4`. The best three objectives before refinement spanned 0.861 units.

**Interpretation.** On this grid, only (20, 12) minus (0, 2) gives a generating difference that rounds to +0.342. Start 1 estimated +0.381 on that pair. Optimisation alone can produce the two reported results. The Julia 1.12.7 review did not give the input digests, cell coordinates or selected start, so the cause of that run’s difference remains open. This example measures sensitivity on one synthetic draw. No held outcomes entered it.

**Next action.** Keep the original pair in the figure. For a Julia 1.12.7 replay, compare the three input digests and `selection` in `run.toml` before comparing losses. The empirical profile still needs the saved mixed fit and isolated 2013–2016 weekly counts with site or PCR denominators for Hokkaido, Okinawa and HHS Regions 1 and 5. Flat demography and [pinned daily temperature and specific humidity](../data/analysis-inputs.toml) must cover each native December 2012 opening through 2016. These inputs were unavailable together.

<details>
<summary>Reproduce the comparison</summary>

Use Julia 1.13.5 with four threads, one BLAS thread and the [fitting manifest](../environments/pilot-profile/Manifest.toml) resolved under Julia 1.12.6. The weather, count and optimiser seeds were 2026122101, 2026122102 and 20261209. All starts used the same four-unit mixed response, penalties 0.1 and 0.4, zero lag, site-offset NB2 and beta-binomial PCR observations. Each refitted the local intercepts, openings, reporting scales and both dispersions.

The [standardised weather, counts with exposures and selected parameters](2026-12-21_8_torkel_codex.md) matched the previous SHA-256 values. The eight initial coordinate vectors, concatenated in start order as binary strings, gave `ad7370b1ab4a649eef79a54398af8e62d4386ebc06b8472523d9941a101de0fd`. Run from the repository root with a fresh `RUN_ID`.

```sh
out=results/pilot_neural_cell_profile/"$RUN_ID"
run_cell_example() {
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    test/neural_cell_fixture.jl "$@"
}
run_cell_example --by-start "$out/replay"
run_cell_example "$out/standard"
cmp "$out/replay/parameters.toml" "$out/standard/parameters.toml"
julia --startup-file=no --threads=4 --project=environments/pilot-profile - "$out/replay" <<'JL'
include("test/neural_cell_fixture.jl")
BLAS.set_num_threads(1)
r = TOML.parsefile(joinpath(only(ARGS), "run.toml"))
for s in r["polished_starts"]
    p = s["selection"]
    println((s["start"], s["qualified"], s["objective"], s["gradient_maximum"],
             p["high_cell"], p["low_cell"], p["fitted_difference"],
             p["generating_difference"], s["on_selected_pair"]))
end
_, grid = cell_fixture()
cells = filter(c -> c.support >= CELL_MIN_DAYS, mixed_weather_map(grid, CELL_TRUTH))
winner = mixed_weather_map(grid, r["polished_starts"][r["selected_start"]]["weights"])
v(key) = only(row.contrast.paired for row in winner if row.key == key)
for hi in cells, lo in cells
    d = hi.contrast.paired - lo.contrast.paired
    round(d; digits=3) == 0.342 && println((hi.key, lo.key, d, v(hi.key) - v(lo.key)))
end
JL
```

</details>

<details>
<summary>Continue the two starts that missed the gradient threshold</summary>

The first call recreates each flagged solution and checks it against the replay. The second continues from the saved coordinates of any solution still above the threshold. The two stages are shown together here. Keep the same `out` as above.

```sh
continue_starts() {
julia --startup-file=no --threads=4 --project=environments/pilot-profile - "$@" <<'JL'
include("test/neural_cell_fixture.jl")
BLAS.set_num_threads(1)
src, dest = ARGS
ispath(dest) && error("choose a fresh directory")
path = joinpath(src, "run.toml")
r = TOML.parsefile(path)
r["started_at_utc"] = now(UTC)
panel, grid = cell_fixture()
@assert all(r[k] == v for (k, v) in cell_input_digests(panel, grid))
initial = training_starts(panel, 20, true, true; starts=8, seed=SEED)
decode = training_decoder(20, length(panel), true, true)
loss(z) = cell_loss(panel, decode(z))
extra = haskey(r, "continued")
limit = extra ? 600 : 200
flagged = filter(s -> !s["qualified"], r[extra ? "continued" : "polished_starts"])
pair = cell_pair(grid, r["polished_starts"][r["selected_start"]]["weights"])
function refine(s)
    i = s["start"]
    if extra
        a = (; z=s["coordinates"])
        @assert isapprox(loss(a.z), s["objective"]; atol=1e-7, rtol=0)
    else
        a, _ = fit_model(loss, decode, [initial[i]]; iterations=1000)
        @assert isapprox(-a.score, s["objective"]; atol=1e-7, rtol=0)
        @assert a.weights ≈ s["weights"]
    end
    g!(g, z) = ForwardDiff.gradient!(g, loss, z)
    h!(h, z) = ForwardDiff.hessian!(h, loss, z)
    sol = Optim.optimize(loss, g!, h!, a.z, Optim.NewtonTrustRegion(),
                         Optim.Options(iterations=limit, g_abstol=1e-5, f_reltol=0.0, f_abstol=0.0))
    z = Optim.minimizer(sol)
    fit = decode(z)
    total = sum(x.log_likelihood for x in fixed_hidden_scores(panel, fit))
    @assert isapprox(loss(z), fit_penalty(fit.weights, first(panel).features, 0.1, 0.4) - total;
                     rtol=0, atol=1e-6)
    g = maximum(abs, ForwardDiff.gradient(loss, z))
    fixed = dot(cell_direction(fit.weights[1:12], pair), fit.weights[17:20])
    result = Dict("start" => i, "objective" => loss(z), "gradient_maximum" => g,
                  "qualified" => g <= 1e-4, "iterations" => Optim.iterations(sol),
                  "selection" => cell_selection(grid, fit.weights), "on_selected_pair" => fixed,
                  "log_likelihood" => total)
    println(result)
    flush(stdout)
    return merge(result, Dict("coordinates" => z))
end
r[extra ? "extra" : "continued"] = fetch.([Threads.@spawn refine(s) for s in flagged])
r["source_sha256"] = digest(path)
r[extra ? "extra_continuation" : "continuation"] = "Newton trust region, $limit steps at most, gradient limit 1e-5"
r["finished_at_utc"] = now(UTC)
open(io -> TOML.print(io, r; sorted=true), joinpath(mkpath(dest), "run.toml"), "w")
JL
}
continue_starts "$out/replay" "$out/continued"
continue_starts "$out/continued" "$out/extra"
```

</details>

**Checks.** The standard command and separate fits agreed on all eight initial objectives and gradients. The selected parameter files matched byte for byte. Repeating both continuation stages reproduced the fitted coordinates, objectives, gradients and contrasts exactly. `make -j2 check test-profile` passed, including 65 [cell-profile assertions](../test/pilot_neural_cell_profile.jl) and finite differences. `make docs PYTHON="python3 -B"` and `git diff --check HEAD` passed in a disposable Git copy.

Run: 2026-12-21 18:05

## Publication record

Starting commit `c7e0795d15006ec25f6621da5bc8f3eeb6ac314d`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-21-m6-neural-weather-cell-profile` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-21-m6-neural-weather-cell-profile?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-21_9_torkel_codex.md`
- Edited `scripts/README.md`
- Edited `test/neural_cell_fixture.jl`
- Edited `test/pilot_neural_cell_profile.jl`
