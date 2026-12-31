module M12SimulationPanel

using Dates, Random, RSVSeasonality, TOML
using RSVSeasonality: observation_draws, simulation_climate_effect, simulation_climate_centre,
    simulation_transmission, local_log_transmission
using SHA: sha256
using Statistics: median

include("read_m9_bundle.jl")
include("m9_weather_reference.jl")
include("m12_simulate_surveillance.jl")
using .M9FittingInputs
using .M9FittingInputs.M9BundleFormat: LAST_DAY, WEATHER_FIELDS, WEEKLY_COLUMNS, day_index, region_order
using .M12SurveillanceSimulation: simulate_surveillance

const ROOT = dirname(@__DIR__)
const ENTRY_POINT = "scripts/m12_simulation_panel.jl"
const PILOT_PINS = "data/pilots/m5-blind/fits/temporal/linear"
const WEATHER_COORDINATES = Symbol.(WEATHER_FIELDS)
const DONORS = ("JP" => ("JP-01", "JP-47"), "US" => ("hhs1", "hhs5"))
const REPORTING_AMPLITUDE = log(2) / 2
const REPORTING_OFFSET_SEED = 11
const REFERENCE_START = Date(2013, 1, 1)
const CALENDAR_PERIOD = 365.25
const CALENDAR_AMPLITUDES = (log(1.10), log(1.15))
const CLIMATE_MULTIPLIERS = (; monotonic_multiplier=1.20, rainfall_multiplier=1.10,
                              moderate_multiplier=1.20, interaction_multiplier=1.05,
                              warm_peak_multiplier=1.20)
const JAPAN_BASELINE_MULTIPLIER = 1.18
# Estimated from training-period surveillance by scripts/m12_reporting_noise.jl.
const WEEKLY_REPORT_DISPERSION = (japan=54.0, us=1800.0)
const LOCAL_LOG_TRANSMISSION = (sd=0.12, correlation_days=28)

const SHIKOKU = only(fold.targets for fold in geographic_folds() if fold.id == :shikoku)
const COPIED_TABLES = ("locations.csv", "hhs_members.csv", "weather_daily.csv",
                       "state_population_daily.csv", "demography_daily.csv", "coverage.csv")

# Observation seeds are positive Ints. The high bit reserves a separate
# namespace for transmission, shared across reporting variants of one replicate.
transmission_seed(observation_seed) = UInt64(observation_seed) | (UInt64(1) << 63)

function reporting_offsets(locations)
    rng = Xoshiro(REPORTING_OFFSET_SEED)
    offsets = Dict{String, typeof(REPORTING_AMPLITUDE)}()
    for (country, _) in DONORS
        ids = sort!([loc.id for loc in locations if loc.country_code == country]; by=region_order)
        n = length(ids)
        values = n <= 1 ? zeros(n) : collect(range(-REPORTING_AMPLITUDE, REPORTING_AMPLITUDE; length=n))
        merge!(offsets, Dict(zip(ids, shuffle!(rng, values))))
    end
    return offsets
end

function pcr_median(location)
    tests = [week.denominator for week in location.weeks
             if REFERENCE_START <= week.start_date <= week.end_date <= LAST_DAY && !ismissing(week.denominator) && week.denominator > 0]
    isempty(tests) && error("no positive PCR test exposure in complete analysis weeks for $(location.id)")
    return median(tests)
end

function country_parameters(parameters, populations, pcr_medians)
    return Dict(map(DONORS) do (country, ids)
        fitted = [parameters["locations"][id] for id in ids]
        function donor_coefficient((id, fit))
            volume = country == "JP" ? 1 : pcr_medians[id]
            return fit["reporting_scale"] * populations[id] / volume
        end
        settings = (;
            log_baseline=mean(fit -> fit["log_intercept"], fitted),
            susceptible_fraction=mean(fit -> fit["opening_susceptible_fraction"], fitted),
            prehistory_fraction=mean(fit -> fit["daily_prehistory_fraction"], fitted),
            reporting_coefficient=exp(mean(item -> log(donor_coefficient(item)), zip(ids, fitted))),
        )
        return country => settings
    end)
end

