# One simulated fit on the study weather for Figures 2 and 3.
include("m10_synthetic.jl")
include("m12_simulation_panel.jl")
include("m12_simulation_outbreaks.jl")
include("m12_humidity_contrast_support.jl")

using RSVSeasonality: climate_rises, outbreak_years, seasonal_outbreaks,
    _outbreak_observed_activity, remove_hot_humid_rise, second_outbreak_scenarios,
    simulation_climate_effect

const FIGURE_SCENARIO = :moderate_nonmonotonic
const FIGURE_SEED = 202612311900
const FIGURE_DRAW = "figures-two-three"
const FIGURE_FIXED_IMMUNITY_DAYS = 300
const FIGURE_SCRIPT = "scripts/m13_figure_example.jl"

function figure_simulation(bundle_dir, output)
    s = M12SimulationPanel
    bundle = s.read_m9_bundle(bundle_dir)
    length(bundle.locations) == 57 || error("expected the full study panel")
    draw = (; simulation_id=FIGURE_DRAW, seed=FIGURE_SEED, reporting=:constant)
    pins = Dict(name => joinpath(ROOT, s.PILOT_PINS, name) for name in ("parameters.toml", "run.toml"))
    settings = TOML.parsefile(pins["run.toml"])
    panel = s.generating_inputs(bundle, FIGURE_SCENARIO, TOML.parsefile(pins["parameters.toml"]), settings;
        process_seed=s.transmission_seed(draw.seed))
    manifest_path = joinpath(bundle_dir, "manifest.toml")
    manifest = TOML.parsefile(manifest_path)
    input_digests = merge(Dict("m9/$name" => hash for (name, hash) in manifest["files"]),
        Dict("m9/manifest.toml" => digest(manifest_path)),
        Dict("$(s.PILOT_PINS)/$name" => digest(path) for (name, path) in pins))
    revision = readchomp(`git -C $ROOT rev-parse HEAD`)
    command = "julia --project=environments/pilot-profile $FIGURE_SCRIPT fit \"\$M9_BUNDLE\" \"\$FIT_DIR\""
    started = now(UTC)
    mkdir(output)
    draws = [draw]
    s.write_simulation(output, panel, draws)
    s.write_manifests(output, bundle_dir, manifest, draws, revision, command)
    record = s.run_record(output, panel, draws, FIGURE_SCENARIO, :figure_example, 1, started,
                          revision, command, input_digests, settings)
    s.write_toml(joinpath(output, "run.toml"), record)
    return joinpath(output, FIGURE_DRAW)
end

function figure_problem(bundle; immunity_days=nothing)
    bundle.data_kind == "synthetic" || error("the figure example requires simulated surveillance")
    return m10_problem(m10_inputs(bundle.locations).panel, ClimateNetwork(); immunity_days)
end

# The generic start pushed local baselines towards their bounds. For this
# worked example start those local parameters at the known generating values
# and use the ordinary seeded start for the network and shared parameters.
function figure_start(problem, simulation_record; climate_start=nothing)
    start = only(m10_starts(problem; starts=1))
    if !isnothing(climate_start)
        start[1:problem.nweights] .= climate_start
    end
    lower = training_local_lower_bounds(0.5)
    for (i, row) in enumerate(problem.panel)
        country = simulation_record["country_parameters"][row.country_code]
        location = simulation_record["location_parameters"][row.id]
        nuisance = [country["log_baseline"], country["susceptible_fraction"],
                    log(country["prehistory_fraction"]), log(location["reporting_scale"])]
        start[problem.nweights + 4i - 3:problem.nweights + 4i] .= encode_local(nuisance, lower)
    end
    return start
end

function fit_figure_draw(output, started; immunity_days=nothing, earlier_fit=nothing)
    simulation = joinpath(output, "simulation")
    simulation_record_path = joinpath(simulation, "run.toml")
    simulation_sha256 = digest(simulation_record_path)
    problem = figure_problem(read_m9_bundle(joinpath(simulation, FIGURE_DRAW)); immunity_days)
    climate_start = nothing
    if !isnothing(earlier_fit)
        earlier = TOML.parsefile(earlier_fit)
        earlier["simulation_run_sha256"] == simulation_sha256 ||
            error("the simulation does not match the earlier fit")
        climate_start = earlier["models"]["free"]["coordinates"][1:problem.nweights]
    end
    starts, iterations = 1, 600
    @info "Fitting simulated surveillance" locations=length(problem.panel) weeks=sum(r -> length(r.weeks), problem.panel)
    elapsed = @elapsed begin
        initial = figure_start(problem, TOML.parsefile(simulation_record_path); climate_start)
        initial_objective = problem(initial)
        result = m10_fit(problem; starts, iterations, initial=[initial])
    end
    record = m10_record(problem.panel, started, starts, iterations)
    record["synthetic"] = true
    record["elapsed_seconds"] = elapsed
    record["finished_at_utc"] = now(UTC)
    record["simulation_run_sha256"] = simulation_sha256
    record["initial_local_parameters"] = "generating values"
    if !isnothing(earlier_fit)
        record["initial_climate_fit_sha256"] = digest(earlier_fit)
    end
    record["initial_coordinates"] = initial
    record["initial_objective"] = initial_objective
    record["models"]["free"] = merge(result.diagnostics, Dict("coordinates" => result.fit.z,
        "log_likelihood" => result.loglikelihood))
    M12SimulationPanel.write_toml(joinpath(output, "run.toml"), record)
    @info "Finished example fit" elapsed gradient=result.fit.gradient_maximum convergence=result.diagnostics["converged"]
    return nothing
