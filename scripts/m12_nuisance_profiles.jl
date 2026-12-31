#!/usr/bin/env julia
# Run with --project=environments/pilot-profile. All inputs are generated here.
module M12NuisanceProfiles

include("pilot_training_fit.jl")
using RSVSeasonality: simulate_weekly_surveillance

const SIMULATION_SEED = 20261230
const START_SEED = 20261231
const TARGET = "JP-simulated"
const SUSCEPTIBLE_GRID = (0.54, 0.57, 0.60, 0.63, 0.66)
const REPORTING_GRID = (0.0004, 0.0005, 0.0006, 0.0007, 0.0008)
const HIDDEN_UNITS = 2
const START_COUNT = 3
const ITERATIONS = 500

function simulated_panel(; nweeks=104)
    rng = Xoshiro(SIMULATION_SEED)
    ndays = 7nweeks
    weeks = [i:i+6 for i in 1:7:ndays]
    locations = ((id=TARGET, first_day=Date(2014, 1, 6), population=600_000, phase=0.15,
                  reproduction=2.1, susceptible=0.60, prehistory=0.00012,
                  reporting=0.0006, dispersion=35.0),
                 (id="US-simulated", first_day=Date(2014, 1, 5), population=950_000, phase=0.45,
                  reproduction=1.8, susceptible=0.53, prehistory=0.00010,
                  reporting=0.022, dispersion=260.0))
    # Vary the two weather inputs across locations, season and year.
    weather = map(locations) do loc
        phase = [2π * (t - 1) / 365.25 + loc.phase for t in 1:ndays]
        temperature = -cos.(phase) .+ 0.14 .* sin.((1:ndays) ./ 33) .+ loc.phase
        humidity = -0.86 .* cos.(phase .- 0.28) .+ 0.21 .* cos.((1:ndays) ./ 51) .+ 0.4loc.phase
        permutedims(hcat(temperature, humidity))
    end
    combined = hcat(weather...)
    centre, scale = mean(combined; dims=2), std(combined; dims=2)
    reference = (combined .- centre) ./ scale
    weights = vec([-0.8 -0.32 -0.25 0.43; -0.25 -0.61 0.34 0.23])
    raw = map(locations, weather) do loc, weather_at_location
        days = loc.first_day .+ Day.(0:ndays-1)
        demo = constant_demography(float(loc.population), ndays; births_per_day=loc.population / (80 * 365.25))
        standardised_weather = (weather_at_location .- centre) ./ scale
        effect = climate_response(reshape(weights, :, 4), standardised_weather, reference)
        initial = InitialState(loc.susceptible * loc.population, fill(loc.prehistory * loc.population, HISTORY_DAYS))
        trajectory = simulate_renewal(MODEL, log(loc.reproduction) .+ effect, demo, initial;
                                      waning=WANING, importation=loc.population * IMPORTATION_FRACTION)
        japan = Geo.is_japan(loc.id)
        exposure = if japan
            [SentinelSites(90 + mod(i, 5), ReportingUnknown) for i in eachindex(weeks)]
        else
            [ReportedTests(PCR, 2200 + round(Int, 300cos(2π * i / 52))) for i in eachindex(weeks)]
        end
        draws = simulate_weekly_surveillance(rng, trajectory, weeks, exposure;
                    delay=japan ? DELAYS.japan : DELAYS.us, reporting_rate=loc.reporting,
                    dispersion=loc.dispersion)
        observations = getproperty.(draws, :observation)
        # The fitted Japanese NB2 law evaluates its full mass and uses no constant.
        constants = japan ? zeros(nweeks) :
            [observation_loglikelihood(obs, BinomialPositivity(0.5)) + obs.denominator.tests * log(2)
             for obs in observations]
        return (; loc.id, days, weeks, demo, standardised_weather, observations, constants,
                generating_effect=effect, generating_expectation=getproperty.(draws, :expected_count))
    end
    panel = training_fit_panel(collect(raw), "shared_neural"; hidden_units=HIDDEN_UNITS, reference)
    return (; panel, locations, generating_weights=weights, centre=vec(centre), scale=vec(scale))
