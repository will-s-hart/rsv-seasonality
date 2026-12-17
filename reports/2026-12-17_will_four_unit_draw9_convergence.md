**Ready for review**

# Convergence sensitivity for the four-unit positive control

One training-only Newton step reduced the maximum absolute gradient for synthetic positive-control draw 9 from `1.35e-4` to `1.03e-9`. The penalized objective moved by `−1.82e-12` log units at the same fitted solution. With draw 9 included, shared neural had the highest 2017-equivalent score in 35 of 40 location–draw comparisons and the lowest centered response error in all 40.

This advances the convergence-qualified win counts and supported-weather response recovery for [M3 #425](https://github.com/will-s-hart/rsv-seasonality/issues/425). Draw 9 was the only excluded draw in the [ten-draw positive control](2026-12-15_will_pilot_four_unit_recovery.md). The refit retains four hidden units, L2 0.1, zero lag, the NB2 sentinel offset and the beta-binomial PCR law. It uses synthetic 2013–2016 training weeks to select parameters and then replays the 2017-equivalent weeks with parameters fixed. The other nine draws and both published simple fits for draw 9 carry over. Work stopped after this one matched draw and the resulting aggregate sensitivity.

## Synthetic result

The eight seeded starts reproduced the published selected objective of `3113.743614943861`, its maximum absolute gradient, and all four location scores and errors exactly. The best three starts spanned 5.14719 objective units. A full Newton step using the exact training Hessian passed the original `1e-4` gradient criterion. Its Hessian eigenvalues ranged from 0.573 to `1.55e6` in the transformed fit coordinates. The largest absolute change was `1.09e-6` log units in the tuning score and `1.39e-8` in centered response RMSE.

| Location | Higher-scoring simple model | Simple log score | Polished shared-neural log score | Neural gain | Shared-neural RMSE | Lower simple RMSE |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | Harmonics | −271.29945 | −260.52374 | +10.77571 | 0.09837 | 0.23311 |
| Okinawa | Harmonics | −199.33961 | −175.63484 | +23.70477 | 0.08506 | 0.21703 |
| HHS Region 1 | Linear weather | −158.69617 | −156.90887 | +1.78730 | 0.12054 | 0.28623 |
| HHS Region 5 | Linear weather | −266.82017 | −267.24264 | −0.42247 | 0.10001 | 0.24825 |

All ten draws now have a gradient-qualified fit for each of the three comparators in this sensitivity. The shared model beat both simple models in at least one location per country in each draw. The two-country gain for draw 9 was +1.78730 log units, within the +0.168 to +4.413 range of the original nine. The positive-control result still concerns the fixed teacher setting. Torkel can use the requalification as evidence when reviewing the numerical convergence policy; the standard optimization recipe and promotion proposal stay as written.

## Reproduction

Use live main from the start of this run (`c0cc774`), Julia 1.12.6 and the pinned profile environment. Supply the original four-unit positive-control scenario and teacher fit from #416, the pinned regional weather and demography-only panel files, and the retained synthetic draw-9 training and tuning CSVs. The CSVs use the retained-observation schema, with the counts and exposures taken from scenario replicate 9 and model-day indexes based on 31 December 2012 for Japan and 30 December 2012 for the US. The scenario seed is `202612144` and its weekly CSV has SHA-256 `9b0ea8bdcaa6af3f4b6d30e30201571122fb5bf49de444375acfb5933decf107`. The staged outcome panel is unnecessary. [Original scenario recipe](2026-12-15_will_pilot_four_unit_recovery.md#reproduction) · [Isolated input format](../environments/pilot-profile/README.md#use-isolated-retained-observations)

```sh
OPENBLAS_NUM_THREADS=1 julia --startup-file=no --threads=2 --project=environments/pilot-profile - \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$SCENARIO" "$TEACHER_FIT" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_null_refit.jl"))
BLAS.set_num_threads(1)
demo, training_csv, tuning_csv, weather, scenario, teacher_fit = ARGS
inputs = fit_observations(RetainedObservationFiles(demo, training_csv, tuning_csv),
                          "baseline", IDS; tuning=true)
panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather), 0, IDS; tuning=true)
draws, record = load_null_replicates(scenario, 9:9; teacher_variant="shared_neural")
teacher = recovery_teacher(teacher_fit, record, panel, ref)
draw = substitute_null_observations(panel, draws[9])
variant = "shared_neural"
hidden_units, l2_penalty = teacher.hidden_units, teacher.l2_penalty
complete = training_fit_panel(draw, variant; hidden_units, reference=ref.standardised)
training = training_fit_panel(recovery_training_row.(draw), variant;
                              hidden_units, reference=ref.standardised)
fit, _ = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
                                    starts=8, iterations=1000, l2_penalty)
nweights = 4hidden_units
nlocations = length(training)
function decode(z)
    locals = [decode_local(view(z, nweights + 4i - 3:nweights + 4i)) for i in 1:nlocations]
    shape = exp(bounded(z[nweights + 4nlocations + 1], log.(JAPAN_SHAPE_BOUNDS)...))
    concentration = exp(bounded(z[end], log.(KAPPA_BOUNDS)...))
    return (; weights=z[1:nweights], locals, shape, concentration)
end
objective(z) = training_objective(training, decode(z), true; l2_penalty)
gradient(z) = ForwardDiff.gradient(objective, z,
    ForwardDiff.GradientConfig(objective, z, ForwardDiff.Chunk{4}()))
function polish(z)
    g = gradient(z)
    maximum(abs, g) <= NULL_REFIT_GRADIENT && return z
    hessian = Symmetric(ForwardDiff.hessian(objective, z))
    step = hessian \ g
    for k in 0:8
        candidate = z - 2.0^(-k) * step
        if objective(candidate) <= objective(z) + 1e-8 &&
           maximum(abs, gradient(candidate)) <= NULL_REFIT_GRADIENT
            return candidate
        end
    end
    return z
end
for (stage, z) in (("replay", fit.z), ("polish", polish(fit.z)))
    @show stage objective(z) maximum(abs, gradient(z))
    foreach(println, recovery_scores(complete, decode(z), variant;
                                     teacher_responses=teacher.responses))
end
JULIA
```

Compare the tuning scores on 52 complete weeks per location and the centered response RMSE on the same 1,461 training-weather days per location. Award a score win to the largest log score and a recovery win to the smallest centered RMSE. For each draw, take the best neural gain over both simple comparators in each country and keep the smaller of those two gains. The replay checked population balance and recovered the training objective from its weekly masses and penalty within `1e-6` log units. Documentation and diff checks passed.

Run: 2026-12-17 01:00