function weather_matrices(location)
    function matrix(field)
        columns = [getproperty(member, field) for member in location.members]
        all(column -> all(x -> !ismissing(x) && isfinite(x), column), columns) ||
            error("missing or nonfinite $field for $(location.id)")
        return hcat(collect.(skipmissing.(columns))...)
    end
    physical = NamedTuple{WEATHER_COORDINATES}(map(matrix, WEATHER_COORDINATES))
    return (; physical..., shares=matrix(:population_share))
end

function raw_climate_effect(scenario, weather, reference)
    members = [permutedims(hcat([((getproperty(weather, field)[:, member] .- ref.centre) ./ ref.sd)
                                  for (field, ref) in pairs(reference)]...))
               for member in axes(weather.shares, 2)]
    return simulation_climate_effect(scenario, members, permutedims(weather.shares);
                                     CLIMATE_MULTIPLIERS...)
end

calendar_phase(date) = 2π * Dates.value(date - REFERENCE_START) / CALENDAR_PERIOD

function baseline_change_date(location)
    year = location.id in SHIKOKU ? 2017 : 2016
    weeks = [week for week in location.weeks if week.source_week_year == year]
    return weeks[26].end_date + Day(1)
end

# Omitting the process seed preserves prototype experiments with fixed
# transmission. The study CLI supplies it unless --legacy-noise is set.
function generating_inputs(bundle, scenario, parameters, settings; process_seed=nothing)
    locations = bundle.locations
    weather = weather_matrices.(locations)
    reference_days = [day_index(REFERENCE_START, first(loc.dates)):length(loc.dates) for loc in locations]
    reference_weather = map(weather, reference_days) do daily, days
        map(values -> view(values, days, :), daily)
    end
    reference = NamedTuple{WEATHER_COORDINATES}(map(WEATHER_COORDINATES) do field
        weather_reference(reference_weather, field)
    end)
    climate = [raw_climate_effect(scenario, daily, reference) for daily in weather]
    centre = simulation_climate_centre([view(effect, days) for (effect, days) in zip(climate, reference_days)])

    demographies = renewal_demography.(locations)
    populations = Dict(loc.id => first(demography.population)
                       for (loc, demography) in zip(locations, demographies))
    pcr_medians = Dict(loc.id => pcr_median(loc) for loc in locations if loc.country_code == "US")
    country = country_parameters(parameters, populations, pcr_medians)
    offsets = reporting_offsets(locations)
    delay(mass, first_lag) = DiscreteDelay(settings[mass]; first_lag)
    model = RenewalModel(delay("generation_mass", 1), delay("recovery_mass", 1))
    japan_dispersion = isnothing(process_seed) ? parameters["japan_nb2_shape"] : WEEKLY_REPORT_DISPERSION.japan
    us_dispersion = isnothing(process_seed) ? parameters["pcr_concentration"] : WEEKLY_REPORT_DISPERSION.us
    observation = Dict("JP" => (; delay=delay("japan_delay_mass", 0), dispersion=japan_dispersion),
                       "US" => (; delay=delay("us_delay_mass", 0), dispersion=us_dispersion))
    process_rng = isnothing(process_seed) ? nothing : Xoshiro(process_seed)

    inputs = map(locations, demographies, climate) do loc, demography, effect
        opening_population = populations[loc.id]
        local_settings = country[loc.country_code]
        initial = InitialState(local_settings.susceptible_fraction * opening_population,
                               fill(local_settings.prehistory_fraction * opening_population,
                                    settings["prehistory_days"]))
        phase = calendar_phase.(loc.dates)
        change_date = scenario == :japan_baseline_change && loc.country_code == "JP" ?
            baseline_change_date(loc) : nothing
        change = isnothing(change_date) ? nothing :
            (; first_day=day_index(change_date, first(loc.dates)), multiplier=JAPAN_BASELINE_MULTIPLIER)
        transmission = simulation_transmission(scenario, effect;
            log_baseline=local_settings.log_baseline, climate_centre=centre, country_code=loc.country_code,
            baseline_change=change, calendar_phase=scenario == :calendar ? phase : nothing,
            calendar_amplitudes=CALENDAR_AMPLITUDES)
        if !isnothing(process_rng)
            residual = local_log_transmission(process_rng, length(loc.dates); LOCAL_LOG_TRANSMISSION...)
            transmission = (; transmission..., local_log_residual=residual,
                            log_reproduction=transmission.log_reproduction .+ residual)
        end
        importation = settings["daily_importation_fraction"] * opening_population
        rate = local_settings.reporting_coefficient * get(pcr_medians, loc.id, 1) / opening_population
        return (; loc, demography, initial, importation, transmission, phase, change_date, rate,
                reporting_offset=offsets[loc.id], observation[loc.country_code]...)
    end
    return (; inputs, model, waning=settings["daily_waning"], country, reference, centre, pcr_medians, process_seed)