end

function fit_figure_example(bundle, output)
    ispath(output) && error("choose a fresh fit output directory")
    mkdir(output)
    started = now(UTC)
    figure_simulation(abspath(bundle), joinpath(output, "simulation"))
    return fit_figure_draw(output, started)
end

function refit_figure_example(fitdir, output)
    ispath(output) && error("choose a fresh fit output directory")
    mkdir(output)
    started = now(UTC)
    cp(joinpath(fitdir, "simulation"), joinpath(output, "simulation"))
    return fit_figure_draw(output, started; immunity_days=FIGURE_FIXED_IMMUNITY_DAYS,
                           earlier_fit=joinpath(fitdir, "run.toml"))
end

# Use the population-weighted member-days in each observed weather cell.
# The inputs are already standardised with the same training weather as each fit.
function write_figure_climate(io, panel, surface, generating_record)
    csv_row = M12SimulationPanel.csv_row
    csv_row(io, "series", "temperature_c", "humidity_g_kg", "multiplier", "lower", "upper")
    cells = Dict{Tuple{Int,Int},Tuple{Float64,Float64,Float64}}()
    centre = generating_record["log_climate_centre"]
    multiplier = generating_record["climate_multipliers"]["moderate_multiplier"]
    for row in panel
        scale = row.scale
        climate = row.features.panel.rows[row.features.index]
        for member in axes(climate.weather, 1)
            weather = view(climate.weather, member, climate.reference_days)
            coordinates = reduce(hcat, collect.(weather))
            truth = simulation_climate_effect(FIGURE_SCENARIO, coordinates;
                moderate_multiplier=multiplier)
            for (day, effect, x) in zip(climate.reference_days, truth, weather)
                t, q = map((v, s) -> v * s.sd + s.centre, x, scale)
                key = (2floor(Int, t / 2), floor(Int, q))
                n, f, g = get(cells, key, (0.0, 0.0, 0.0))
                weight = climate.shares[member, day] / length(climate.reference_days)
                cells[key] = (n + weight, f + weight * surface(x), g + weight * (effect - centre))
            end
        end
    end
    for ((t, q), (weight, fitted, truth)) in sort!(collect(cells); by=first)
        csv_row(io, "Shared network", t, q, exp(fitted / weight), missing, missing)
        csv_row(io, "Generating effect", t, q, exp(truth / weight), missing, missing)
    end
end

# Compare the response at the exact endpoint weather, using the same support
# for the fit and the generating effect. The multiplier ratio cancels centring.
function write_figure_humidity(output, draw, scale, surface, generating_record)
    h = M12HumidityContrastSupport
    csv_row = M12SimulationPanel.csv_row
    dates = h.DATES
    year_indices = [findall(date -> year(date) == y, dates) for y in unique(year.(dates))]
    coverage = [row for loc in h.location_weather(draw)
                for row in h.location_humidity_contrasts(loc, year_indices)]
    support = Dict{Tuple{Int,Int},Vector{String}}()
    open(joinpath(output, "humidity-location-support.csv"), "w") do io
        csv_row(io, "location_id", "country_code", "temperature_c", "lower_humidity_g_kg",
                "upper_humidity_g_kg", "paired_years", "supported")
        for row in coverage
            t, q = row.temperature_c, row.lower_humidity_g_kg
            csv_row(io, row.location, row.country, t, q, q + 1, row.paired_years, row.supported)
            row.supported && push!(get!(() -> String[], support, (t, q)), row.country)
        end
    end
    multiplier = generating_record["climate_multipliers"]["moderate_multiplier"]
    standardised(t, q) = map((x, s) -> (x - s.centre) / s.sd, (t, q), scale)
    open(joinpath(output, "humidity-contrasts.csv"), "w") do io
        csv_row(io, "series", "temperature_c", "lower_humidity_g_kg", "upper_humidity_g_kg",
                "change_percent", "lower", "upper", "prefectures", "hhs_regions")
        for ((t, q), countries) in sort!(collect(support); by=first)
            lower, upper = standardised(t, q), standardised(t, q + 1)
            fitted = surface(upper) - surface(lower)
            truth = simulation_climate_effect(FIGURE_SCENARIO, [lower[1] upper[1]; lower[2] upper[2]];
                                              moderate_multiplier=multiplier)
            japan, us = count(==("JP"), countries), count(==("US"), countries)
            csv_row(io, "Shared network", t, q, q + 1, 100expm1(fitted), missing, missing, japan, us)
            csv_row(io, "Generating effect", t, q, q + 1, 100expm1(truth[2] - truth[1]),
                    missing, missing, japan, us)
        end
    end