end

function nuisance_profile_coordinates(decode, nweights, target, parameter, value)
    local_index = findfirst(==(parameter), LOCAL_BOUND_PARAMETERS)
    local_index in (2, 4) || throw(ArgumentError("profile opening_fraction or log_reporting_scale"))
    coordinate = nweights + 4(target - 1) + local_index
    if local_index == 2
        # These grid points must be feasible across the fitter's entire history range.
        # This keeps the other optimisation coordinates and their bounds intact.
        recovery = mean_delay(MODEL.recovery)
        remaining(history) = 1 - exp(history) * recovery
        lower = LOCAL_LOWER[2] * remaining(LOCAL_LOWER[3])
        upper = LOCAL_UPPER[2] * remaining(LOCAL_UPPER[3])
        lower <= value <= upper || throw(ArgumentError("susceptible fraction outside the range feasible for all histories"))
    else
        exp(LOCAL_LOWER[4]) <= value <= exp(LOCAL_UPPER[4]) ||
            throw(ArgumentError("reporting coefficient outside the fitted range"))
    end
    drop(z) = vcat(z[1:coordinate-1], z[coordinate+1:end])
    function pin(z)
        # Give the standard decoder a placeholder. The fixed coordinate is
        # overwritten below and occupies no dimension of the optimisation.
        fit = decode(vcat(z[1:coordinate-1], zero(eltype(z)), z[coordinate:end]))
        nuisance = fit.locals[target]
        if local_index == 2
            # nuisance[2] is the susceptible share among those not infected.
            # Set it from the current prehistory to fix S / N instead.
            nuisance[2] = value / (1 - exp(nuisance[3]) * mean_delay(MODEL.recovery))
        else
            nuisance[4] = log(value)
        end
        return fit
    end
    return (; drop, pin)
end

function profile_bound_diagnostics(panel, fit, target, parameter)
    diagnostics = training_bound_diagnostics(panel, fit, LOCAL_LOWER)
    parameter === nothing && return diagnostics
    id = panel[target].id
    if parameter == "opening_fraction"
        opening = only(d for d in diagnostics if get(d, "location_id", "") == id && d["parameter"] == parameter)
        # The history slope must keep S / N fixed. Account for the change in
        # the susceptible share among those not infected as history changes.
        nuisance = fit.locals[target]
        infected = exp(nuisance[3]) * mean_delay(MODEL.recovery)
        history = only(d for d in diagnostics if get(d, "location_id", "") == id &&
                       d["parameter"] == "log_prehistory_rate")
        slope = history["log_likelihood_derivative"] +
                opening["log_likelihood_derivative"] * nuisance[2] * infected / (1 - infected)
        merge!(history, training_bound_diagnostic("log_prehistory_rate", nuisance[3], LOCAL_LOWER[3],
                                                  LOCAL_UPPER[3], slope; location=id))
    end
    return filter(d -> (get(d, "location_id", ""), d["parameter"]) != (id, parameter), diagnostics)
end

function profile_candidate(panel, fit, target, parameter, start)
    bounds = profile_bound_diagnostics(panel, fit, target, parameter)
    series = map(panel, fit.locals) do row, nuisance
        signals, trajectory = fit_expected_reports(row, fit.weights, nuisance, true)
        population_balance_error(trajectory, row.demo) < 1e-10 || error("Population balance failed")
        week_logmass = [exact_training_mass(obs, signal, fit) for (obs, signal) in zip(row.observations, signals)]
        expected = if Geo.is_japan(row.id)
            signals
        else
            [obs.denominator.tests * conditional_test_positivity(signal, obs.denominator.tests)
             for (obs, signal) in zip(row.observations, signals)]
        end
        _, effect = model_features(view(fit.weights, row.weights), row.features)
        return (; week_logmass, expected, effect=vec(effect))
    end
    likelihood = sum(result -> sum(result.week_logmass), series)
    near_climate_guard = maximum(abs, fit.weights) >= CLIMATE_GUARD - 1e-6
    qualified = !near_climate_guard && isfinite(likelihood) && isapprox(fit.score, likelihood; atol=1e-6, rtol=0) &&
                fit.gradient_maximum <= TRAINING_GRADIENT_TOLERANCE &&
                all(d -> d["status"] != "saturated_transform" && isfinite(d["log_likelihood_derivative"]), bounds)
    return (; fit, bounds, series, likelihood, qualified, near_climate_guard, start)
