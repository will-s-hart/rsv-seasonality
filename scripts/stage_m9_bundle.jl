#!/usr/bin/env julia

module M9Bundle

using Dates
using RSVSeasonality: interpolate_population
using SHA
using TOML

module DemographyInputCSV
include("build_daily_demography.jl")
end

using .DemographyInputCSV: read_csv, require_columns, natality_code

const ROOT = dirname(@__DIR__)
const FIRST_DAY = Dict("JP" => Date(2012, 12, 31), "US" => Date(2012, 12, 30))
const LAST_DAY = Date(2017, 12, 31)
const TERMINAL_DAY = LAST_DAY + Day(1)
const POPULATION_DATE = Date(2017, 7, 1)
const REFERENCE_MONTH = Dict("JP" => 10, "US" => 7)
const LOCATION_COLUMNS = split("location_id,country_code,location_name,source_region_id,source_calendar", ',')
const MEMBER_COLUMNS = split("location_id,state_id,state_name", ',')
const WEATHER_FIELDS = ("temperature_c", "specific_humidity_g_kg", "precipitation_mm")
const WEATHER_COLUMNS = ["weather_id", "date", WEATHER_FIELDS...]
const WEEKLY_COLUMNS = split("location_id,week_start,week_end,source_week_year,source_week_code,count,denominator,source_outlier,coverage,split", ',')
const COVERAGE_HEADER = "location_id,weeks_present,weeks_with_exposure,temperature_missing_days,humidity_missing_days,rainfall_missing_days,population_missing_days,births_missing_days,population_2017_07_01,status,reason"

function read_table(path, columns)
    header, rows = read_csv(path)
    header == columns || error("$(path): expected columns $(join(columns, ','))")
    return rows
end

region_order(id) = startswith(id, "hhs") ? (2, parse(Int, id[4:end])) : (1, parse(Int, id[4:end]))

function geography(locations_path, members_path)
    locations = read_table(locations_path, LOCATION_COLUMNS)
    ids = [row["location_id"] for row in locations]
    allunique(ids) && issorted(ids; by=region_order) || error("expected unique, sorted location IDs")
    members = Dict{String, Vector{String}}()
    countries = Dict{String, String}()
    for row in locations
        id, country = row["location_id"], row["country_code"]
        calendar = row["source_calendar"]
        if country == "JP"
            occursin(r"^JP-\d{2}$", id) && calendar == "japan_diagnosis" ||
                error("invalid prefecture or calendar for $(id)")
            members[id] = [id]
        elseif country == "US"
            occursin(r"^hhs([1-9]|10)$", id) && calendar == "cdc_mmwr" ||
                error("invalid HHS region or calendar for $(id)")
            members[id] = String[]
        else
            error("unsupported country $(country)")
        end
        countries[id] = country
    end
    states = String[]
    member_rows = read_table(members_path, MEMBER_COLUMNS)
    issorted(member_rows; by=row -> (region_order(row["location_id"]), row["state_id"])) ||
        error("expected sorted HHS membership")
    for row in member_rows
        id, state = row["location_id"], row["state_id"]
        get(countries, id, "") == "US" && occursin(r"^US-\d{2}$", state) ||
            error("invalid HHS member $(state) for $(id)")
        push!(members[id], state)
        push!(states, state)
    end
    allunique(states) || error("each state or district must belong to one HHS region")
    all(id -> !isempty(members[id]), ids) || error("each HHS region needs members")
    return ids, countries, members, sort!(states)
end

function parse_measurement(::Type{T}, value, path; strictly_positive=false) where T
    isempty(value) && return missing
    number = parse(T, value)
    isfinite(number) && (strictly_positive ? number > 0 : number >= 0) ||
        error("$(path): invalid value $(value)")
    return number
end

