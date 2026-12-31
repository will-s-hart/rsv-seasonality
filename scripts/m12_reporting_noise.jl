#!/usr/bin/env julia
module M12ReportingNoise

using Dates, Random, Statistics, TOML
using RSVSeasonality: NB2, BetaBinomialPositivity, sample_reports, sample_positives, local_log_transmission,
    JapanObservation, USObservation, PCR, BinomialPositivity, observation_loglikelihood

include("m12_simulation_panel.jl")
using .M12SimulationPanel: ROOT, LOCAL_LOG_TRANSMISSION, REFERENCE_START, LAST_DAY, file_sha256, csv_row, write_toml
using .M12SimulationPanel.M9FittingInputs: weekly_observation
using .M12SimulationPanel.M9FittingInputs.M9BundleFormat: geography
using .M12SimulationPanel.M9FittingInputs: read_weeks

module Pilot
include("m12_simple_comparator_cv.jl")
end

const ENTRY_POINT = "scripts/m12_reporting_noise.jl"
const OMITTED_YEAR = 2017
const LAGS = (1, 2, 3, 4, 8)
const DRAW_SEEDS = 2026123101:2026123112

# With z = count / exposure, the Japanese factorial moment estimates
# E(z)^2 * (1 + 1/shape). For the US, z minus the factorial moment over
# test pairs estimates p(1-p) * concentration / (1 + concentration).
function week_moments(y, exposure, country)
    z = y / exposure
    if country == "JP"
        return (; rate=z, baseline=z / exposure, excess_scale=z * ((y - 1) / exposure))
    end
    scale = z * ((exposure - y) / (exposure - 1))
    return (; rate=z, baseline=scale / exposure, excess_scale=scale)
end

function weekly_dispersion(weeks, country)
    residual_sum = scale_sum = 0.0
    triples = 0
    for (a, b, c) in zip(weeks, Iterators.drop(weeks, 1), Iterators.drop(weeks, 2))
        all(w -> REFERENCE_START <= w.start_date <= w.end_date <= LAST_DAY &&
                 !ismissing(weekly_observation(country, w)) &&
                 w.denominator >= (country == "JP" ? 1 : 2), (a, b, c)) || continue
        b.start_date == a.start_date + Week(1) && c.start_date == b.start_date + Week(1) || continue
        lo, mid, hi = map(w -> week_moments(w.count, w.denominator, country), (a, b, c))
        residual_sum += (lo.rate - 2mid.rate + hi.rate)^2 - (lo.baseline + 4mid.baseline + hi.baseline)
        scale_sum += lo.excess_scale + 4mid.excess_scale + hi.excess_scale
        triples += 1
    end
    # Keep zero or negative excess moment estimates in the country median.
    excess = scale_sum > 0 ? residual_sum / scale_sum : missing
    return (; triples, excess)
end

function real_weekly_noise(bundle_dir, out)
    manifest = TOML.parsefile(joinpath(bundle_dir, "manifest.toml"))
    get(manifest, "schema_version", nothing) == 1 && get(manifest, "data_kind", nothing) == "empirical" ||
        error("expected the empirical M9 version 1 bundle")
    g = geography(joinpath(bundle_dir, "locations.csv"), joinpath(bundle_dir, "hhs_members.csv"))
    weeks = read_weeks(joinpath(bundle_dir, "weekly.csv"), g.ids, g.countries)
    estimates = [(; id, country=g.countries[id], weekly_dispersion(weeks[id], g.countries[id])...)
                 for id in g.ids]
    open(joinpath(out, "weekly_noise.csv"), "w") do io
        csv_row(io, "location", "country", "triples", "excess_moment_ratio")
        for row in estimates
            csv_row(io, row...)
        end
    end
    dispersions = map(("JP", "US")) do country
        rows = filter(row -> row.country == country, estimates)
        ratios = collect(skipmissing(getproperty.(rows, :excess)))
        isempty(ratios) && error("no eligible weekly noise estimates for $country")
        excess = median(ratios)
        0 < excess < (country == "JP" ? 1 : Inf) ||
            error("country median for $country does not give finite positive dispersion: $excess")
        estimate = inv(excess) - (country == "JP" ? 1 : 0)
        dispersion = round(estimate; sigdigits=2)
        triples = sum(row.triples for row in rows)
        println(country, " weekly dispersion: ", estimate, " from ", triples,
                " triples in ", length(ratios), " locations")
        (; estimate, dispersion, locations=length(ratios), triples)
    end
    return NamedTuple{(:japan, :us)}(dispersions)
