# Japan-to-US empirical weather contrast profile

**Empirical result.** The original seeded unrestricted linear and four-unit shared neural fits to Japanese surveillance gave negative warm-minus-mild contrasts on HHS Regions 1 and 5 weather. Forcing a contrast of +0.10 increased the linear training objective by 101.75 and 105.24 log units. The neural increases were 14.56 and 6.28. In all four comparisons, the positive contrast improved Hokkaido’s 2017 source log score and lowered Okinawa’s. The two source prefectures therefore gave opposite tuning preferences between the free and positive endpoints.

This advances the first M4 checklist item by adding empirical evidence on what source-country training and tuning can establish for the cross-country portion of the freeze proposal. The analysis ends after source fitting, source tuning and the weather contrast on the two US targets. The US input to the profiles is daily 2013–2016 weather. Geographic eligibility still awaits target observation rules and the owners’ decision. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Original profile design](https://github.com/will-s-hart/rsv-seasonality/pull/483)

## Design and weather support

The fit uses 207 complete 2013–2016 NESID diagnosis weeks each from Hokkaido (`JP-01`) and Okinawa (`JP-47`). The zero-lag daily renewal model uses an NB2 observation law with a paediatric sentinel-site offset and one fitted shape across the two prefectures. After fitting, each profile point advances the source states with fixed parameters and sums weekly log predictive mass across the 52 complete 2017 weeks in each prefecture, from 2 January to 31 December.

At each US region, the contrast is the difference in mean weather contribution to log reproduction between the 146 hottest days in 2013–2016 and the 146 days around the median temperature. Specific humidity stays paired with the temperature observed on each day. The source reference weights Hokkaido and Okinawa equally. Distances use the same source-standardised temperature and humidity as the fit. The benchmark is the 95th percentile of source days’ nearest-neighbour distance to source weather in other years.

| Target | Warm days beyond benchmark | Mild days beyond benchmark |
| --- | ---: | ---: |
| HHS Region 1 | 23 / 146 | 36 / 146 |
| HHS Region 5 | 14 / 146 | 19 / 146 |

Each four-unit tanh fit used L2 penalty 0.1. The original grid fixes each region’s contrast separately at −0.10, 0 and +0.10 after a single unrestricted fit per model. The eight constrained starts begin from the source fits, with the preceding grid endpoint replacing the weakest start after the first point. The original optimiser uses seed 20261209, up to 1,000 L-BFGS iterations per start and the built-in refinement when needed.

## Profile results

The objective is the negative joint training log likelihood plus the penalty. Its change is relative to the free fit of the same model. The same free endpoint gives both regions’ free contrasts, so its source scores and objective repeat. Tuning columns are sums of weekly log scores at each source location, with higher scores preferred. The maximum absolute gradient is measured in optimiser coordinates.

### Linear

| HHS region | Contrast | Training log likelihood | Penalty | Objective | Change in objective | Hokkaido score | Okinawa score | Max gradient |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 1 | Free (−0.078) | −1825.19 | 0.00 | 1825.19 | 0.00 | −462.79 | −211.00 | `9.97e-11` |
| 1 | −0.10 | −1826.84 | 0.00 | 1826.84 | +1.65 | −459.70 | −211.23 | `1.49e-4` **Fail** |
| 1 | 0.00 | −1863.68 | 0.00 | 1863.68 | +38.49 | −415.57 | −209.00 | `7.83e-5` |
| 1 | +0.10 | −1926.94 | 0.00 | 1926.94 | +101.75 | −300.97 | −221.93 | `6.06e-5` |
| 5 | Free (−0.060) | −1825.19 | 0.00 | 1825.19 | 0.00 | −462.79 | −211.00 | `9.97e-11` |
| 5 | −0.10 | −1829.97 | 0.00 | 1829.97 | +4.78 | −448.69 | −211.33 | `6.15e-11` |
| 5 | 0.00 | −1846.41 | 0.00 | 1846.41 | +21.21 | −432.94 | −208.69 | `3.65e-5` |
| 5 | +0.10 | −1930.43 | 0.00 | 1930.43 | +105.24 | −301.04 | −224.01 | `6.85e-5` |

### Shared neural

| HHS region | Contrast | Training log likelihood | Penalty | Objective | Change in objective | Hokkaido score | Okinawa score | Max gradient |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 1 | Free (−0.228) | −1661.40 | 10.93 | 1672.33 | 0.00 | −492.87 | −204.51 | `3.22e-6` |
| 1 | −0.10 | −1656.98 | 13.94 | 1670.92 | −1.42 | −448.31 | −218.43 | `2.57e-7` |
| 1 | 0.00 | −1663.37 | 13.85 | 1677.22 | +4.89 | −408.37 | −233.10 | `4.33e-6` |
| 1 | +0.10 | −1673.25 | 13.64 | 1686.90 | +14.56 | −373.28 | −247.89 | `1.29e-7` |
| 5 | Free (−0.164) | −1661.40 | 10.93 | 1672.33 | 0.00 | −492.87 | −204.51 | `3.22e-6` |
| 5 | −0.10 | −1663.34 | 11.96 | 1675.30 | +2.97 | −491.21 | −211.80 | `5.20e-5` |
| 5 | 0.00 | −1659.39 | 14.49 | 1673.88 | +1.54 | −432.64 | −220.90 | `1.23e-7` |
| 5 | +0.10 | −1665.28 | 13.34 | 1678.62 | +6.28 | −432.34 | −210.08 | `4.50e-5` |

Both linear zero-contrast fits improved the tuning score in both prefectures, with Hokkaido gains of +47.22 and +29.85 log units and Okinawa gains of +2.00 and +2.31. The zero neural fits cost 4.89 and 1.54 training objective units and split the source tuning preferences. At +0.10 the linear Hokkaido gains were +161.82 and +161.75, with Okinawa losses of 10.93 and 13.01. The neural Hokkaido gains were +119.59 and +60.52, with Okinawa losses of 43.38 and 5.56. The Japanese training and tuning criteria thus give different rankings of the tested profiles, with tuning preference depending on which source location is scored.

## Checks and limits

Thirteen of the 14 distinct fits met the original `1e-4` maximum gradient cutoff, including every zero and positive fit. The Region 1 linear −0.10 point reported `1.49e-4` and is flagged above. The script checked population balance, replayed the penalised training objective within `1e-6` and enforced fixed contrasts within `1e-9`. The run record reports eight starts for each fit.

The Region 1 neural −0.10 endpoint reached a training objective 1.42 units below the free endpoint. The three best L-BFGS endpoints before refinement spanned up to 38.43 objective units at the Region 1 linear +0.10 point. These are local endpoint comparisons from the original continuation grid. The 2017 scores evaluate the Japanese source series, and the weather-distance counts describe the target temperatures and humidities relative to the source reference. Together they describe the evidence available before a target likelihood is specified.

## Reproduction

The profile ran from the clean #483 source at `00d8059a98521c993b5ef7934cba5b3a31392b38` on Julia 1.12.7. From a checkout with that commit available, set `RSV_ARTIFACTS` to the staged pilot artifact directory and `JULIA_BIN` to a Julia 1.12.7 executable. Use Bash. [Source checkout](https://github.com/will-s-hart/rsv-seasonality/tree/00d8059a98521c993b5ef7934cba5b3a31392b38)

```bash
set -euo pipefail
work=$(mktemp -d)
git worktree add --detach "$work/source" 00d8059a98521c993b5ef7934cba5b3a31392b38
release="$RSV_ARTIFACTS/inputs/first-panel-release-bd99a425"
weather="$RSV_ARTIFACTS/inputs/measured-weather-20261207-2100/weather_daily.csv"
for split in training tuning; do
    awk -F, 'NR == 1 || $1 ~ /^JP-(01|47)$/' \
        "$release/observation-exports/temporal/$split.csv" > "$work/$split.csv"
done
cd "$work/source"
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
    "$JULIA_BIN" --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/pilot_transfer_profile.jl "$work/us" us "$release/extracted/demography" \
    "$work/training.csv" "$work/tuning.csv" "$weather"
```

The command writes `profiles.csv` and `run.toml` in `$work/us`. The run record gives the input and environment digests, settings, source order and objective and gradient for all eight starts at every fit.

The source checkout was clean. The script checked the exact regional weather pin, verified both Japanese daily demography files against their sidecars and committed source pins, and validated the native weeks in the isolated observation exports. The nearest-source distance benchmark was 0.036588 on the source-standardised scale. The command took 8 minutes 29 seconds.

| Run record item | SHA-256 |
| --- | --- |
| Profile script | `9ae952545cc6ef36ead8942cd1ddfc093230b4787b214448d963c5ef9f98dc5b` |
| Pinned environment manifest | `ac20653977175c2b06d2b7fa648e1a40a00e496060e2a4851687b4cfad3cdad0` |
| Regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Japan training export | `f95e1ff478986c679bc67b2bc77dd65910d20e81ffd6986dc2ba4bc035991f2d` |
| Japan tuning export | `7a1095677fb38c33687f2a2051f39438a573a3be5e460adc907d7bb4c69d60de` |
| Hokkaido demography | `19c57099da75843c9297be709144672f0e4df04eb9918f3e64e30561540b001f` |
| Okinawa demography | `4e6462dbd7f4293e0455982f7610ae000e848dc02374a087bd606483978064af` |
| Profile CSV | `8c01f982ffa251adf0d5b9b9484e4c46e01f3d69555bcff38f8d41e5569ddf2b` |

## Region 1 neural endpoint continuation

**Empirical result.** Releasing the Region 1 −0.10 constraint lowered the unrestricted training objective to 1668.72805, a gain of 3.60 units over the original seeded unrestricted fit and 2.19 units from the −0.10 start. The continued fit met the P8 maximum-gradient cutoff. The Region 1 and Region 5 weather contrasts stayed negative. This diagnostic advances the first M4 checklist item by showing how the unrestricted reference affects the Japanese tuning comparison in the cross-country freeze proposal.

The original #527 optimiser state was unavailable, so the diagnostic replayed the two fits that produced the starting point. The replay used the original #483 source and the original eight starts for the four-unit zero-lag shared neural model with L2 0.1. It reproduced the seeded free fit and the Region 1 −0.10 fit on the 207 complete 2013–2016 weeks per prefecture. As in the original grid, the start for continuation used the constrained fit’s projected physical weights in place of the raw optimiser weights, with its local parameters and NB2 shape carried through unchanged. Both US regions supplied only 2013–2016 weather for the contrasts.

| Endpoint | Training objective | Max unrestricted gradient | Region 1 contrast | Region 5 contrast | Hokkaido 2017 log score | Okinawa 2017 log score |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Original seeded free fit | 1672.33258 | `3.22e-6` | −0.228 | −0.164 | −492.87 | −204.51 |
| Region 1 −0.10 fit, with projected weights | 1670.91656 | `8.76e1` | −0.100 | −0.054 | −448.31 | −218.43 |
| Continued unrestricted fit | 1668.72805 | `9.35e-5` | −0.196 | −0.120 | −486.38 | −210.46 |

The objective replay at the projected start agreed with the constrained objective within `1e-6`, and its Region 1 contrast agreed with −0.10 within `1e-9`. The same parameters had a maximum constrained gradient of `2.57e-7`. The continued fit improved Hokkaido’s score by 6.49 and lowered Okinawa’s by 5.94 relative to the seeded unrestricted fit. Every comparison used the same 52 complete native 2017 weeks per prefecture, from 2 January to 31 December. The replay checked population balance and the training likelihood plus penalty against the objective.

| HHS region | Saved neural constraint | Published training objective | Rise above continued free fit |
| --- | ---: | ---: | ---: |
| 1 | 0.00 | 1677.22 | ≈8.49 |
| 1 | +0.10 | 1686.90 | ≈18.17 |
| 5 | 0.00 | 1673.88 | ≈5.15 |
| 5 | +0.10 | 1678.62 | ≈9.89 |

The contrasts in this table use the original fixed endpoints and their published precision. The continued reference leaves both +0.10 fits ahead in Hokkaido. In Okinawa, the saved Region 1 +0.10 point remains behind by about 37.43 log units, and the saved Region 5 +0.10 point is now ahead by about 0.38. This single-start diagnostic establishes a better local unrestricted endpoint and leaves the full profile surface unresolved. Torkel can assess which local endpoints to use when interpreting the freeze evidence.

### Reproduce the single continuation

From a checkout with the pinned #483 commit available, set `RSV_ARTIFACTS` to the staged pilot artifact directory and `JULIA_BIN` to a Julia 1.12.7 executable. The command writes the input and environment digests, original and continued fit diagnostics, and matched source week keys to `$work/endpoint/run.toml`.

```bash
set -euo pipefail
work=$(mktemp -d)
git worktree add --detach "$work/source" 00d8059a98521c993b5ef7934cba5b3a31392b38
release="$RSV_ARTIFACTS/inputs/first-panel-release-bd99a425"
weather="$RSV_ARTIFACTS/inputs/measured-weather-20261207-2100/weather_daily.csv"
for split in training tuning; do
    awk -F, 'NR == 1 || $1 ~ /^JP-(01|47)$/' \
        "$release/observation-exports/temporal/$split.csv" > "$work/$split.csv"
done
cat > "$work/endpoint.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_transfer_profile.jl"))

function main(output, demography, train_csv, tune_csv, weather)
    started = now(UTC)
    BLAS.set_num_threads(1)
    data = retained_inputs("us", demography, train_csv, tune_csv, weather)
    cutoff = support_cutoff(data.reference)
    contrasts = Dict(id => target_contrast(w, data.reference, cutoff) for (id, w) in data.targets)
    region1 = contrasts["hhs1"]
    variant = "shared_neural"
    penalty = 0.1
    iterations = NULL_REFIT_ITERATIONS
    design(rows) = training_fit_panel(rows, variant; hidden_units=4, reference=data.reference)
    full = design(data.rows)
    training = design(recovery_training_row.(data.rows))
    source_keys = map(full) do row
        keys = [recovery_week_key(week) for week in row.rows if week["strict_period"] == "tune"]
        expected = [(row.id, d, d + Day(6), "tune") for d in Date(2017, 1, 2):Week(1):Date(2017, 12, 25)]
        @assert keys == expected
        keys
    end
    @assert all(row -> length(row.weeks) == 207, training)

    free, free_runs = unrestricted_training_fit(training, "nb2_offset", "beta_binomial";
        starts=NULL_REFIT_STARTS, iterations, l2_penalty=penalty)
    initial = [copy(r.z) for r in free_runs]
    initial[argmax([r.score for r in free_runs])] = copy(free.z)
    negative, negative_runs = constrained_fit(training, region1, -0.10, initial, penalty)
    @assert round(-free.score; digits=2) == 1672.33
    @assert round(-negative.score; digits=2) == 1670.92

    released = copy(negative.z)
    n = length(negative.weights)
    released[1:n] .= negative.weights
    function decode(z)
        locals = [decode_local(view(z, n+4i-3:n+4i)) for i in 1:2]
        shape = exp(bounded(z[end], log.(JAPAN_SHAPE_BOUNDS)...))
        (; weights=z[1:n], locals, shape, concentration=nothing)
    end
    objective(z) = training_objective(training, decode(z), true; l2_penalty=penalty)
    gradient(z) = maximum(abs, ForwardDiff.gradient(objective, z))
    @assert abs(objective(released) + negative.score) < 1e-6
    @assert abs(response_difference(decode(released).weights, region1) + 0.10) < 1e-9
    continued, continued_runs = fit_model(objective, decode, [released]; iterations)

    diagnostics = Dict[]
    for (label, fit, z, runs) in (("seeded_free", free, free.z, free_runs),
                                   ("region_1_minus_0_10", negative, released, negative_runs),
                                   ("continued_free", continued, continued.z, continued_runs))
        scores = recovery_scores(full, fit, variant)
        @assert [s.location_id for s in scores] == [row.id for row in full]
        @assert [s.tuning_weeks for s in scores] == length.(source_keys)
        @assert abs(-sum(s.training_log_likelihood for s in scores) +
                    penalty * sum(abs2, fit.weights) - objective(z)) < 1e-6
        @assert abs(objective(z) + fit.score) < 1e-6
        g = gradient(z)
        if label != "region_1_minus_0_10"
            @assert isapprox(g, fit.gradient_maximum; atol=1e-8, rtol=1e-5)
        end
        fixed = label == "region_1_minus_0_10"
        item = record_fit(variant, fixed ? "hhs1" : "both", fixed ? -0.10 : nothing, fit, runs)
        item["phase"] = label
        item["unrestricted_gradient_maximum"] = g
        item["optimizer_coordinates"] = z
        item["contrasts"] = Dict(id => response_difference(fit.weights, c) for (id, c) in contrasts)
        item["tuning_log_scores"] = Dict(s.location_id => s.tuning_log_score for s in scores)
        item["training_log_likelihoods"] = Dict(s.location_id => s.training_log_likelihood for s in scores)
        push!(diagnostics, item)
        println(label, " objective=", objective(z), " gradient=", g, " fit_gradient=", fit.gradient_maximum,
                " contrasts=", item["contrasts"], " scores=", item["tuning_log_scores"])
    end

    record = Dict{String,Any}("commit" => Illustration.git_commit(), "tracked_changes" => Illustration.git_dirty(),
        "julia" => string(VERSION), "threads" => Threads.nthreads(), "script_sha256" => digest(@__FILE__),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "source_locations" => [r.id for r in data.rows], "target_locations" => sort!(collect(keys(contrasts))),
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "training_weeks" => length.([r.weeks for r in training]), "tuning_weeks" => length.(source_keys),
        "tuning_week_keys" => Dict(row.id => [string(k[2], "/", k[3]) for k in ks]
                                  for (row, ks) in zip(full, source_keys)),
        "screen" => "baseline", "lag_days" => 0, "history_max" => HISTORY_MAX, "japan_law" => "nb2_offset",
        "hidden_units" => 4, "neural_l2" => penalty, "replayed_contrast" => -0.10,
        "optimizer_seed" => SEED, "replay_starts" => NULL_REFIT_STARTS, "continuation_starts" => 1,
        "maximum_iterations" => iterations, "gradient_tolerance" => NULL_REFIT_GRADIENT,
        "fit_diagnostics" => diagnostics, "started_at_utc" => started, "finished_at_utc" => now(UTC))
    merge!(record, data.metadata)
    mkdir(output)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

main(ARGS...)
JULIA
cd "$work/source"
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
    "$JULIA_BIN" --startup-file=no --threads=4 --project=environments/pilot-profile \
    "$work/endpoint.jl" "$work/endpoint" "$release/extracted/demography" \
    "$work/training.csv" "$work/tuning.csv" "$weather"
```
