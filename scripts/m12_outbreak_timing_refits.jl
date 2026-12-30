#!/usr/bin/env julia
# Two simulated neighbouring prefectures. No observations or weather files are read.
include("pilot_training_fit.jl")
using RSVSeasonality: PROVISIONAL_OUTBREAK_RULE, remove_hot_humid_rise

const FIRST_WEEK = Date(2013, 6, 3)
const WEEKS = 156
const YEARS = 2014:2015
const OBSERVATION_SEED = 20261230
const BLOCK_SEED = 20261231
const BLOCK_WEEKS = 8
const STARTS = 4
const ITERATIONS = 250
const WIDTH = 2
const PENALTY = 0.1
const SENTINEL_SHAPE = 12.0
const TEACHER = [1.45 1.10 -1.35 0.32; 1.45 1.10 1.35 -0.32]

function outbreak_refit_fixture()
    days = FIRST_WEEK:Day(1):(FIRST_WEEK + Day(7WEEKS - 1))
    weeks = [t:(t + 6) for t in 1:7:length(days)]
    t = Dates.value.(days .- Date(2013, 1, 1))
    locations = (
        (id="JP-synthetic-a", population=240_000, sites=60, offset=0.0, baseline=1.75,
         opening=0.65, prehistory=4e-5, reporting=0.00055),
        (id="JP-synthetic-b", population=310_000, sites=80, offset=1.2, baseline=1.90,
         opening=0.67, prehistory=6e-5, reporting=0.00050),
    )
    weather = map(locations) do location
        phase = 2π / 365.25 .* (t .- 210 .- 5 * location.offset)
        temperature = 18 .+ location.offset .+ 9 .* cos.(phase) .+ 0.9 .* cos.(2π .* t ./ 58)
        humidity = 10 .+ 0.5 * location.offset .+ 5 .* cos.(phase .- 0.18) .+
                   0.8 .* sin.(2π .* t ./ 79)
        permutedims(hcat(temperature, humidity))
    end
    # Both locations contribute equally, with every training day retained in the centre.
    common_weather = hcat(weather...)
    centre = mean(common_weather; dims=2)
    scale = std(common_weather; dims=2, corrected=false)
    reference = (common_weather .- centre) ./ scale
    # An observed intermediate pair in the synthetic panel. Use this same pair for
    # every fit, with each fit's own estimated log effect at that weather.
    middle_days = findall((15 .<= common_weather[1, :] .<= 21) .&
                          (8 .<= common_weather[2, :] .<= 12))
    middle_day = argmin(i -> sum(abs2, view(reference, :, i)), middle_days)
    middle = common_weather[:, middle_day]
    rng = Xoshiro(OBSERVATION_SEED)
    panel = map(eachindex(locations)) do i
        location = locations[i]
        demo = constant_demography(location.population, length(days);
                                   births_per_day=0.009 * location.population / 365.25)
        row = (; location.id, days, weeks, demo, weather=weather[i],
               standardised_weather=(weather[i] .- centre) ./ scale)
        nuisance = [log(location.baseline), location.opening, log(location.prehistory),
                    log(location.reporting)]
        generating_effect = climate_response(TEACHER, row.standardised_weather, reference)
        reports, _ = local_predictions(row, [1.0], nuisance, reshape(generating_effect, 1, :))
        sites = SentinelSites(location.sites, ReportingUnknown)
        observations = [JapanObservation(sample_reports(rng, NB2(rate * location.sites, SENTINEL_SHAPE)),
                                        sites) for rate in reports]
        # The fitted NB2 shape includes its full combinatorial term in training_logmass.
        return (; row..., observations, constants=zeros(length(weeks)), nuisance)
    end
    day_index(date) = Dates.value(date - FIRST_WEEK) + 1
    years = [y => (day_index(Date(y, 1, 1)):day_index(Date(y, 12, 31))) for y in YEARS]
    fit_panel = training_fit_panel(panel, "shared_neural"; hidden_units=WIDTH, reference)
    return (; panel=fit_panel, years, reference, middle, middle_scaled=(middle .- vec(centre)) ./ vec(scale))
end

