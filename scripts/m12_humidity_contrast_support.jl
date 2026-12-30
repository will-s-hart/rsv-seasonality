module M12HumidityContrastSupport

include("m12_simulation_weather.jl")

const FIXED_TEMPERATURES_C = (5, 15, 25)
const TEMPERATURE_HALF_WIDTH_C = 1
const HUMIDITY_CENTRES_G_KG = 1:25
const HUMIDITY_HALF_WIDTH_G_KG = 0.5
const LOWER_ENDPOINTS_G_KG = first(HUMIDITY_CENTRES_G_KG):(last(HUMIDITY_CENTRES_G_KG) - 1)
const MIN_EQUIVALENT_DAYS = 7
const MIN_PAIRED_YEARS = 3

# Bin boundaries belong to the warmer or more humid bin.
inside_bin(values, centre, half_width) =
    (centre - half_width .<= values) .& (values .< centre + half_width)

# Allow for roundoff when daily state population fractions sum to one.
enough_weather(days) = days >= MIN_EQUIVALENT_DAYS - 1e-10

function location_humidity_contrasts(loc, year_indices)
    function contrasts_at_temperature(t)
        weights = loc.shares .* inside_bin(loc.temperatures, t, TEMPERATURE_HALF_WIDTH_C)
        days_by_humidity = map(HUMIDITY_CENTRES_G_KG) do q
            daily = vec(sum(weights .*
                inside_bin(loc.humidities, q, HUMIDITY_HALF_WIDTH_G_KG); dims=2))
            return [sum(daily[indices]) for indices in year_indices]
        end
        return map(LOWER_ENDPOINTS_G_KG, days_by_humidity[1:(end - 1)], days_by_humidity[2:end]) do q, lower, upper
            annual = map(lower, upper) do lower_days, upper_days
                return (; lower_days, upper_days,
                        paired_year=enough_weather(lower_days) && enough_weather(upper_days))
            end
            paired_years = count(row -> row.paired_year, annual)
            return (; location=loc.id, country=loc.country, temperature_c=t,
                    lower_humidity_g_kg=q, upper_humidity_g_kg=q + 1, annual,
                    paired_years, supported=paired_years >= MIN_PAIRED_YEARS)
        end
    end
    return [row for t in FIXED_TEMPERATURES_C for row in contrasts_at_temperature(t)]
end

function write_humidity_coverage(output, locations, dates=DATES)
    years = unique(year.(dates))
    year_indices = [findall(date -> year(date) == y, dates) for y in years]
    contrasts = [row for loc in locations for row in location_humidity_contrasts(loc, year_indices)]
    key(row) = (row.location, row.country, row.temperature_c,
                row.lower_humidity_g_kg, row.upper_humidity_g_kg)
    keys_header = "location,country,temperature_c,lower_humidity_g_kg,upper_humidity_g_kg"
    open(joinpath(output, "location_year.csv"), "w") do io
        println(io, keys_header, ",year,lower_equivalent_days,upper_equivalent_days,paired_year")
        for row in contrasts, (y, annual) in zip(years, row.annual)
            println(io, join((key(row)..., y, annual.lower_days, annual.upper_days, annual.paired_year), ','))
        end
    end
    open(joinpath(output, "location_support.csv"), "w") do io
        println(io, keys_header, ",paired_years,supported")
        for row in contrasts
            println(io, join((key(row)..., row.paired_years, row.supported), ','))
        end
    end
    open(joinpath(output, "country_support.csv"), "w") do io
        println(io, "country,temperature_c,lower_humidity_g_kg,upper_humidity_g_kg,supported_locations,locations")
        for country in unique(loc.country for loc in locations)
            country_rows = filter(row -> row.country == country, contrasts)
            for t in FIXED_TEMPERATURES_C, q in LOWER_ENDPOINTS_G_KG
                rows = filter(row -> row.temperature_c == t && row.lower_humidity_g_kg == q,
                              country_rows)
                supported = count(row -> row.supported, rows)
                println(io, join((country, t, q, q + 1, supported, length(rows)), ','))
            end
        end
    end
end

function run_humidity_contrast_support(args)
    length(args) == 2 ||
        error("usage: julia --project=. scripts/m12_humidity_contrast_support.jl BUNDLE OUTPUT")
    bundle, output = abspath.(args)
    (ispath(output) || islink(output)) && error("output path already exists: $(output)")
    started = now(UTC)
    manifest = TOML.parsefile(joinpath(bundle, "manifest.toml"))
    manifest["schema_version"] == 1 || error("expected M9 bundle schema version 1")
    locations = location_weather(bundle)
    root = dirname(@__DIR__)
    mktempdir(mkpath(dirname(output))) do staging
        write_humidity_coverage(staging, locations)
        record = Dict(
            "data_kind" => manifest["data_kind"],
            "code_revision" => readchomp(`git -C $root rev-parse HEAD`),
            "uncommitted_changes" => !isempty(read(`git -C $root status --porcelain`, String)),
            "julia_version" => string(VERSION),
            "project_sha256" => bytes2hex(open(sha256, joinpath(root, "Project.toml"))),
            "started_utc" => string(started), "ended_utc" => string(now(UTC)),
            "input_sha256" => Dict(name => manifest["files"][name] for name in
                ("locations.csv", "hhs_members.csv", "weather_daily.csv", "state_population_daily.csv")),
            "first_day" => string(first(DATES)), "last_day" => string(last(DATES)),
            "locations" => [loc.id for loc in locations],
            "fixed_temperatures_c" => collect(FIXED_TEMPERATURES_C),
            "temperature_half_width_c" => TEMPERATURE_HALF_WIDTH_C,
            "humidity_centres_g_kg" => collect(HUMIDITY_CENTRES_G_KG),
            "humidity_half_width_g_kg" => HUMIDITY_HALF_WIDTH_G_KG,
            "bin_boundaries" => "Lower included, upper excluded",
            "minimum_equivalent_days_per_endpoint" => MIN_EQUIVALENT_DAYS,
            "minimum_paired_years" => MIN_PAIRED_YEARS,
            "weighting" => "Equal days within each location, daily state population shares within each HHS region",
            "output_sha256" => Dict(name => bytes2hex(open(sha256, joinpath(staging, name)))
                for name in ("location_year.csv", "location_support.csv", "country_support.csv")),
        )
        environment = joinpath(root, "Manifest.toml")
        isfile(environment) && (record["environment_manifest_sha256"] = bytes2hex(open(sha256, environment)))
        open(joinpath(staging, "run.toml"), "w") do io
            TOML.print(io, record; sorted=true)
        end
        mv(staging, output)
    end
end

end

if abspath(PROGRAM_FILE) == @__FILE__
    M12HumidityContrastSupport.run_humidity_contrast_support(ARGS)
end