end

function figure_weeks(location, row)
    weeks = filter(w -> Date(2013, 1, 1) <= w.start_date <= w.end_date <= last(row.days), location.weeks)
    observations = [weekly_observation(location, w) for w in weeks]
    return weeks, observations
end

function figure_scenarios(row, nuisance, waning, surface, reference)
    population = first(row.demo.population)
    initial = InitialState(opening_susceptible_fraction(nuisance) * population,
                           fill(exp(nuisance[3]) * population, HISTORY_DAYS))
    climate = row.features.panel.rows[row.features.index]
    members = map(surface, climate.weather)
    capped_climate = ismissing(reference) ? missing :
        remove_hot_humid_rise(members, first.(climate.weather), last.(climate.weather), climate.shares;
                              reference)
    effects = vec(sum(members .* climate.shares; dims=1))
    delay = training_is_japan(row) ? DELAYS.japan : DELAYS.us
    # From the fitted opening to the end of four annual cycles. Match the
    # closing incidence to the fitted prehistory at the same seasonal phase.
    calibration_days = Dates.value(first(row.days) + Year(4) - first(row.days))
    return second_outbreak_scenarios(MODEL, row.demo, initial, delay;
        log_baseline=nuisance[1], climate=effects, monotonic_climate=missing, capped_climate,
        calibration_days, waning, importation=IMPORTATION_FRACTION * population, ascertainment=exp(nuisance[4]))
end

function write_figure_location(files, location, row, fit, offset, nuisance, response, waning,
                               surface, reference, expected)
    csv_row = M12SimulationPanel.csv_row
    weeks, observations = figure_weeks(location, row)
    starts = [first(w.days) for w in weeks]
    native_years = [w.source_week_year => first(w.days) for (i, w) in enumerate(location.weeks)
                    if i == 1 || location.weeks[i - 1].source_week_year != w.source_week_year]
    reported = [ismissing(o) ? missing : _outbreak_observed_activity(o) for o in observations]
    years = outbreak_years(starts, reported, native_years)
    runs = figure_scenarios(row, nuisance, waning, surface, reference)
    generating = [ismissing(o) ? missing :
        expected[(row.id, w.start_date)] / w.denominator for (w, o) in zip(weeks, observations)]
    id, country = row.id, row.country_code
    firstday = first(row.days)
    for (scenario, trajectory) in pairs(runs)
        ismissing(trajectory) && continue
        for d in eachindex(row.days)
            row.days[d] >= Date(2013, 1, 1) || continue
            csv_row(files.daily, id, scenario, row.days[d], trajectory.effective_reproduction[d],
                    trajectory.susceptible_fraction[d], missing, missing, missing, missing)
        end
    end
    expected_activity = map(runs) do trajectory
        ismissing(trajectory) && return fill(missing, length(weeks))
        signal = weekly_totals(trajectory.daily_reports, getproperty.(weeks, :days))
        return map(signal, observations) do total, obs
            ismissing(obs) && return missing
            return country == "JP" ? total : conditional_test_positivity(total, obs.denominator.tests)
        end
    end
    # Check the reconstructed fitted observation path against the same path used by the optimiser.
    means, _ = fit_expected_reports(row, fit.weights, nuisance, offset; waning, response)
    expected_fit = map(means, row.observations) do count, obs
        return country == "JP" ? count / obs.sites.network_sites :
                                 conditional_test_positivity(count, obs.denominator.tests)
    end
    isapprox(collect(skipmissing(expected_activity.fitted)), expected_fit; rtol=1e-10) ||
        error("reconstructed fitted surveillance disagrees for $id")
    for (scenario, activity) in pairs((; reported, generating, expected_activity...))
        for (week, value) in zip(weeks, activity)
            csv_row(files.weekly, id, country, scenario, week.start_date + Day(3), value, missing, missing)
        end
        counts = seasonal_outbreaks(starts, activity, years)
        for ((year, days), count) in zip(years, counts)
            start, stop = ismissing(days) ? (missing, missing) :
                (firstday + Day(first(days) - 1), firstday + Day(last(days) - 1))
            csv_row(files.annual, id, country, scenario, year, start, stop, count.count, missing, missing)
            ismissing(count.peaks) && continue
            for (number, peak) in enumerate(count.peaks)
                csv_row(files.peaks, id, country, scenario, year, number,
                        firstday + Day(peak.midpoint - 1), peak.height, missing, missing)
            end
        end
    end