end

function reporting_rate(input, variant)
    variant == :constant && return input.rate
    variant == :seasonal_reporting &&
        return input.rate .* exp.(REPORTING_AMPLITUDE .* cos.(2 .* input.phase))
    variant == :between_location_reporting && return input.rate * exp(input.reporting_offset)
    throw(ArgumentError("unknown reporting variant $variant"))
end

function simulate_location(panel, input, draws, rngs)
    loc = input.loc
    trajectory = simulate_renewal(panel.model, input.transmission.log_reproduction,
                                  input.demography, input.initial;
                                  panel.waning, input.importation)
    exposures = if loc.country_code == "JP"
        [SentinelSites(week.denominator, ReportingUnknown) for week in loc.weeks]
    else
        [ReportedTests(PCR, week.denominator) for week in loc.weeks]
    end
    starts = [week.start_date for week in loc.weeks]
    surveillance = map(draws, rngs) do draw, rng
        simulate_surveillance(rng, trajectory, first(loc.dates), starts, exposures;
                              input.delay, reporting_rate=reporting_rate(input, draw.reporting), input.dispersion)
    end
    return (; trajectory, surveillance)
end

csv_field(value) = string(value)
csv_field(::Missing) = ""
function csv_field(value::AbstractString)
    return any(c -> c in (',', '"', '\r', '\n'), value) ? "\"" * replace(value, "\"" => "\"\"") * "\"" : value
end
csv_row(io, fields...) = println(io, join(csv_field.(fields), ','))
sampled_count(obs::JapanObservation) = obs.cases
sampled_count(obs::USObservation) = obs.positives

function write_week(io, loc, week, draw)
    # Keep the source eligibility mask, including weeks with known exposure
    # and unavailable counts. Source flags describe the empirical observations.
    count = ismissing(week.count) ? missing : sampled_count(draw.observation)
    csv_row(io, loc.id, week.start_date, week.end_date, week.source_week_year,
            week.source_week_code, count, week.denominator, missing, week.coverage, week.split)
end

function write_simulation(staging, panel, draws)
    rngs = [Xoshiro(draw.seed) for draw in draws]
    open(joinpath(staging, "daily_truth.csv"), "w") do daily
        open(joinpath(staging, "weekly_truth.csv"), "w") do weekly
            residual_column = isnothing(panel.process_seed) ? () : ("local_log_transmission_residual",)
            csv_row(daily, "location_id", "date", "log_climate_effect", "log_baseline",
                    "log_calendar_effect", "log_reproduction_potential", "infections",
                    "susceptible_at_day_start", residual_column...)
            csv_row(weekly, "simulation_id", "location_id", "week_start", "week_end",
                    "delayed_infections", "reporting_signal", "expected_count")
            paths = [joinpath(mkdir(joinpath(staging, draw.simulation_id)), "weekly.csv") for draw in draws]
            for path in paths
                open(io -> csv_row(io, WEEKLY_COLUMNS...), path, "w")
            end
            for input in panel.inputs
                loc = input.loc
                result = simulate_location(panel, input, draws, rngs)
                t = input.transmission
                infections = daily_infections(result.trajectory)
                for (i, day) in enumerate(loc.dates)
                    residual = isnothing(panel.process_seed) ? () : (t.local_log_residual[i],)
                    csv_row(daily, loc.id, day, t.climate_effect[i], t.baseline[i], t.calendar_effect[i],
                            t.log_reproduction[i], infections[i], result.trajectory.susceptible[i], residual...)
                end
                for (path, draw, reported) in zip(paths, draws, result.surveillance)
                    open(path, "a") do observations
                        for (week, row) in zip(loc.weeks, reported.weekly)
                            write_week(observations, loc, week, row)
                            csv_row(weekly, draw.simulation_id, loc.id, week.start_date, week.end_date,
                                    row.delayed_infections, row.reporting_signal, row.expected_count)
                        end
                    end
                end
            end
        end
    end