function outbreak_refit_predictions(fixture, weights, locals)
    (; panel, years, reference, middle, middle_scaled) = fixture
    parameters = reshape(weights, WIDTH, 4)
    log_effect = only(climate_response(parameters, reshape(middle_scaled, 2, 1), reference))
    cap_reference = (; temperature=middle[1], humidity=middle[2], log_effect)
    annual = Dict()
    paths = map(panel, locals) do row, nuisance
        climate = climate_response(parameters, row.standardised_weather, reference)
        capped_climate = remove_hot_humid_rise(climate, row.weather[1, :], row.weather[2, :];
                                              reference=cap_reference)
        fitted, _ = local_predictions(row, [1.0], nuisance, reshape(climate, 1, :))
        capped, _ = local_predictions(row, [1.0], nuisance, reshape(capped_climate, 1, :))
        counts = annual_outbreaks(first.(row.weeks), fitted, years; PROVISIONAL_OUTBREAK_RULE...)
        capped_counts = annual_outbreaks(first.(row.weeks), capped, years; PROVISIONAL_OUTBREAK_RULE...)
        for (full, cap) in zip(counts, capped_counts)
            annual[(row.id, full.year)] = (; fitted=full, capped=cap)
        end
        (; climate, capped_climate, fitted, capped)
    end
    return (; paths, annual)
end

function outbreak_timing_fit(fixture, weighted_panel, fit_records)
    fit, starts = unrestricted_training_fit(weighted_panel, "nb2_offset", "beta_binomial";
                                          starts=STARTS, iterations=ITERATIONS, l2_penalty=PENALTY)
    diagnostics = training_fit_diagnostics(weighted_panel, fit, LOCAL_LOWER;
                                          waning=WANING, japan_shape_fitted=true)
    diagnostics["converged"] &= isfinite(fit.score) && maximum(abs, fit.weights) < CLIMATE_GUARD
    diagnostics["starts"] = [Dict("objective" => -s.score, "gradient_maximum" => s.gradient_maximum)
                             for s in starts]
    diagnostics["draw"] = length(fit_records)
    push!(fit_records, diagnostics)
    println("Fit ", diagnostics["draw"], " accepted=", diagnostics["converged"],
            " maximum absolute gradient=", fit.gradient_maximum)
    flush(stdout)
    diagnostics["converged"] || return missing
    predictions = outbreak_refit_predictions(fixture, fit.weights, fit.locals)
    return (; predictions..., weights=[row.week_weights for row in weighted_panel])
end

peak_date(day) = FIRST_WEEK + Day(day - 1)
peak_dates(peak) = ismissing(peak.interval) ? "unavailable" : join(peak_date.(peak.interval), " to ")

function write_outbreak_timing_paths(output, panel, teacher, candidates)
    open(joinpath(output, "weekly.csv"), "w") do io
        csv(io, "draw", "location", "week_start", "sites", "sampled_reports_per_site",
            "generating_reports_per_site", "fitted_reports_per_site", "capped_reports_per_site", "likelihood_weight")
        for (draw, candidate) in enumerate(candidates)
            ismissing(candidate) && continue
            for (row, truth, fit, weights) in zip(panel, teacher.paths, candidate.paths, candidate.weights)
                for (i, week) in enumerate(row.weeks)
                    obs = row.observations[i]
                    csv(io, draw - 1, row.id, row.days[first(week)], obs.sites.network_sites,
                        obs.cases / obs.sites.network_sites, truth.fitted[i], fit.fitted[i], fit.capped[i], weights[i])
                end
            end
        end
    end
    open(joinpath(output, "climate.csv"), "w") do io
        csv(io, "draw", "location", "date", "temperature", "specific_humidity",
            "generating_log_effect", "fitted_log_effect", "capped_log_effect")
        for (draw, candidate) in enumerate(candidates)
            ismissing(candidate) && continue
            for (row, truth, fit) in zip(panel, teacher.paths, candidate.paths), i in eachindex(row.days)
                csv(io, draw - 1, row.id, row.days[i], row.weather[1, i], row.weather[2, i],
                    truth.climate[i], fit.climate[i], fit.capped_climate[i])
            end
        end
    end