end

function select_profile_point(parameter, value, candidates)
    qualified = findall(candidate -> candidate.qualified, candidates)
    maximum_likelihood(indices) = argmax(i -> candidates[i].likelihood, indices)
    highest = maximum_likelihood(eachindex(candidates))
    selected = isempty(qualified) ? highest : maximum_likelihood(qualified)
    return (; parameter, value, candidates, highest, selected)
end

function profile_refits(panel, target, decode, starts, parameter, pass; iterations)
    loss(z) = training_objective(panel, decode(z), true)
    best, endpoints = fit_model(loss, decode, last.(starts); iterations)
    names = [pass * "_best_with_polish"; first.(starts)]
    return [profile_candidate(panel, fit, target, parameter, name)
            for (fit, name) in zip([best; endpoints], names)]
end

function encode_profile_fit(fit)
    return vcat(fit.weights, encode_local.(fit.locals)...,
                unbound(log(fit.shape), log.(JAPAN_SHAPE_BOUNDS)...),
                unbound(log(fit.concentration), log.(KAPPA_BOUNDS)...))
end

function follow_profile_point(panel, target, decode, point, first_pass; iterations)
    (; parameter, value) = point
    interior = filter(c -> !c.near_climate_guard && isfinite(c.likelihood), point.candidates)
    starts = Pair{String,Vector}[]
    if !isempty(interior)
        best = argmax(c -> c.likelihood, interior)
        push!(starts, "best_interior_endpoint" => encode_profile_fit(best.fit))
    end
    qualifying = filter(first_pass) do p
        p !== point && p.candidates[p.selected].qualified && (parameter === nothing || p.parameter == parameter)
    end
    if !isempty(qualifying)
        # For the free fit use the strongest qualifying fixed fit. For a
        # fixed value use the closest qualifying neighbour on its own grid.
        neighbour = if parameter === nothing
            argmax(p -> p.candidates[p.selected].likelihood, qualifying)
        else
            scale = parameter == "log_reporting_scale" ? log : identity
            argmin(p -> abs(scale(p.value) - scale(value)), qualifying)
        end
        push!(starts, "qualifying_" * profile_name(neighbour.parameter) * "_" * string(neighbour.value) =>
                      encode_profile_fit(neighbour.candidates[neighbour.selected].fit))
    end
    isempty(starts) && return point
    if parameter !== nothing
        coords = nuisance_profile_coordinates(decode, training_weight_count(panel), target, parameter, value)
        starts = [name => coords.drop(z) for (name, z) in starts]
        decode = coords.pin
    end
    refits = profile_refits(panel, target, decode, starts, parameter, "follow_up"; iterations)
    return select_profile_point(parameter, value, vcat(point.candidates, refits))
end

function fit_profiles(panel; starts=START_COUNT, iterations=ITERATIONS)
    target = findfirst(row -> row.id == TARGET, panel)
    nweights = training_weight_count(panel)
    decode = training_decoder(nweights, length(panel), true, true)
    initial = training_starts(panel, nweights, true, true; starts, seed=START_SEED)
    seeded = ["seeded_start_$i" => z for (i, z) in enumerate(initial)]
    candidates = profile_refits(panel, target, decode, seeded, nothing, "first_pass"; iterations)
    reference = select_profile_point(nothing, nothing, candidates)
    println("Finished first pass for the unconstrained fit")
    flush(stdout)
    points = NamedTuple[reference]
    warm = reference.candidates[reference.selected].fit.z
    initial_grid = [seeded; "unconstrained_start" => warm]
    for (parameter, grid) in (("opening_fraction", SUSCEPTIBLE_GRID), ("log_reporting_scale", REPORTING_GRID))
        for value in grid
            coords = nuisance_profile_coordinates(decode, nweights, target, parameter, value)
            reduced = [name => coords.drop(z) for (name, z) in initial_grid]
            candidates = profile_refits(panel, target, coords.pin, reduced, parameter, "first_pass"; iterations)
            push!(points, select_profile_point(parameter, value, candidates))
            println("Finished first pass for ", profile_name(parameter), " = ", value)
            flush(stdout)
        end
    end
    return map(points) do point
        refit = follow_profile_point(panel, target, decode, point, points; iterations)
        selected = refit.candidates[refit.selected]
        println("Finished ", profile_name(refit.parameter), " = ", something(refit.value, "free"),
                " (", selected.likelihood, ", qualified = ", selected.qualified, ")")
        flush(stdout)
        return refit
    end