function annual_population(path, country, areas)
    header, rows = read_csv(path)
    require_columns(path, header, ["location_id", "reference_date", "population_total"])
    totals = Dict(id => Dict{Date, Union{Missing, Float64}}() for id in areas)
    reference_month = REFERENCE_MONTH[country]
    last_year = 2017
    for row in rows
        id = row["location_id"]
        haskey(totals, id) || continue
        date = Date(row["reference_date"])
        year(date) >= 2013 && date == Date(year(date), reference_month, 1) ||
            error("$(path): invalid annual reference date $(date) for $(id)")
        haskey(totals[id], date) && error("$(path): duplicate population for $(id) on $(date)")
        totals[id][date] = parse_measurement(Float64, row["population_total"], path; strictly_positive=true)
        last_year = max(last_year, min(year(date), 2018))
    end
    return totals, [Date(y, reference_month, 1) for y in 2013:last_year]
end

function residence_births(path, areas)
    header, rows = read_csv(path)
    require_columns(path, header, ["year", "month", "location_id", "births"])
    by_code = Dict(natality_code(id) => id for id in areas)
    totals = Dict(id => Dict{Date, Union{Missing, Float64}}() for id in areas)
    for row in rows
        id = get(by_code, row["location_id"], "")
        (isempty(id) || row["month"] == "annual") && continue
        period = Date(parse(Int, row["year"]), parse(Int, row["month"]), 1)
        year(period) in 2013:2017 || continue
        haskey(totals[id], period) && error("$(path): duplicate births for $(id) in $(period)")
        totals[id][period] = parse_measurement(Float64, row["births"], path)
    end
    return totals
end

function opening_anchors(path, areas)
    entries = Dict{String, Tuple{Union{Missing, Float64}, Union{Missing, Float64}}}()
    path === nothing && return entries
    header, rows = read_csv(path)
    require_columns(path, header, ["location_id", "reference_date", "population_total", "december_births"])
    for row in rows
        id = row["location_id"]
        id in areas || continue
        haskey(entries, id) && error("$(path): duplicate 2012 demography for $(id)")
        country = first(split(id, '-'))
        expected = Date(2012, REFERENCE_MONTH[country], 1)
        Date(row["reference_date"]) == expected || error("$(path): expected $(expected) for $(id)")
        population = parse_measurement(Float64, row["population_total"], path; strictly_positive=true)
        births = parse_measurement(Float64, row["december_births"], path)
        entries[id] = (population, births)
    end
    return entries
end

days_from(date, start) = Dates.value(date - start) + 1

function daily_population(anchors, references, start)
    days = days_from(LAST_DAY, start)
    known_dates = filter(date -> !ismissing(get(anchors, date, missing)), references)
    isempty(known_dates) && return fill(missing, days + 1)
    estimates = interpolate_population(days_from.(known_dates, start),
                                       Float64[anchors[date] for date in known_dates], days)
    function supported(date)
        lower = searchsortedlast(references, date)
        if lower == 0
            return !ismissing(get(anchors, first(references), missing))
        end
        before = !ismissing(get(anchors, references[lower], missing))
        if lower == length(references) || date == references[lower]
            return before
        end
        return before && !ismissing(get(anchors, references[lower + 1], missing))
    end
    # Estimates spanning missing annual anchors are unsupported. Keep exact
    # available anchors and the adjacent spans with both endpoints available.
    return [supported(date) ? estimates[i] : missing for (i, date) in enumerate(start:TERMINAL_DAY)]
end

function daily_births(totals, start)
    births = Vector{Union{Missing, Float64}}(missing, days_from(LAST_DAY, start))
    for period in firstdayofmonth(start):Month(1):LAST_DAY
        source_month = period == Date(2012, 12, 1) && !haskey(totals, period) ?
                       Date(2013, 12, 1) : period
        first_day = days_from(max(period, start), start)
        last_day = days_from(min(lastdayofmonth(period), LAST_DAY), start)
        births[first_day:last_day] .= get(totals, source_month, missing) / daysinmonth(period)
    end
    return births
end

