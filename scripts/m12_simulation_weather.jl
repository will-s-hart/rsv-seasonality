using Dates
using SHA: sha256
using Statistics: mean
using TOML

include("read_m9_bundle.jl")
using .M9FittingInputs: optional_float, read_series
using .M9FittingInputs.M9BundleFormat: FIRST_DAY, LAST_DAY, TERMINAL_DAY,
    WEATHER_COLUMNS, STATE_POPULATION_HEADER, day_index, geography, parse_measurement

const DATES = Date(2013, 1, 1):Day(1):LAST_DAY
const REFERENCE_POINTS = (-1, 0, 1) # Same standardized value in both coordinates.
const HALF_WIDTHS = (0.125, 0.25, 0.5)
const SEASONS = ("DJF", "MAM", "JJA", "SON")
season(date) = SEASONS[mod(month(date), 12) ÷ 3 + 1]

# Read only the four covariate tables from the staged fitting bundle.
function location_weather(bundle; rainfall=false)
    path(name) = joinpath(bundle, name)
    g = geography(path("locations.csv"), path("hhs_members.csv"))
    prefectures = filter(id -> g.countries[id] == "JP", g.ids)
    weather = read_series(path("weather_daily.csv"), WEATHER_COLUMNS, vcat(prefectures, g.states),
                          id -> FIRST_DAY[id in prefectures ? "JP" : "US"]:LAST_DAY) do row, _
        rain = rainfall ? optional_float(row["precipitation_mm"]) : missing
        return optional_float(row["temperature_c"]), optional_float(row["specific_humidity_g_kg"]), rain
    end
    state_path = path("state_population_daily.csv")
    population = read_series(state_path, split(STATE_POPULATION_HEADER, ','), g.states,
                              _ -> FIRST_DAY["US"]:TERMINAL_DAY) do row, _
        return parse_measurement(Float64, row["population"], state_path; strictly_positive=true)
    end

    return map(g.ids) do id
        country = g.countries[id]
        start = day_index(first(DATES), FIRST_DAY[country])
        indices = start:(start + length(DATES) - 1)
        members = g.members[id]
        temperatures = hcat([first.(weather[member][indices]) for member in members]...)
        humidities = hcat([getindex.(weather[member][indices], 2) for member in members]...)
        people = country == "JP" ? ones(length(DATES), 1) :
                 hcat([population[member][indices] for member in members]...)
        for values in (temperatures, humidities, people)
            all(x -> !ismissing(x) && isfinite(x), values) ||
                error("incomplete weather or state population for $(id) in 2013–2017")
        end
        shares = people ./ sum(people; dims=2)
        location = (; id, country, temperatures, humidities, shares)
        rainfall || return location
        precipitation = hcat([last.(weather[member][indices]) for member in members]...)
        all(x -> !ismissing(x) && isfinite(x) && x >= 0, precipitation) ||
            error("missing or invalid rainfall for $(id) in 2013–2017")
        return (; location..., log_rainfall=log1p.(precipitation))
    end
end

function weather_reference(locations, coordinate)
    location_mean(f, loc) = sum(f.(getproperty(loc, coordinate)) .* loc.shares) / size(loc.shares, 1)
    centre = mean(loc -> location_mean(identity, loc), locations)
    sd = sqrt(mean(loc -> location_mean(x -> (x - centre)^2, loc), locations))
    sd > 0 || error("zero common standard deviation for $(coordinate)")
    return (; centre, sd)
end

