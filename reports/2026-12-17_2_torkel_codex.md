**Ready for review**

# Keep the ten configured fits for the pilot freeze

**All ten candidate fits passed the gradient check, but the harmonic starting point matters.** A better temporal harmonic fit moves Okinawa’s 2017 linear advantage from 5.94 to 6.43 log units, across the 6.14 benchmark. Linear wins either way.

**Recommendation for Will and Torkel.** Pin the ten [#432](https://github.com/will-s-hart/rsv-seasonality/pull/432) fits listed by role in [#437](https://github.com/will-s-hart/rsv-seasonality/pull/437). The [approved comparison](https://github.com/will-s-hart/rsv-seasonality/blob/b04ea3b5a69f333cf15bdcf57c4542ca49f30d33/notes/decisions.md#pilot-freeze-m4-proposal-15-december-2026) specifies the seeded search and reports its tuning gains. A different solution can change which gains clear the benchmark. Keep additional starts as sensitivities unless both owners amend the recipe before tagging.

[M4 #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · Optimiser review for the configuration and tag decision · Base `main` at `8744c6b9f3f625b82364777e71ac875a9e530502`. This review stops at fit selection. It changes no recipe or pin and uses no 2018–2019 outcomes.

## Empirical evidence from the candidate fits

The optimiser review compared the ten fit configurations and five tuning pairs in [#437 at 2916a97](https://github.com/will-s-hart/rsv-seasonality/tree/2916a977bb73cafb07698f958ab19311104d2a89/configs/frozen) with [the configurations on main](../configs/m4/) and found matching settings. The fitter uses seed 20261209, up to 1,000 initial L-BFGS iterations and conditional BFGS and Newton refinement. The gradient limit is `1e-4` in optimiser coordinates. Spread is the third-lowest minus lowest objective before selected-fit refinement. Diagnostics are from #437 and retained tuning gains from [#432](https://github.com/will-s-hart/rsv-seasonality/pull/432).

| Omitted | Harmonic starts | Harmonic gradient | Harmonic spread | Linear gradient | Linear spread | Linear gain ≤ 6.14 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| None | 24 | 5.81e−5 | 19.65 | 2.82e−7 | 2.76e−7 | Okinawa +5.94 |
| Hokkaido | 24 | 2.22e−7 | 15.01 | 2.51e−8 | 8.53e−8 | Region 5 +4.27 |
| Okinawa | 8 | 2.69e−7 | 8.47e−8 | 1.11e−9 | 1.95e−7 | Region 5 +4.93 |
| Region 1 | 8 | 1.90e−7 | 1.30e−6 | 4.39e−8 | 1.14e−7 | Region 5 +5.17 |
| Region 5 | 24 | 1.59e−7 | 9.07e−8 | 1.39e−7 | 5.82e−8 | None |

All linear fits used eight starts. All ten fits passed. Linear led on all 16 retained location–fold comparisons and cleared 6.14 on 12. Region 5 cleared it only in the temporal comparison (+21.91). These are overlapping tuning comparisons, with no target scores.

The [24-start temporal search](2026-12-15_will_pilot_retained_fold_fits.md) found its best solution just once. Will’s [warm start](https://github.com/will-s-hart/rsv-seasonality/blob/b9a7077d879a557a253e262f0f5d1fa973067d21/reports/2026-12-16_will_pilot_harmonic_warm_start.md) carried a fit from the 0.005 opening ceiling back to 0.02. It improved training log likelihood from −3054.586 to −3049.864 and passed at `3.46e-5`. Linear still led everywhere in 2017. In Okinawa its gain changed from 5.94 to 6.43 over 52 weeks, moving from 0.20 below to 0.29 above the 6.14 benchmark. The gradient check establishes local numerical convergence in transformed coordinates. It cannot certify the global optimum. Keep both models in scoring.

## Synthetic start sensitivity

**All 20 configured fits passed. Changing the optimiser seed left 18 of 20 passing.** Both searches used identical simulated observations within each scenario. Of 32 retained location–fold comparisons, 26 had both models qualified at both seeds. All 26 preserved the winner. The largest change in a model’s 52-week tuning total among them was 0.00000165 log units.

| Synthetic generating response | Configured fits passing | Alternative seed passing | Linear wins at configured seed | Largest linear gain |
| --- | ---: | ---: | ---: | ---: |
| Location-specific harmonics | 10/10 | 8/10 | 4/16 | +4.44 |
| Shared four-unit tanh | 10/10 | 10/10 | 6/16 | +6.44 |

With harmonic truth, the alternate linear fits omitting Okinawa and Region 1 reached gradients of `2.01e-4` and `1.36e-4`, despite best-three spreads of `7.02e-8` and `1.54e-7`. One diagnostic Newton step reduced these gradients to `1.60e-10` and `5.48e-11`. The objectives moved by less than `8e-12` and the largest absolute change in a location’s tuning score was `2.08e-6` or less. Keep both original flags. A small spread cannot replace the gradient check.

The [Julia comparison](../scripts/pilot_harmonic_starts.jl) also tries one deterministic harmonic start within each fold. At each fitted NB2 shape, it takes each prefecture’s best trajectory at that shape and chooses the shape with the best summed training likelihood. It repeats the calculation for the US with one shared PCR concentration. Each trajectory carries its own harmonics, opening state, intercept and reporting scale. This search includes the original selected fit. It then refits the assembled parameters jointly. Linear weather shares coefficients across locations, so it stays intact. Across 20 such refits, all passed and the largest training gain was below `1.1e-11` log units. No harmonic best-three spread exceeded `7.2e-7` on these panels. They did not reproduce the two wide empirical spreads.

The synthetic experiments use [illustrative weather and demography](../scripts/synthetic_two_country.jl), constructed exposures and [simulated observations](../scripts/pilot_recovery_observations.jl). The five overlapping folds used 830, 623 or 622 complete training weeks and 52 tuning weeks per retained location. Two draws cannot estimate the probability of a missed optimum.

<details>
<summary>Reproduce the synthetic comparison and the two diagnostic Newton steps</summary>

Use the [pinned environment](../environments/pilot-profile/README.md). With no Git metadata, export `RSV_SOURCE_COMMIT` as the base commit above. The synthetic weather seed is 202612170. The second run changes the optimiser seed from 20261209 to 20261210 with the observation draw fixed. The first start remains deterministic.

```sh
out=results/pilot_harmonic_starts
while read -r teacher seed; do
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/pilot_harmonic_starts.jl "$out/${teacher}1" "$teacher" "$seed" || exit 1
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/pilot_harmonic_starts.jl --optimiser-seed 20261210 \
    "$out/${teacher}2" "$teacher" "$seed" || exit 1
done <<'DRAWS'
harmonic 202612172
neural 202612171
DRAWS
```

Compare `locations.csv` by fold and location. In `run.toml`, subtract the recombined objective from the configured harmonic objective for the training gain. Source zero denotes the polished original selection. The other source numbers index the initial fits. The [decoder](../scripts/pilot_training_fit.jl) is shared with the standard fitter.

For the two diagnostic Newton steps, leave both original fits intact and use a new output directory.

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  - "$out/harmonic2" "$out/step" <<'JL'
include("scripts/pilot_harmonic_starts.jl")
BLAS.set_num_threads(1)
dir, output = ARGS
ispath(output) && error("choose a fresh output directory")
parent = joinpath(dir, "run.toml")
run = TOML.parsefile(parent)
record = start_record()
record["synthetic"] = true
record["parent_sha256"] = digest(parent)
record["method"] = "one Newton step at each flagged alternate-seed linear fit"
fixture = start_fixture(:harmonic, run["observation_seed"])
for fold in ("hold-okinawa", "hold-hhs1")
    data = run["folds"][fold]
    ids = data["configurations"][2]["locations"]
    rows = fixture_fold(fixture, ids)
    panel = training_fit_panel(recovery_training_row.(rows), "linear")
    decode = training_decoder(2, length(ids), true, true)
    f = x -> training_objective(panel, decode(x), true)
    z = data["linear"]["coordinates"]
    @assert abs(f(z) - data["linear"]["selected"]["objective"]) < 1e-6
    g = ForwardDiff.gradient(f, z)
    H = Symmetric(ForwardDiff.hessian(f, z))
    @assert isposdef(H)
    trial = z - H \ g
    replay = x -> recovery_scores(training_fit_panel(rows, "linear"), decode(x), "linear")
    a, b = replay(z), replay(trial)
    result = Dict("objective" => f(trial), "initial_objective" => f(z),
        "initial_gradient" => maximum(abs, g), "gradient" => maximum(abs, ForwardDiff.gradient(f, trial)),
        "max_score_change" => maximum(abs(x.tuning_log_score-y.tuning_log_score) for (x,y) in zip(a,b)))
    record["folds"][fold] = result
    @show fold result
end
record["finished_at_utc"] = now(UTC)
open(io -> TOML.print(io, record; sorted=true), joinpath(mkdir(output), "run.toml"), "w")
JL
```

</details>

**Checks and limits.** The original Julia 1.13.5 run passed `make check` and `make test-profile`. All 60 synthetic fit objectives matched the recurrence within `1e-6`. The retry preserved the research code and registered the [102 assertions](../test/pilot_harmonic_starts.jl) through the [training-profile suite](../test/pilot_training_profile.jl). All 102 passed again, including the finite-difference gradient check. The numerical summaries above come from the original run. Its temporary fit outputs were no longer available for a second comparison. The [manifest](../environments/pilot-profile/Manifest.toml) targets Julia 1.12.6. `make docs` passed in a disposable Git copy. The full suites require Git metadata for run records. They stopped at that step in the supplied snapshot, so I started both again in a disposable Git copy. The full repeat was still running at handoff. I used published empirical summaries. A fresh empirical refit needs the pinned four-location daily weather, demography and fold-specific baseline training and tuning exports. The continuous weather and isolated observation files were absent.

**Next action.** Will and Torkel can confirm the ten run and parameter digest pairs in #437. Will can tag the configurations after #411 and #437 merge. The separate [Japan donor continuation](https://github.com/will-s-hart/rsv-seasonality/blob/138e96583bffa7bca1b37d682cc25d456133f647/reports/2026-12-17_will_japan_donor_qualified_candidate.md) passes the numerical limit as a diagnostic. Both cross-country folds still await target observation rules.

Run: 2026-12-17 07:57

## Publication record

Starting commit `8744c6b9f3f625b82364777e71ac875a9e530502`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-17-m4-harmonic-starts` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-17-m4-harmonic-starts?expand=1).

- Edited `notes/decisions.md`
- Edited `notes/results.md`
- Added `reports/2026-12-17_2_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_harmonic_starts.jl`
- Edited `scripts/pilot_training_fit.jl`
- Added `test/pilot_harmonic_starts.jl`
- Edited `test/pilot_training_profile.jl`