function stage_country_demography(population_path, births_path, country, areas, opening)
    anchors, references = annual_population(population_path, country, areas)
    births = residence_births(births_path, areas)
    start = FIRST_DAY[country]
    opening_month = Date(2012, 12, 1)
    opening_reference = Date(2012, REFERENCE_MONTH[country], 1)
    result = Dict()
    for id in areas
        people, count = get(opening, id, (missing, missing))
        dates = references
        if !ismissing(people)
            anchors[id][opening_reference] = people
            dates = [opening_reference; references]
        end
        if !ismissing(count)
            births[id][opening_month] = count
        end
        result[id] = (population=daily_population(anchors[id], dates, start),
                      births=daily_births(births[id], start))
    end
    return result
end

function csv_value(value)
    ismissing(value) && return ""
    iszero(value) && return "0"
    text = string(value)
    occursin('e', text) || return text
    # Expand Julia's shortest round-trip representation into plain decimal.
    mantissa, exponent = split(text, 'e')
    whole, fraction = split(mantissa, '.')
    digits = whole * rstrip(fraction, '0')
    pivot = length(whole) + parse(Int, exponent)
    pivot <= 0 && return "0." * repeat("0", -pivot) * digits
    pivot >= length(digits) && return digits * repeat("0", pivot - length(digits))
    return digits[1:pivot] * "." * digits[(pivot + 1):end]
end

function write_demography(directory, ids, countries, members, states, part)
    open(joinpath(directory, "state_population_daily.csv"), "w") do io
        println(io, "state_id,date,population")
        for id in states, (i, date) in enumerate(FIRST_DAY["US"]:TERMINAL_DAY)
            println(io, id, ",", date, ",", csv_value(part[id].population[i]))
        end
    end
    summary = Dict()
    open(joinpath(directory, "demography_daily.csv"), "w") do io
        println(io, "location_id,date,population,births")
        for id in ids
            start = FIRST_DAY[countries[id]]
            # Arithmetic with a missing component leaves the whole region-day missing.
            population = sum(part[member].population for member in members[id])
            births = sum(part[member].births for member in members[id])
            for (i, date) in enumerate(start:TERMINAL_DAY)
                count = date == TERMINAL_DAY ? "" : csv_value(births[i])
                println(io, id, ",", date, ",", csv_value(population[i]), ",", count)
            end
            summary[id] = (population_missing=count(ismissing, population),
                           births_missing=count(ismissing, births),
                           reference_population=population[days_from(POPULATION_DATE, start)])
        end
    end
    return summary
end

function weather_missing_days(path, prefectures, states)
    rows = read_table(path, WEATHER_COLUMNS)
    row_index = 0
    missing_fields = Dict{String, BitMatrix}()
    for (country, areas) in (("JP", prefectures), ("US", states))
        dates = FIRST_DAY[country]:LAST_DAY
        for id in areas
            fields = falses(length(dates), 3)
            for (day, date) in enumerate(dates)
                row_index += 1
                row_index <= length(rows) || error("$(path): expected weather for $(id) on $(date)")
                row = rows[row_index]
                row["weather_id"] == id && row["date"] == string(date) ||
                    error("$(path): expected weather for $(id) on $(date)")
                for (field, column) in enumerate(WEATHER_FIELDS)
                    value = row[column]
                    fields[day, field] = isempty(value)
                    isempty(value) || isfinite(parse(Float64, value)) ||
                        error("$(path): invalid $(column) for $(id) on $(date)")
                end
            end
            missing_fields[id] = fields
        end
    end
    row_index == length(rows) || error("$(path): unexpected weather rows")
    return missing_fields
end

function week_split(start, finish)
    start >= Date(2013, 1, 1) && finish <= Date(2016, 12, 31) && return "train"
    start >= Date(2017, 1, 1) && finish <= LAST_DAY && return "tune"
    return ""
end