end

function export_figure_example(fitdir, output)
    ispath(output) && error("choose a fresh summary output directory")
    fit_record = TOML.parsefile(joinpath(fitdir, "run.toml"))
    fit_record["synthetic"] || error("expected a simulated fit")
    simulation = joinpath(fitdir, "simulation")
    sim_record_path = joinpath(simulation, "run.toml")
    sim_digest = digest(sim_record_path)
    sim_digest == fit_record["simulation_run_sha256"] || error("the simulation does not match the saved fit")
    sim_record = TOML.parsefile(sim_record_path)
    draw = joinpath(simulation, FIGURE_DRAW)
    bundle = read_m9_bundle(draw)
    endpoint = fit_record["models"]["free"]
    immunity_days = endpoint["immunity_estimated"] ? nothing : endpoint["immunity_days"]
    problem = figure_problem(bundle; immunity_days)
    fit = problem.decode(endpoint["coordinates"])
    waning = fitted_waning(fit, problem.settings.waning)
    features = first(problem.panel).features
    response = training_response(fit.weights, features)
    surface(x) = features.surface(fit.weights, x) - response.centre
    contrasts = climate_rises(surface, features.panel.rows)
    middle = contrasts.estimates[2]
    reference = ismissing(middle) ? missing : (; temperature=0, humidity=0, log_effect=middle)
    expected = M12SimulationOutbreaks.read_expected_counts(joinpath(simulation, "weekly_truth.csv"),
        FIGURE_DRAW, Dict(r.id => r.weeks for r in bundle.locations))

    mkdir(output)
    open(joinpath(output, "locations.csv"), "w") do io
        csv_row = M12SimulationPanel.csv_row
        csv_row(io, "location_id", "location_name")
        for location in bundle.locations
            csv_row(io, location.id, location.name)
        end
    end
    open(joinpath(output, "climate.csv"), "w") do io
        write_figure_climate(io, problem.panel, surface, sim_record)
    end
    write_figure_humidity(output, draw, features.panel.scale, surface, sim_record)
    headers = (;
        daily="location_id,scenario,date,effective_r,susceptible,r_lower,r_upper,s_lower,s_upper",
        weekly="location_id,country_code,scenario,date,activity,lower,upper",
        annual="location_id,country_code,scenario,year,start_date,end_date,count,lower,upper",
        peaks="location_id,country_code,scenario,year,peak_number,date,height,lower_date,upper_date")
    files = map(keys(headers)) do name
        open(joinpath(output, "$name.csv"), "w")
    end
    try
        foreach(println, files, values(headers))
        streams = NamedTuple{keys(headers)}(files)
        for (location, row, nuisance) in zip(bundle.locations, problem.panel, fit.locals)
            location.id == row.id || error("locations are out of order")
            write_figure_location(streams, location, row, fit, problem.offset, nuisance, response, waning,
                                  surface, reference, expected)
        end
    finally
        foreach(close, files)
    end
    record = Dict("data_kind" => "synthetic", "fit_sha256" => digest(joinpath(fitdir, "run.toml")),
        "simulation_sha256" => sim_digest,
        "code_revision" => readchomp(`git -C $ROOT rev-parse HEAD`), "exported_at_utc" => now(UTC),
        "weather_cell_width" => [2, 1], "fixed_susceptibility_calibration_years" => 4,
        "cap_reference_supported" => !ismissing(reference),
        "cap_reference_temperature_c" => first(features.panel.scale).centre,
        "cap_reference_humidity_g_kg" => last(features.panel.scale).centre,
        "csv_sha256" => Dict(name => digest(joinpath(output, name)) for name in readdir(output)))
    M12SimulationPanel.write_toml(joinpath(output, "run.toml"), record)
    return nothing
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 3 || error(
        "usage: $FIGURE_SCRIPT fit M9_BUNDLE NEW_FIT_DIR | refit FIT_DIR NEW_FIT_DIR | export FIT_DIR NEW_SUMMARY_DIR")
    BLAS.set_num_threads(1)
    if first(ARGS) == "fit"
        fit_figure_example(ARGS[2:3]...)
    elseif first(ARGS) == "refit"
        refit_figure_example(ARGS[2:3]...)
    elseif first(ARGS) == "export"
        export_figure_example(ARGS[2:3]...)
    else
        error("choose fit, refit or export")
    end
end
