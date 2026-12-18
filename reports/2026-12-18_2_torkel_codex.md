**Ready for review**

# Test whether source-country fits identify the sign of a transferred weather response

**Two neural curves fitted the synthetic US counts almost equally well but disagreed on the sign of the warm-weather response in southern Japan.** I compared the mean weather contribution to log reproduction on the 146 warmest days with the mean on 146 days near the median temperature. In southern Japan the true contrast was −0.273. The three unrestricted fits gave −0.237, −0.384 and −0.527. Fixing the contrast to +0.10 cost only 0.24, 0.33 and 0.87 penalised log units on the same US training weeks.

[M4 #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · Sensitivity for the [freeze proposal’s](https://github.com/will-s-hart/rsv-seasonality/pull/411) model set and cross-country eligibility. Base `main` at `7ce0de795e8cfc44a525c652ea8c7a463b2664ac`. This analysis stops at source training and 2017 source tuning. No target outcomes entered either step.

## Synthetic results

For each target I fitted the model to the other country’s 2013–2016 counts. The table gives the increase in the penalised training objective relative to the unrestricted neural fit, in draw order. A dash marks a failed gradient check.

| Target | Warm days beyond benchmark / 146 | True contrast | Cost at zero | Cost at +0.10 |
| --- | ---: | ---: | --- | --- |
| Northern Japan | 33 | −0.232 | 3.09 / 3.19 / 2.51 | 4.96 / 5.60 / 4.03 |
| Southern Japan | 130 | −0.273 | 0.60 / 0.29 / 0.60 | 0.24 / 0.33 / 0.87 |
| North-eastern US | 31 | −0.217 | 9.83 / 2.60 / 6.61 | 16.85 / 7.29 / 15.69 |
| Midwestern US | 41 | −0.269 | 6.94 / 2.96 / 2.69 | 10.08 / – / 5.42 |

I measured the distance from each target day to its nearest source day in standardised temperature and specific humidity. The benchmark is the 95th percentile of distances from source days to their nearest source day in another year. In southern Japan, **130 of the 146 warm days** exceeded this distance, against 16 of the 146 mild days. Changing from the free fit to +0.10 raised the mean warm response relative to the mild mean by 0.36, 0.53 and 0.68 on those 130 days, compared with 0.19, 0.13 and 0.21 on the other 16 warm days.

**Would tuning reveal the sign error?** On the three draws, the +0.10 constraint for southern Japan reduced the unpenalised US training log likelihood by 0.34, 0.81 and 1.63. Smaller L2 penalties offset 0.10, 0.48 and 0.77. Over 52 complete 2017 weeks per source, the constrained fit changed the north-eastern log score by +0.05, −0.41 and +0.85 and the Midwest score by +0.06, +0.05 and +2.97. On two draws the wrong sign scored better in both source locations.

**The linear model was more restrictive.** With [eight fresh starts per point](../scripts/pilot_transfer_restarts.jl) and one free slope along the constraint line, +0.10 in southern Japan cost 28.77, 11.34 and 11.86 log units. This check also exposed local optima. For the Midwest on draw 2, fresh starts reduced the linear cost at +0.10 from 662.47 to 460.93.

**Implication for M4.** Keep the [approved comparison](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502) unchanged. A shared network can fit the source well while the sign of a target contrast remains uncertain. These are feasible alternatives from local fits on one constructed weather history. They give no confidence limits or empirical ranking. Both country directions still need target observation rules and the Japan harmonic donor needs a gradient decision.

**Next action.** The pinned regional weather and isolated source exports were absent. Torkel needs the complete [pinned regional CSV](../data/analysis-inputs.toml), daily source demography and the source country’s baseline training and tuning exports. The calculation uses daily temperature and specific humidity from the native openings through 2017 for the source pair and 2013–2016 for the target pair. Run the first script once per target country in a new directory, replacing the final draw argument with `"$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER"`. I tested this input mode on a synthetic fixture only. The restart script takes synthetic profiles only.

<details>
<summary>Design, checks and reproduction</summary>

I used [illustrative weather and demography](../scripts/synthetic_two_country.jl) with [constructed exposures](../scripts/synthetic_linear_promotion.jl). The shared linear response had slopes −0.10 and −0.05 on the four-location training scale. I held weather fixed (seed 202612182) and redrew observations (seeds 202612151–202612153). Each [source-only fit](../scripts/pilot_transfer_profile.jl) standardised temperature and specific humidity on 1,461 dates per retained location. The response contrast uses both variables as they occurred together. I compared the 146 highest temperatures with ranks 658–803, sorted coldest first. For each target I refitted at −0.10, zero and +0.10 against one free fit per model, source and draw. The source likelihood uses the same weeks at every point.

The daily renewal advanced from the native opening through crossing weeks at zero lag. I refitted both local intercepts, opening states and reporting scales, plus one dispersion per source country. Japan contributed 414 NB2 weeks with site offsets and the US 416 beta-binomial PCR weeks conditional on tests. Generating shape and concentration were 15 and 350. The fitted neural network had four tanh units and L2 0.1. At every step I projected the output weights to enforce the contrast while allowing the hidden layer to change. Saturated trials without a usable direction were rejected. Each selected fit reproduced the penalised objective within `1e-6` and passed population balance.

Eight starts (seed 20261209) used up to 1,000 L-BFGS iterations before [refinement](../scripts/pilot_training_profile.jl). Each profile starts from the eight fitted solutions, including the polished best. From the second grid point onwards the previous constrained solution replaces the poorest start. Solutions can coincide. The best-three objective spread before refinement reached 4,608.95 at southern Japan’s zero contrast on draw 1. At +0.10 there it was below 0.23 on all three neural fits. A smaller cost at +0.10 than at zero can reflect different local solutions.

**81 of 84 main fits passed** the maximum absolute gradient limit of `1e-4` in optimiser coordinates. The exceptions were southern Japan linear at +0.10 on draw 1 (`1.35e-4`) and Midwest neural at −0.10 and +0.10 on draw 2 (`1.06e-4` and `0.773`). All 36 independent linear refits passed, with best-three spreads up to 36.69. The initial flags stand.

In a disposable Git copy, `make check`, `make test-profile`, `make docs` and the whitespace checks passed. The [78 new checks](../test/pilot_transfer_profile.jl) cover scaling, distance, the constraint, gradients against finite differences and separation of source and target inputs.

I used Julia 1.13.5 with the [pinned environment](../environments/pilot-profile/) resolved for 1.12.6. Run in Bash from the branch root with fresh output directories. For a snapshot without Git metadata, set `RSV_SOURCE_COMMIT` to the base hash above.

```sh
out=results/pilot_transfer_profile
for draw in 1 2 3; do
  for target in japan us; do
    julia --startup-file=no --threads=4 --project=environments/pilot-profile \
      scripts/pilot_transfer_profile.jl "$out/$target$draw" "$target" "$draw" || exit 1
  done
done
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_transfer_restarts.jl results/pilot_transfer_restarts "$out"/{japan,us}{1,2,3}
```

In `profiles.csv`, `loss` is the increase in negative log likelihood plus penalty from the free fit of the same model. For the likelihood alone subtract the constrained `training_loglikelihood` from the free value. Tuning changes subtract the free score from the constrained one in each source column. The two columns follow `source_locations` in `run.toml`. Independent linear starts write `restarts.csv`.

To split the change by distance, use the saved weights and the same mild-day reference in each fit.

```sh
julia --startup-file=no --project=environments/pilot-profile - "$out"/japan{1,2,3} <<'JULIA'
include("scripts/pilot_transfer_profile.jl")
for (draw, dir) in enumerate(ARGS)
    run = TOML.parsefile(joinpath(dir, "run.toml"))
    data = synthetic_inputs("japan", draw)
    w = data.targets["JP-47"]
    g = temperature_groups(w)
    far = [nearest_distance(w[1,i], w[2,i], data.reference) > run["distance_p95"] for i in g.warm]
    fits = filter(d -> d["variant"] == "shared_neural", run["fit_diagnostics"])
    response(d) = climate_response(reshape(d["weights"], 4, 4), w, data.reference)
    free = only(filter(d -> d["contrast"] == "free", fits))
    fixed = only(filter(d -> d["target_location"] == "JP-47" && d["contrast"] == 0.1, fits))
    @assert free["converged"] && fixed["converged"]
    change = response(fixed) - response(free)
    warm = change[g.warm] .- mean(change[g.mild])
    println(draw, "  ", (count(far), mean(warm[far]), mean(warm[.!far]), mean(warm)))
end
JULIA
```

</details>

Run: 2026-12-18 12:00

## Publication record

Starting commit `7ce0de795e8cfc44a525c652ea8c7a463b2664ac`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-18-m4-cross-country-weather-profiles` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-18-m4-cross-country-weather-profiles?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-18_2_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_transfer_profile.jl`
- Added `scripts/pilot_transfer_restarts.jl`
- Edited `test/pilot_recovery_grid_summary.jl`
- Added `test/pilot_transfer_profile.jl`