end

profile_name(parameter) = parameter === nothing ? "unconstrained" :
    parameter == "opening_fraction" ? "opening_susceptible_fraction" : "reporting_coefficient"

observed_count(obs::JapanObservation) = obs.cases
observed_count(obs::USObservation) = obs.positives
observed_exposure(obs::JapanObservation) = obs.sites.network_sites
observed_exposure(obs::USObservation) = obs.denominator.tests

function simulated_input_digest(panel)
    table = sprint() do io
        for row in panel
            for (d, date) in enumerate(row.days)
                csv(io, row.id, date, row.standardised_weather[1, d], row.standardised_weather[2, d],
                    row.demo.population[d], row.demo.population[d + 1], row.demo.births[d])
            end
            for (week, obs) in zip(row.weeks, row.observations)
                csv(io, row.id, row.days[first(week)], row.days[last(week)], observed_count(obs),
                    observed_exposure(obs))
            end
        end
    end
    return bytes2hex(sha256(table))
end

function write_profiles(output, panel, points)
    daily_file = joinpath(output, "daily.csv")
    weekly_file = joinpath(output, "weekly.csv")
    profile_file = joinpath(output, "profile.csv")
    reference_point = first(points)
    reference = reference_point.candidates[reference_point.selected]
    open(profile_file, "w") do profile
        open(weekly_file, "w") do weekly
            open(daily_file, "w") do daily
                csv(profile, "point", "profile", "fixed_value", "candidate", "start", "selected", "highest_likelihood",
                    "qualified", "near_climate_guard", "weekly_loglikelihood", "loglikelihood_minus_unconstrained", "fit_objective",
                    "max_free_gradient", "daily_log_effect_rms_change", "daily_log_effect_max_abs_change")
                csv(weekly, "point", "candidate", "location", "week_start", "week_end", "exposure",
                    "observed", "generating_expected", "fitted_expected", "loglikelihood")
                csv(daily, "point", "candidate", "location", "date", "temperature_standardised",
                    "humidity_standardised", "generating_log_climate_effect", "fitted_log_climate_effect")
                for (p, point) in enumerate(points), (i, candidate) in enumerate(point.candidates)
                    differences = [a.effect .- b.effect for (a, b) in zip(candidate.series, reference.series)]
                    effect_rms = sqrt(mean(d -> mean(abs2, d), differences))
                    max_abs = maximum(d -> maximum(abs, d), differences)
                    csv(profile, p, profile_name(point.parameter), something(point.value, ""), i, candidate.start,
                        i == point.selected, i == point.highest, candidate.qualified, candidate.near_climate_guard,
                        candidate.likelihood,
                        candidate.likelihood - reference.likelihood, -candidate.fit.score, candidate.fit.gradient_maximum,
                        effect_rms, max_abs)
                    for (row, series) in zip(panel, candidate.series)
                        for (w, week) in enumerate(row.weeks)
                            obs = row.observations[w]
                            csv(weekly, p, i, row.id, row.days[first(week)], row.days[last(week)], observed_exposure(obs),
                                observed_count(obs), row.generating_expectation[w], series.expected[w], series.week_logmass[w])
                        end
                        for (d, date) in enumerate(row.days)
                            csv(daily, p, i, row.id, date, row.standardised_weather[1, d], row.standardised_weather[2, d],
                                row.generating_effect[d], series.effect[d])
                        end
                    end
                end
            end
        end
    end