function write_coverage(io, locations, temperature, humidity; rainfall=nothing)
    println(io, join(("location", "country", "year", "reference_sd", "half_width_sd",
                      "days", SEASONS...), ','))
    season_by_day = season.(DATES)
    year_by_day = year.(DATES)
    days_by_year = [findall(==(y), year_by_day) for y in unique(year_by_day)]
    for loc in locations
        t = (loc.temperatures .- temperature.centre) ./ temperature.sd
        q = (loc.humidities .- humidity.centre) ./ humidity.sd
        r = isnothing(rainfall) ? nothing : (loc.log_rainfall .- rainfall.centre) ./ rainfall.sd
        for width in HALF_WIDTHS, reference in REFERENCE_POINTS
            inside = (abs.(t .- reference) .<= width) .& (abs.(q .- reference) .<= width)
            if !isnothing(r)
                inside .&= abs.(r) .<= width
            end
            # One effective day if every member was inside. Otherwise count the
            # fraction of the region's residents whose state weather was inside.
            effective_days = vec(sum(inside .* loc.shares; dims=2))
            for indices in days_by_year
                seasonal_days = [sum(effective_days[i] for i in indices if season_by_day[i] == s)
                                 for s in SEASONS]
                println(io, join((loc.id, loc.country, year(DATES[first(indices)]), reference,
                                  width, length(indices), seasonal_days...), ','))
            end
        end
    end
end

function main(args)
    length(args) == 2 || (length(args) == 3 && args[3] == "--rainfall") ||
        error("usage: julia --project=. scripts/m12_simulation_weather.jl BUNDLE OUTPUT [--rainfall]")
    bundle, output = abspath.(args[1:2])
    include_rainfall = length(args) == 3
    (ispath(output) || islink(output)) && error("output path already exists: $(output)")
    started = now(UTC)
    manifest = TOML.parsefile(joinpath(bundle, "manifest.toml"))
    manifest["schema_version"] == 1 || error("expected M9 bundle schema version 1")
    locations = location_weather(bundle; rainfall=include_rainfall)
    temperature = weather_reference(locations, :temperatures)
    humidity = weather_reference(locations, :humidities)
    rainfall = include_rainfall ? weather_reference(locations, :log_rainfall) : nothing
    root = dirname(@__DIR__)
    staging_parent = mkpath(dirname(output))
    mktempdir(staging_parent) do staging
        open(joinpath(staging, "coverage.csv"), "w") do io
            write_coverage(io, locations, temperature, humidity; rainfall)
        end
        record = Dict(
            "data_kind" => manifest["data_kind"], "julia_version" => string(VERSION),
            "code_revision" => readchomp(`git -C $root rev-parse HEAD`),
            "uncommitted_changes" => !isempty(read(`git -C $root status --porcelain`, String)),
            "project_sha256" => bytes2hex(open(sha256, joinpath(root, "Project.toml"))),
            "started_utc" => string(started), "ended_utc" => string(now(UTC)),
            "input_sha256" => Dict(name => manifest["files"][name] for name in
               ("locations.csv", "hhs_members.csv", "weather_daily.csv", "state_population_daily.csv")),
            "first_day" => string(first(DATES)), "last_day" => string(last(DATES)),
            "locations" => [loc.id for loc in locations],
            "reference_pairs" => [[p, p] for p in REFERENCE_POINTS],
            "half_widths_sd" => collect(HALF_WIDTHS), "primary_half_width_sd" => 0.25,
            "weighting" => "Equal locations and days within locations; daily population shares within each US region",
            "seasons" => collect(SEASONS),
            "temperature_c" => Dict("mean" => temperature.centre, "sd" => temperature.sd),
            "specific_humidity_g_kg" => Dict("mean" => humidity.centre, "sd" => humidity.sd),
            "coverage_sha256" => bytes2hex(open(sha256, joinpath(staging, "coverage.csv"))),
        )
        if include_rainfall
            record["log1p_precipitation_mm"] = Dict(
                "mean" => rainfall.centre, "sd" => rainfall.sd, "reference_sd" => 0,
            )
        end
        environment = joinpath(root, "Manifest.toml")
        isfile(environment) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, environment)))
        open(joinpath(staging, "run.toml"), "w") do io
            TOML.print(io, record; sorted=true)
        end
        mv(staging, output)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