end

function run_outbreak_timing_refits(output, draws)
    draws > 0 || throw(ArgumentError("draws must be positive"))
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    fixture = outbreak_refit_fixture()
    (; panel, middle) = fixture
    teacher = outbreak_refit_predictions(fixture, vec(TEACHER), [row.nuisance for row in panel])
    fit_records = Dict{String,Any}[]
    original = outbreak_timing_fit(fixture, [(; row..., week_weights=ones(Int, WEEKS)) for row in panel],
                                  fit_records)
    refits = training_week_block_refits(Xoshiro(BLOCK_SEED), panel, [[1, 2]]; block_weeks=BLOCK_WEEKS, draws) do weighted
        outbreak_timing_fit(fixture, weighted, fit_records)
    end
    annual_keys = [(row.id, year) for row in panel for year in YEARS]
    pairs = [ismissing(fit) ? missing : fit.annual for fit in refits]
    fitted_counts = [ismissing(rows) ? missing : Dict(key => rows[key].fitted for key in annual_keys)
                     for rows in pairs]
    summaries = summarize_outbreak_refits(fitted_counts, annual_keys)
    transitions = summarize_paired_outbreak_refits(pairs, annual_keys)
    for (row, pair) in zip(summaries, transitions)
        truth = teacher.annual[row.key]
        println(join(row.key, ' '), " generating ", truth.fitted.count, " → ", truth.capped.count)
        if !ismissing(original)
            whole = original.annual[row.key]
            println("  Full-data fit ", whole.fitted.count, " → ", whole.capped.count)
        end
        println("  Resampled counts ", sort(collect(row.count_frequencies); by=first),
                ", failed ", row.failed, ", unavailable counts ", row.counts_unavailable)
        for (ordinal, peak) in zip(("First", "Second"), (row.first_peak, row.second_peak))
            println("  ", ordinal, " peak: ", peak.dates_available, " dated; ", peak.dates_missing,
                    " undated; ", peak.absent, " absent; conditional dates ", peak_dates(peak))
        end
        println("  Paired counts ", sort(collect(pair.transition_frequencies); by=first),
                ", usable ", pair.pairs_available, ", cap unavailable ", pair.cap_unavailable,
                ", counts unavailable ", pair.counts_unavailable,
                ", two-to-one share over all draws ", pair.two_to_one.all_draws_bounds)
    end
    mkpath(output)
    write_outbreak_timing_paths(output, panel, teacher, [original; refits])
    record = Dict("synthetic" => true, "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
                  "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain -uno`)),
                  "julia" => string(VERSION), "script_sha256" => digest(@__FILE__),
                  "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
                  "external_inputs" => String[], "locations" => [row.id for row in panel],
                  "group" => [row.id for row in panel], "variant" => "shared_neural",
                  "hidden_units" => WIDTH, "l2_penalty" => PENALTY, "lag_days" => 0,
                  "training_start" => string(FIRST_WEEK), "training_end" => string(last(first(panel).days)),
                  "count_years" => collect(YEARS), "screen" => "all simulated complete native weeks",
                  "observation_law" => "nb2_offset", "generating_shape" => SENTINEL_SHAPE,
                  "generating_network" => collect(eachrow(TEACHER)),
                  "observation_seed" => OBSERVATION_SEED, "block_seed" => BLOCK_SEED, "optimizer_seed" => SEED,
                  "block_weeks" => BLOCK_WEEKS, "draws" => draws, "cap_temperature" => middle[1],
                  "cap_specific_humidity" => middle[2], "starts" => STARTS, "iterations" => ITERATIONS,
                  "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE, "waning" => WANING,
                  "importation_fraction" => IMPORTATION_FRACTION, "prehistory_days" => HISTORY_DAYS,
                  "threads" => Threads.nthreads(), "started_at_utc" => started, "finished_at_utc" => now(UTC),
                  "fits" => fit_records)
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: m12_outbreak_timing_refits.jl OUTPUT DRAWS")
    BLAS.set_num_threads(1)
    run_outbreak_timing_refits(ARGS[1], parse(Int, ARGS[2]))
end