end

function fitted_means(row, weights, nuisance, residual)
    features = vcat(row.features, permutedims(residual))
    signal, _ = Pilot.local_predictions(row, [weights; 1], nuisance, features; waning=Pilot.COMPARATOR_WANING)
    return if Pilot.Geo.is_japan(row.id)
        [x * obs.sites.network_sites for (x, obs) in zip(signal, row.observations)]
    else
        Pilot.comparator_renewal_expectation.(row.observations, signal)
    end
end

function pilot_calibration_inputs(demography, training, tuning, weather, source_path)
    source = TOML.parsefile(source_path)
    println("Replaying the saved four-location fit")
    flush(stdout)
    inputs = Pilot.fit_observations(Pilot.RetainedObservationFiles(demography, training, tuning),
                                    "baseline", Pilot.IDS; tuning=true)
    panel, ref = Pilot.build_pilot_panel(inputs, Pilot.Geo.read_weather(weather), 0, Pilot.IDS; tuning=true)
    digests = Dict(inputs.digests..., "weather_sha256" => file_sha256(weather),
                   "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel))
    all(get(source, k, nothing) == v for (k, v) in digests) &&
        ref.centre[:] == source["weather_mean"] && ref.scale[:] == source["weather_sd"] ||
        error("retained inputs differ from the saved comparator fit")
    fit = source["folds"][string(OMITTED_YEAR)]["linear"]
    fit["converged"] || error("saved linear-weather comparator failed its fitting checks")

    rows = map(Pilot.training_fit_panel(panel, "linear")) do full
        years = Pilot.comparator_fold(full, OMITTED_YEAR)
        row = Pilot.comparator_training_row(full, years.kept)
        params = fit["locations"][row.id]
        nuisance = Pilot.comparator_saved_local(params)
        weights = fit["weights"]
        predictions = Pilot.comparator_renewal_predictions(row, (; weights, shape=fit["japan_nb2_shape"],
                                                            concentration=fit["pcr_concentration"]), nuisance, true)
        measured = Pilot.comparator_observation.(row.observations)
        count = first.(measured)
        exposure = last.(measured)
        baseline = predictions.means
        study_days = [row.days[first(week)] for week in row.weeks]
        scale = sqrt(mean(abs2, baseline ./ exposure))
        # A pair can span missing reports if both dates are present. Its lag
        # comes from the dates, rather than from positions in the filtered file.
        index = Dict(date => i for (i, date) in enumerate(study_days))
        pairs = [[(i, index[date + Week(lag)]) for (i, date) in enumerate(study_days)
                  if haskey(index, date + Week(lag))] for lag in LAGS]
        (; row, weights, nuisance, count, exposure, baseline, study_days, scale, pairs,
           saved_log_likelihood=sum(predictions.logmasses))
    end
    likelihood = sum(p.saved_log_likelihood for p in rows)
    isapprox(likelihood, -fit["objective"]; atol=1e-6, rtol=0) ||
        error("replayed retained weeks disagree with the saved comparator likelihood")
    return (; rows, fit, digests, likelihood)
end

function lag_covariances(p, counts, reference=p.baseline)
    z = (counts .- reference) ./ p.exposure ./ p.scale
    z .-= mean(z)
    return [mean(z[i] * z[j] for (i, j) in pairs) for pairs in p.pairs]
end

function synthetic_residuals(inputs, dispersion, sd)
    return map(DRAW_SEEDS) do seed
        # Separate process and report RNGs, each pair held fixed when changing SD.
        process_rng = Xoshiro(seed)
        report_rng = Xoshiro(seed + length(DRAW_SEEDS))
        map(inputs.rows) do p
            residual = local_log_transmission(process_rng, length(p.row.days);
                                              sd, LOCAL_LOG_TRANSMISSION.correlation_days)
            means = fitted_means(p.row, p.weights, p.nuisance, residual)
            counts = if Pilot.Geo.is_japan(p.row.id)
                [sample_reports(report_rng, NB2(mu, dispersion.japan.dispersion)) for mu in means]
            else
                [sample_positives(report_rng, n, BetaBinomialPositivity(mu / n, dispersion.us.dispersion))
                 for (mu, n) in zip(means, p.exposure)]
            end
            (; means, counts, latent=lag_covariances(p, means), sampled=lag_covariances(p, counts))
        end
    end
end

function refit_synthetic(inputs, draw)
    panel = map(zip(inputs.rows, draw)) do (p, data)
        row = p.row
        if Pilot.Geo.is_japan(row.id)
            observations = [JapanObservation(y, obs.sites) for (y, obs) in zip(data.counts, row.observations)]
            # Fitting NB2 size recomputes the mass from counts and means.
            constants = row.constants
        else
            observations = [USObservation(PCR, y, obs.denominator) for (y, obs) in zip(data.counts, row.observations)]
            constants = [observation_loglikelihood(obs, BinomialPositivity(0.5)) + obs.denominator.tests * log(2)
                         for obs in observations]
        end
        (; row..., observations, constants)
    end
    lower = Pilot.training_local_lower_bounds(Pilot.COMPARATOR_R_FLOOR)
    start = vcat(inputs.fit["weights"], [Pilot.encode_local(p.nuisance, lower) for p in inputs.rows]...,
                 Pilot.unbound(log(inputs.fit["japan_nb2_shape"]), log.(Pilot.JAPAN_SHAPE_BOUNDS)...),
                 Pilot.unbound(log(inputs.fit["pcr_concentration"]), log.(Pilot.KAPPA_BOUNDS)...))
    splits = [(; kept=eachindex(row.weeks)) for row in panel]
    fit = Pilot.comparator_renewal_fit(panel, splits, "linear"; starts=[start])
    means = [p.means for p in fit.predictions]
    return (; means, diagnostics=fit.fits)
end

function compare_slow_noise(out, inputs, dispersion, amplitudes; refit)
    empirical = [lag_covariances(p, p.count) for p in inputs.rows]
    println("Simulating matched reports at log transmission SD ", amplitudes)
    flush(stdout)
    results = [(; sd, draws=synthetic_residuals(inputs, dispersion, sd)) for sd in amplitudes]
    preview = first(last(results).draws)
    refit && println("Refitting the first seeded draw at SD ", last(amplitudes))
    flush(stdout)
    checked = refit ? refit_synthetic(inputs, preview) : nothing
    after_refit = refit && checked.diagnostics["converged"] ?
        [lag_covariances(p, d.counts, means) for (p, d, means) in zip(inputs.rows, preview, checked.means)] :
        nothing
    open(joinpath(out, "slow_noise.csv"), "w") do io
        csv_row(io, "series", "log_transmission_sd", "location", "lag_weeks", "pairs", "residual_covariance")
        for (i, p) in enumerate(inputs.rows), (j, lag) in enumerate(LAGS)
            n = length(p.pairs[j])
            csv_row(io, "empirical", missing, p.row.id, lag, n, empirical[i][j])
            for (; sd, draws) in results
                csv_row(io, "synthetic_expected", sd, p.row.id, lag, n, mean(draw[i].latent[j] for draw in draws))
                csv_row(io, "synthetic_reported", sd, p.row.id, lag, n, mean(draw[i].sampled[j] for draw in draws))
            end
            if !isnothing(after_refit)
                csv_row(io, "synthetic_before_refit_single_draw", last(amplitudes), p.row.id, lag, n, preview[i].sampled[j])
                csv_row(io, "synthetic_after_refit_single_draw", last(amplitudes), p.row.id, lag, n, after_refit[i][j])
            end
        end
    end
    open(joinpath(out, "pilot_series.csv"), "w") do io
        csv_row(io, "location", "week_start", "exposure", "observed", "fitted",
                "synthetic_expected", "synthetic_reported", "synthetic_fitted")
        for (k, (p, draw)) in enumerate(zip(inputs.rows, preview)), i in eachindex(p.study_days)
            fitted = isnothing(after_refit) ? missing : checked.means[k][i]
            csv_row(io, p.row.id, p.study_days[i], p.exposure[i], p.count[i], p.baseline[i],
                    draw.means[i], draw.counts[i], fitted)
        end
    end
    open(joinpath(out, "pilot_climate_effects.csv"), "w") do io
        csv_row(io, "location", "date", "empirical_log_climate_effect", "synthetic_log_climate_effect")
        for p in inputs.rows
            dates = findall(day -> REFERENCE_START <= day < Date(OMITTED_YEAR), p.row.days)
            features = view(p.row.features, :, dates)
            empirical_effect = features' * p.weights
            empirical_effect .-= mean(empirical_effect)
            synthetic_effect = if isnothing(after_refit)
                fill(missing, length(dates))
            else
                effect = features' * checked.diagnostics["weights"]
                effect .- mean(effect)
            end
            for (i, date) in enumerate(dates)
                csv_row(io, p.row.id, p.row.days[date], empirical_effect[i], synthetic_effect[i])
            end
        end
    end
    return isnothing(checked) ? Dict() : checked.diagnostics
end

function main(args)
    refit = !isempty(args) && last(args) == "--refit"
    args = refit ? args[1:end-1] : args
    length(args) in (7, 8) ||
        error("usage: julia --project=environments/pilot-profile $ENTRY_POINT M9_BUNDLE DEMOGRAPHY_DIR TRAINING_CSV TUNING_CSV WEATHER_CSV PILOT_RUN_TOML NEW_OUTPUT [LOG_SD] [--refit]")
    bundle, demography, training, tuning, weather, source, output = abspath.(args[1:7])
    (ispath(output) || islink(output)) && error("choose a new output directory")
    amplitudes = [0.0, length(args) == 8 ? parse(Float64, args[8]) : LOCAL_LOG_TRANSMISSION.sd]
    started = now(UTC)
    mktempdir(mkpath(dirname(output))) do staging
        dispersions = real_weekly_noise(bundle, staging)
        inputs = pilot_calibration_inputs(demography, training, tuning, weather, source)
        refit_diagnostics = compare_slow_noise(staging, inputs, dispersions, amplitudes; refit)
        record = Dict(
            "data_kind" => "empirical and synthetic", "code_revision" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "uncommitted_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain`)),
            "julia_version" => string(VERSION), "environment_manifest_sha256" =>
                file_sha256(joinpath(dirname(Base.active_project()), "Manifest.toml")),
            "started_utc" => string(started), "ended_utc" => string(now(UTC)), "fit_starts" => Int(refit),
            "synthetic_refit" => refit_diagnostics,
            "input_sha256" => merge(inputs.digests, Dict("pilot_run.toml" => file_sha256(source),
                "m9/manifest.toml" => file_sha256(joinpath(bundle, "manifest.toml")),
                "m9/weekly.csv" => file_sha256(joinpath(bundle, "weekly.csv")))),
            "command" => "julia --startup-file=no --project=environments/pilot-profile $ENTRY_POINT \"\$M9_BUNDLE\" \"\$DEMOGRAPHY\" \"\$TRAINING\" \"\$TUNING\" \"\$WEATHER\" \"\$PILOT_RUN\" \"\$OUTPUT\" " *
                string(last(amplitudes)) * (refit ? " --refit" : ""),
            "weekly_sampling" => "country median of within-location excess moment ratios on complete consecutive triples",
            "weekly_noise" => Dict(string(k) => Dict(string(name) => v for (name, v) in pairs(stat))
                                   for (k, stat) in pairs(dispersions)),
            "pilot_comparator" => "linear temperature and specific humidity, held-in weeks of the 2017 omission fit",
            "pilot_training_log_likelihood" => inputs.likelihood,
            "pilot_fit_gradient_maximum" => inputs.fit["gradient_maximum"],
            "log_transmission_sd" => amplitudes, "correlation_days" => LOCAL_LOG_TRANSMISSION.correlation_days,
            "rng" => "Xoshiro", "process_seeds" => collect(DRAW_SEEDS),
            "report_seeds" => collect(DRAW_SEEDS) .+ length(DRAW_SEEDS),
            "covariance_lags_weeks" => collect(LAGS),
            "locations" => [p.row.id for p in inputs.rows],
            "output_sha256" => Dict(name => file_sha256(joinpath(staging, name))
                                    for name in ("weekly_noise.csv", "slow_noise.csv", "pilot_series.csv",
                                                 "pilot_climate_effects.csv")),
        )
        write_toml(joinpath(staging, "run.toml"), record)
        mv(staging, output)
    end
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    M12ReportingNoise.main(ARGS)
end