end

file_sha256(path) = bytes2hex(open(sha256, path))
write_toml(path, record) = open(io -> TOML.print(io, record; sorted=true), path, "w")

function write_manifests(staging, bundle_dir, manifest, draws, revision, command)
    # Keep the source attribution and public provenance of covariates and
    # exposures. The source staging command can contain local pathnames.
    sources = [Dict(key => source[key] for key in
                    ("input", "version", "url", "download_date", "attribution", "coverage", "transformation")
                    if haskey(source, key)) for source in get(manifest, "sources", [])]
    for draw in draws
        directory = joinpath(staging, draw.simulation_id)
        for name in COPIED_TABLES
            cp(joinpath(bundle_dir, name), joinpath(directory, name))
        end
        files = Dict(name => manifest["files"][name] for name in COPIED_TABLES)
        files["weekly.csv"] = file_sha256(joinpath(directory, "weekly.csv"))
        write_toml(joinpath(directory, "manifest.toml"), Dict(
            "schema_version" => 1, "data_kind" => "synthetic", "code_revision" => revision,
            "simulation_id" => draw.simulation_id, "preparation_command" => command,
            "files" => files, "sources" => sources))
    end
end

function run_record(staging, panel, draws, scenario, role, index, started, revision, command,
                    input_digests, settings)
    project = Base.active_project()
    record = Dict(
        "data_kind" => "synthetic", "code_revision" => revision, "preparation_command" => command,
        "uncommitted_changes" => !isempty(read(`git -C $ROOT status --porcelain`, String)),
        "julia_version" => string(VERSION), "project_sha256" => file_sha256(project),
        "started_utc" => string(started), "ended_utc" => string(now(UTC)),
        "input_sha256" => input_digests, "scenario" => string(scenario), "role" => string(role),
        "replicate_index" => index, "fit_starts" => 0,
        "draws" => [Dict("simulation_id" => draw.simulation_id, "seed" => draw.seed,
                         "reporting" => string(draw.reporting), "rng" => "Xoshiro",
                         "weekly_sha256" => file_sha256(joinpath(staging, draw.simulation_id, "weekly.csv")))
                    for draw in draws],
        "locations" => [input.loc.id for input in panel.inputs],
        "reference_first_day" => string(REFERENCE_START), "reference_last_day" => string(LAST_DAY),
        "reference_weighting" => "equal locations and dates, daily member population shares",
        "weather_reference" => Dict(string(field) => Dict("mean" => ref.centre, "sd" => ref.sd)
                                    for (field, ref) in pairs(panel.reference)),
        "rainfall_transform" => "standardize raw daily rainfall in mm",
        "log_climate_centre" => panel.centre, "incidence_link" => "hazard",
        "prehistory_days" => settings["prehistory_days"], "daily_waning" => panel.waning,
        "daily_importation_per_opening_resident" => settings["daily_importation_fraction"],
        "delay_mass" => Dict(key => settings[key] for key in
                            ("generation_mass", "recovery_mass", "japan_delay_mass", "us_delay_mass")),
        "delay_first_lag" => Dict("generation" => 1, "recovery" => 1, "japan" => 0, "us" => 0),
        "japan_law" => "NB2 with sentinel network size offset",
        "us_law" => "beta-binomial with weekly PCR tests as trials and positivity background",
        "country_parameters" => Dict(country => Dict(string(key) => value for (key, value) in pairs(p))
                                     for (country, p) in panel.country),
        "donor_locations" => Dict(country => collect(ids) for (country, ids) in DONORS),
        "pcr_median_tests" => panel.pcr_medians,
        "climate_multipliers" => Dict(string(k) => v for (k, v) in pairs(CLIMATE_MULTIPLIERS)),
        "japan_baseline_multiplier" => JAPAN_BASELINE_MULTIPLIER,
        "calendar_period_days" => CALENDAR_PERIOD, "calendar_log_amplitude" => collect(CALENDAR_AMPLITUDES),
        "six_monthly_log_reporting_amplitude" => REPORTING_AMPLITUDE,
        "between_location_reporting_offset_seed" => REPORTING_OFFSET_SEED,
        "location_parameters" => Dict(input.loc.id => local_parameters_record(input) for input in panel.inputs),
        "truth_sha256" => Dict(name => file_sha256(joinpath(staging, name))
                               for name in ("daily_truth.csv", "weekly_truth.csv")),
    )
    if isnothing(panel.process_seed)
        record["noise_profile"] = "legacy"
    else
        record["noise_profile"] = "weekly_sampling_and_local_transmission"
        record["local_log_transmission"] = Dict(
            "seed" => string(panel.process_seed), "rng" => "Xoshiro",
            "sd" => LOCAL_LOG_TRANSMISSION.sd, "correlation_days" => LOCAL_LOG_TRANSMISSION.correlation_days,
            "initial_distribution" => "stationary normal", "location_order" => record["locations"])
    end
    environment = joinpath(dirname(project), "Manifest.toml")
    isfile(environment) && (record["environment_manifest_sha256"] = file_sha256(environment))
    return record