end

function candidate_record(candidate, panel)
    fit = candidate.fit
    locals = Dict(row.id => Dict("baseline_reproduction_number" => exp(nuisance[1]),
                                 "opening_susceptible_fraction" => opening_susceptible_fraction(nuisance),
                                 "daily_prehistory_fraction" => exp(nuisance[3]),
                                 "reporting_coefficient" => exp(nuisance[4]))
                  for (row, nuisance) in zip(panel, fit.locals))
    return Dict("start" => candidate.start, "iterations" => fit.iterations,
                "objective" => -fit.score, "weekly_loglikelihood" => candidate.likelihood,
                "near_climate_guard" => candidate.near_climate_guard,
                "max_free_gradient" => fit.gradient_maximum, "qualified" => candidate.qualified,
                "free_bound_diagnostics" => candidate.bounds, "weights" => fit.weights, "locations" => locals,
                "japan_nb2_shape" => fit.shape, "pcr_concentration" => fit.concentration)
end

function main(args)
    length(args) == 1 || error("Usage: m12_nuisance_profiles.jl NEW_OUTPUT_DIRECTORY")
    output = abspath(only(args))
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started = now(UTC)
    revision = readchomp(`git -C $ROOT rev-parse HEAD`)
    tracked_changes = !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`))
    simulated = simulated_panel()
    (; panel) = simulated
    points = fit_profiles(panel)
    mktempdir(mkpath(dirname(output))) do scratch
        result = mkdir(joinpath(scratch, "profiles"))
        write_profiles(result, panel, points)
        record = Dict(
            "synthetic" => true, "commit" => revision, "tracked_changes" => tracked_changes,
            "julia" => string(VERSION), "threads" => Threads.nthreads(),
            "environment_manifest_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
            "simulated_inputs_sha256" => simulated_input_digest(panel),
            "started_at_utc" => started, "finished_at_utc" => now(UTC),
            "simulation_seed" => SIMULATION_SEED, "start_seed" => START_SEED, "seeded_starts" => START_COUNT,
            "maximum_initial_iterations" => ITERATIONS, "extra_profile_start" => "first-pass selected unconstrained fit",
            "follow_up_starts" => ["best interior first-pass endpoint at the same point",
                                   "closest qualifying first-pass point on the same grid, or strongest fixed fit for the reference"],
            "target_location" => TARGET, "opening_susceptible_fraction_grid" => collect(SUSCEPTIBLE_GRID),
            "reporting_coefficient_grid" => collect(REPORTING_GRID), "lag_days" => 0,
            "variant" => "shared_neural", "hidden_units" => HIDDEN_UNITS, "l2_penalty" => 0,
            "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "daily_waning" => WANING,
            "daily_importation_fraction" => IMPORTATION_FRACTION, "prehistory_days" => HISTORY_DAYS,
            "local_lower_bounds" => LOCAL_LOWER, "local_upper_bounds" => LOCAL_UPPER,
            "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
            "climate_weight_guard" => CLIMATE_GUARD, "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE,
            "bound_position_tolerance" => BOUND_POSITION_TOLERANCE,
            "generating_weights" => simulated.generating_weights, "weather_mean" => simulated.centre,
            "weather_sd" => simulated.scale, "generating_locations" => [Dict(string(k) => v for (k, v) in pairs(loc))
                                                                         for loc in simulated.locations],
            "weeks_per_location" => length(first(panel).weeks),
            "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
            "japan_delay_mass" => DELAYS.japan.mass, "pcr_delay_mass" => DELAYS.us.mass,
            "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
            "points" => [Dict("profile" => profile_name(p.parameter), "fixed_value" => something(p.value, ""),
                              "selected_candidate" => p.selected, "highest_likelihood_candidate" => p.highest,
                              "candidates" => [candidate_record(c, panel) for c in p.candidates])
                         for p in points])
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, output)
    end
    println("Wrote ", output)
end

end

if abspath(PROGRAM_FILE) == @__FILE__
    M12NuisanceProfiles.main(ARGS)
end