function surveillance_coverage(path, ids, countries)
    rows = read_table(path, WEEKLY_COLUMNS)
    row_index = 0
    summary = Dict()
    for id in ids
        country = countries[id]
        weeks_present = weeks_with_exposure = 0
        has_eligible = false
        dates = range(FIRST_DAY[country]; step=Week(1), length=261)
        for start in dates
            finish = start + Day(6)
            row_index += 1
            row_index <= length(rows) || error("$(path): expected week for $(id) starting $(start)")
            row = rows[row_index]
            row["location_id"] == id && row["week_start"] == string(start) &&
                row["week_end"] == string(finish) && row["source_week_year"] == string(year(start + Day(3))) ||
                error("$(path): expected week and source year for $(id) starting $(start)")
            row["split"] == week_split(start, finish) ||
                error("$(path): invalid split for $(id) starting $(start)")
            coverage = row["coverage"]
            coverage in ("present", "absent", "suppressed", "incomplete") ||
                error("$(path): invalid coverage for $(id) starting $(start)")
            count = parse_measurement(Int, row["count"], path)
            exposure = parse_measurement(Int, row["denominator"], path)
            coverage == "present" && (ismissing(count) || ismissing(exposure)) &&
                error("$(path): present week lacks an outcome or denominator for $(id) starting $(start)")
            positive_exposure = !ismissing(exposure) && exposure > 0
            weeks_present += coverage == "present"
            weeks_with_exposure += positive_exposure
            has_eligible |= positive_exposure && !ismissing(count) && !isempty(row["split"])
        end
        summary[id] = (weeks_present=weeks_present, weeks_with_exposure=weeks_with_exposure,
                       has_eligible=has_eligible)
    end
    row_index == length(rows) || error("$(path): unexpected surveillance rows")
    return summary
end

function write_coverage(directory, ids, members, weather, demography, weekly)
    open(joinpath(directory, "coverage.csv"), "w") do io
        println(io, COVERAGE_HEADER)
        for id in ids
            affected = reduce((left, right) -> left .| right, (weather[area] for area in members[id]))
            temperature, humidity, rainfall = vec(sum(affected; dims=1))
            people = demography[id]
            cases = weekly[id]
            reasons = String[]
            temperature > 0 && push!(reasons, "missing daily temperature")
            humidity > 0 && push!(reasons, "missing daily humidity")
            people.population_missing > 0 && push!(reasons, "missing daily resident population")
            people.births_missing > 0 && push!(reasons, "missing daily births")
            !cases.has_eligible && push!(reasons, "no eligible surveillance weeks")
            status = isempty(reasons) ? "available" : "unavailable"
            println(io, join((id, cases.weeks_present, cases.weeks_with_exposure,
                              temperature, humidity, rainfall, people.population_missing,
                              people.births_missing, csv_value(people.reference_population), status,
                              join(reasons, "; ")), ','))
        end
    end
end

file_sha256(path) = bytes2hex(open(sha256, path))
utc_stamp() = string(now(UTC)) * "Z"

function manifest_sources(path, digests)
    sources = TOML.parsefile(path)["sources"]
    recorded = Set{String}()
    for source in sources
        input = source["input"]
        haskey(digests, input) || error("$(path): unknown source input $(input)")
        for key in ("version", "url", "download_date", "attribution", "coverage", "transformation")
            haskey(source, key) || error("$(path): missing $(key) for $(input)")
        end
        source["input_sha256"] = digests[input]
        push!(recorded, input)
    end
    expected = setdiff(keys(digests), ("locations", "hhs-members", "sources"))
    isempty(setdiff(expected, recorded)) || error("$(path): include sources for $(join(setdiff(expected, recorded), ", "))")
    return sources
end