end

function local_parameters_record(input)
    record = Dict(
        "first_day" => string(first(input.loc.dates)), "daily_importation" => input.importation,
        "opening_population" => first(input.demography.population), "reporting_scale" => input.rate,
        "between_location_log_reporting_offset" => input.reporting_offset, "dispersion" => input.dispersion)
    isnothing(input.change_date) || (record["baseline_change_first_day"] = string(input.change_date))
    return record
end

function main(args)
    legacy = length(args) == 6 && args[6] == "--legacy-noise"
    (length(args) == 5 || legacy) ||
        error("usage: julia --project=. $ENTRY_POINT BUNDLE OUTPUT SCENARIO {smoothing|calibration|evaluation} INDEX [--legacy-noise]")
    bundle_dir, output = abspath.(args[1:2])
    scenario, role = Symbol.(args[3:4])
    index = parse(Int, args[5])
    draws = observation_draws(scenario, role, index)
    (ispath(output) || islink(output)) && error("output path already exists: $output")
    started = now(UTC)
    bundle = read_m9_bundle(bundle_dir)
    # This prototype uses the entire panel, including the two donors per country.
    expected = Set(id for fold in geographic_folds() for id in fold.targets)
    Set(loc.id for loc in bundle.locations) == expected ||
        error("expected all 47 prefectures and 10 HHS regions")

    pins = Dict(name => joinpath(ROOT, PILOT_PINS, name) for name in ("parameters.toml", "run.toml"))
    settings = TOML.parsefile(pins["run.toml"])
    process_seed = legacy ? nothing : transmission_seed(first(draws).seed)
    panel = generating_inputs(bundle, scenario, TOML.parsefile(pins["parameters.toml"]), settings; process_seed)
    manifest_path = joinpath(bundle_dir, "manifest.toml")
    manifest = TOML.parsefile(manifest_path)
    input_digests = merge(Dict("m9/$name" => digest for (name, digest) in manifest["files"]),
                          Dict("m9/manifest.toml" => file_sha256(manifest_path)),
                          Dict("$PILOT_PINS/$name" => file_sha256(path) for (name, path) in pins))
    revision = readchomp(`git -C $ROOT rev-parse HEAD`)
    command = "julia --startup-file=no --project=. $ENTRY_POINT \"\$M9_BUNDLE\" \"\$OUTPUT\" $scenario $role $index" *
              (legacy ? " --legacy-noise" : "")
    mktempdir(mkpath(dirname(output))) do staging
        write_simulation(staging, panel, draws)
        write_manifests(staging, bundle_dir, manifest, draws, revision, command)
        write_toml(joinpath(staging, "run.toml"),
                   run_record(staging, panel, draws, scenario, role, index, started, revision,
                              command, input_digests, settings))
        mv(staging, output)
    end
    return nothing
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    M12SimulationPanel.main(ARGS)
end