function stage_bundle(format_dir, inputs, output; data_kind="empirical", command="")
    data_kind in ("empirical", "synthetic") || error("data kind must be empirical or synthetic")
    ispath(output) && error("output directory already exists: $(output)")
    started = utc_stamp()
    locations = joinpath(format_dir, "locations.csv")
    hhs_members = joinpath(format_dir, "hhs_members.csv")
    input_paths = merge(inputs, Dict("locations" => locations, "hhs-members" => hhs_members))
    digests = Dict(key => file_sha256(path) for (key, path) in input_paths)
    sources = manifest_sources(inputs["sources"], digests)
    ids, countries, members, states = geography(locations, hhs_members)
    prefectures = filter(id -> countries[id] == "JP", ids)
    opening = opening_anchors(get(inputs, "opening-2012", nothing), union(prefectures, states))
    part = merge(stage_country_demography(inputs["jp-population"], inputs["jp-births"], "JP", prefectures, opening),
                 stage_country_demography(inputs["us-population"], inputs["us-births"], "US", states, opening))

    staging_parent = mkpath(dirname(abspath(output)))
    mktempdir(staging_parent) do staging
        for (name, path) in (("locations.csv", locations), ("hhs_members.csv", hhs_members),
                             ("weather_daily.csv", inputs["weather"]), ("weekly.csv", inputs["weekly"]))
            cp(path, joinpath(staging, name))
        end
        weather = weather_missing_days(joinpath(staging, "weather_daily.csv"), prefectures, states)
        weekly = surveillance_coverage(joinpath(staging, "weekly.csv"), ids, countries)
        demography = write_demography(staging, ids, countries, members, states, part)
        write_coverage(staging, ids, members, weather, demography, weekly)

        revision = readchomp(`git -C $ROOT rev-parse HEAD`)
        files = Dict(name => file_sha256(joinpath(staging, name))
                     for name in readdir(staging) if endswith(name, ".csv"))
        manifest = Dict{String, Any}(
            "schema_version" => 1, "data_kind" => data_kind, "code_revision" => revision,
            "preparation_command" => command, "files" => files, "sources" => sources,
            "boundary_treatment" => Dict(
                "population" => "Interpolate between annual anchors; use the 2012 anchor where supplied and hold the first or last expected anchor flat outside its range. If a 2018 or later source row is supplied for a country, expect a 2018 anchor. Missing required endpoints leave the adjacent interval blank.",
                "births" => "Divide each monthly total by its calendar days; use December 2012 where supplied and December 2013 for the opening rates elsewhere. Missing required birth months leave their days blank. Terminal population is included; terminal births are blank.",
            ),
        )
        open(joinpath(staging, "manifest.toml"), "w") do io
            TOML.print(io, manifest; sorted=true)
        end
        record = Dict(
            "data_kind" => data_kind, "code_revision" => revision, "preparation_command" => command,
            "uncommitted_changes" => !isempty(read(`git -C $ROOT status --porcelain`, String)),
            "julia_version" => string(VERSION), "started_utc" => started, "ended_utc" => utc_stamp(),
            "project_sha256" => file_sha256(joinpath(ROOT, "Project.toml")),
            "input_sha256" => digests, "outputs_sha256" => files,
        )
        environment = joinpath(ROOT, "Manifest.toml")
        isfile(environment) && (record["environment_manifest_sha256"] = file_sha256(environment))
        open(joinpath(staging, "run.toml"), "w") do io
            TOML.print(io, record; sorted=true)
        end
        mv(staging, abspath(output))
    end
    return nothing
end

function main(args)
    options = Dict{String, String}()
    required = ("jp-population", "jp-births", "us-population", "us-births", "weekly", "weather", "sources", "output")
    optional = ("opening-2012", "data-kind", "format-dir")
    iseven(length(args)) || error("each option needs a value")
    for i in 1:2:length(args)
        option = args[i]
        startswith(option, "--") || error("expected an option, got $(option)")
        key = option[3:end]
        key in (required..., optional...) || error("unknown option $(option)")
        haskey(options, key) && error("duplicate option $(option)")
        options[key] = args[i + 1]
    end
    for key in required
        haskey(options, key) || error("missing --$(key)")
    end
    format_dir = pop!(options, "format-dir", joinpath(ROOT, "data", "m9"))
    output = pop!(options, "output")
    kind = pop!(options, "data-kind", "empirical")
    command = join(Base.shell_escape.(["julia", "--startup-file=no", "--project=.",
                                      "scripts/stage_m9_bundle.jl", args...]), ' ')
    stage_bundle(format_dir, options, output; data_kind=kind, command)
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    M9Bundle.main(ARGS)
end
