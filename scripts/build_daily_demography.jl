#!/usr/bin/env julia
#
# Build daily renewal-model demography for one model location from the audited
# annual population panel and monthly natality CSVs.
#
# Population: resident totals at each panel's reference date (October 1 for
# Japan, July 1 for US states), summed over the component geographies and
# interpolated linearly to day starts. Births: monthly totals summed over the
# components and spread uniformly within each month. Outside the first and
# last reference dates, population is held flat or extended linearly. Months
# outside 2013–2019 reuse the same calendar month of the nearest audited year. Months cut by the model start or end keep the full
# month's daily rate. The optional --opening-2012 input supplies the 2012
# population anchor and December birth counts for the pilot locations.
#
# Usage (from the repository root, on a machine holding the processed inputs):
#
#   julia --startup-file=no --project=. scripts/build_daily_demography.jl \
#     --population data/processed/demography/us-states.csv \
#     --births data/processed/natality/us.csv \
#     --locations hhs1 --start 2008-12-01 --end 2019-12-29 \
#     --output data/processed/renewal-demography/hhs1.csv
#
# `--locations` takes comma-separated population IDs (JP-13,JP-27 or
# US-09,US-25) or a preset: hhs1, hhs2-states (NJ and NY only; Puerto Rico and
# the US Virgin Islands lack audited monthly births) or hhs5. The output CSV has
# one row per day start: `date`, `population` (residents at the start of the
# day) and `births` (on that day, empty for the final day start). A sidecar
# `<output>.toml` records inputs, SHA-256 digests and options.

using RSVSeasonality
using Dates
using Printf
using SHA
using TOML

const AUDITED_YEARS = 2013:2019

const PRESETS = Dict(
    "hhs1" => ["US-09", "US-23", "US-25", "US-33", "US-44", "US-50"],
    "hhs2-states" => ["US-34", "US-36"],
    "hhs5" => ["US-17", "US-18", "US-26", "US-27", "US-39", "US-55"],
)

# Minimal RFC 4180 reader: quoted fields may hold commas, quotes and newlines.
function read_csv(path)
    text = read(path, String)
    startswith(text, '﻿') && (text = text[nextind(text, 1):end])
    rows = Vector{Vector{String}}()
    row, field = String[], IOBuffer()
    quoted, i = false, firstindex(text)
    while i <= lastindex(text)
        c = text[i]
        if quoted
            if c == '"'
                next = nextind(text, i)
                if next <= lastindex(text) && text[next] == '"'
                    write(field, '"')
                    i = next
                else
                    quoted = false
                end
            else
                write(field, c)
            end
        elseif c == '"'
            quoted = true
        elseif c == ','
            push!(row, String(take!(field)))
        elseif c == '\n' || c == '\r'
            if c == '\r' && nextind(text, i) <= lastindex(text) && text[nextind(text, i)] == '\n'
                i = nextind(text, i)
            end
            push!(row, String(take!(field)))
            push!(rows, row)
            row = String[]
        else
            write(field, c)
        end
        i = nextind(text, i)
    end
    quoted && error("$(path): unterminated quoted field")
    if position(field) > 0 || !isempty(row)
        push!(row, String(take!(field)))
        push!(rows, row)
    end
    isempty(rows) && error("$(path): empty CSV")
    header = first(rows)
    allunique(header) || error("$(path): duplicate CSV columns")
    records = map(rows[2:end]) do values
        length(values) == length(header) || error("$(path): ragged row $(values)")
        Dict(zip(header, values))
    end
    return header, records
end

function require_columns(path, header, columns)
    missing_columns = setdiff(columns, header)
    isempty(missing_columns) || error("$(path): missing columns $(join(missing_columns, ", "))")
end

# Population ID (JP-13, US-09) to the natality location code (13, 09).
natality_code(location) = last(split(location, '-'))

function population_series(path, locations, country)
    header, records = read_csv(path)
    require_columns(path, header, ["location_id", "reference_date", "population_total"])
    totals = Dict{Date, Float64}()
    seen = Dict{Date, Set{String}}()
    for record in records
        location = record["location_id"]
        location in locations || continue
        date = Date(record["reference_date"])
        value = parse(Float64, record["population_total"])
        (isfinite(value) && value > 0) || error("$(path): nonpositive population for $(location)")
        location in get!(seen, date, Set{String}()) &&
            error("$(path): duplicate population for $(location) on $(date)")
        push!(seen[date], location)
        totals[date] = get(totals, date, 0.0) + value
    end
    isempty(totals) && error("$(path): no population rows for $(join(locations, ", "))")
    for (date, present) in seen
        present == Set(locations) ||
            error("$(path): $(date) lacks $(join(setdiff(locations, present), ", "))")
    end
    reference_month = country == "JP" ? 10 : 7
    dates = [Date(year, reference_month, 1) for year in AUDITED_YEARS]
    for date in dates
        haskey(totals, date) || error("$(path): missing population for $(date)")
    end
    length(totals) == length(dates) || error("$(path): unexpected population reference dates")
    return dates, [totals[d] for d in dates]
end

function monthly_births(path, locations, country)
    header, records = read_csv(path)
    require_columns(path, header, ["year", "month", "location_id", "births"])
    if country == "JP"
        require_columns(path, header, ["male", "female"])
    elseif "male" in header || "female" in header
        error("$(path): expected the US natality schema")
    end
    codes = Set(natality_code.(locations))
    totals = Dict{Tuple{Int, Int}, Float64}()
    seen = Dict{Tuple{Int, Int}, Set{String}}()
    for record in records
        code = record["location_id"]
        (code in codes && record["month"] != "annual") || continue
        key = (parse(Int, record["year"]), parse(Int, record["month"]))
        (key[1] in AUDITED_YEARS && 1 <= key[2] <= 12) ||
            error("$(path): unexpected monthly births period $(key)")
        code in get!(seen, key, Set{String}()) && error("$(path): duplicate births for $(code) in $(key)")
        push!(seen[key], code)
        value = parse(Float64, record["births"])
        (isfinite(value) && value >= 0) || error("$(path): invalid births for $(code) in $(key)")
        totals[key] = get(totals, key, 0.0) + value
    end
    isempty(totals) && error("$(path): no monthly births for $(join(sort(collect(codes)), ", "))")
    for (key, present) in seen
        present == codes || error("$(path): $(key) lacks $(join(setdiff(codes, present), ", "))")
    end
    for year in AUDITED_YEARS, month in 1:12
        haskey(totals, (year, month)) || error("$(path): missing births for $(year)-$(month)")
    end
    return totals
end

function opening_demography(path, locations, country)
    header, records = read_csv(path)
    require_columns(path, header, ["location_id", "reference_date", "population_total", "december_births"])
    reference_date = Date(2012, country == "JP" ? 10 : 7, 1)
    seen = Set{String}()
    population, births = 0.0, 0.0
    for record in records
        location = record["location_id"]
        location in locations || continue
        location in seen && error("$(path): duplicate 2012 inputs for $(location)")
        Date(record["reference_date"]) == reference_date ||
            error("$(path): expected $(reference_date) for $(location)")
        people = parse(Float64, record["population_total"])
        count = parse(Float64, record["december_births"])
        (isfinite(people) && people > 0) || error("$(path): invalid 2012 population for $(location)")
        (isfinite(count) && count >= 0) || error("$(path): invalid December 2012 births for $(location)")
        population += people
        births += count
        push!(seen, location)
    end
    seen == Set(locations) || error("$(path): 2012 inputs lack $(join(setdiff(locations, seen), ", "))")
    return reference_date, population, births
end

function daily_demography(population_path, births_path, locations, start, finish;
                          burn_in=:flat, opening_2012=nothing)
    finish >= start || error("--end must not precede --start")
    isempty(locations) && error("at least one location is required")
    all(location -> occursin(r"^(JP|US)-[0-9]{2}$", location), locations) ||
        error("locations must use two-digit JP- or US- IDs")
    allunique(locations) || error("locations must be unique")
    country = first(split(first(locations), '-'))
    all(location -> startswith(location, country * "-"), locations) ||
        error("locations must come from the same country")
    days = Dates.value(finish - start) + 1
    model_day(date) = Dates.value(date - start) + 1

    reference_dates, reference_population = population_series(population_path, locations, country)
    totals = monthly_births(births_path, locations, country)
    if opening_2012 !== nothing
        date, people, december_births = opening_demography(opening_2012, locations, country)
        pushfirst!(reference_dates, date)
        pushfirst!(reference_population, people)
        totals[(2012, 12)] = december_births
    end
    population = interpolate_population(model_day.(reference_dates), reference_population, days;
                                        before=burn_in, after=burn_in)

    periods, period_births = UnitRange{Int}[], Float64[]
    month_start = firstdayofmonth(start)
    while month_start <= finish
        month_end = lastdayofmonth(month_start)
        source_year = clamp(year(month_start), first(AUDITED_YEARS), last(AUDITED_YEARS))
        month_number = month(month_start)
        total = get(totals, (year(month_start), month_number), totals[(source_year, month_number)])
        first_day, last_day = max(month_start, start), min(month_end, finish)
        push!(periods, model_day(first_day):model_day(last_day))
        push!(period_births, total * (Dates.value(last_day - first_day) + 1) / daysinmonth(month_start))
        month_start = month_end + Day(1)
    end
    births = spread_period_births(periods, period_births, days)
    return Demography(population, births), reference_dates
end

function parse_arguments(args)
    options = Dict{String, String}("--burn-in" => "flat")
    i = 1
    while i <= length(args)
        key = args[i]
        key in ("--population", "--births", "--locations", "--start", "--end", "--output", "--burn-in",
                "--opening-2012") ||
            error("unknown argument $(key)")
        i < length(args) || error("$(key) needs a value")
        options[key] = args[i + 1]
        i += 2
    end
    for key in ("--population", "--births", "--locations", "--start", "--end", "--output")
        haskey(options, key) || error("missing $(key)")
    end
    options["--burn-in"] in ("flat", "linear") || error("--burn-in must be flat or linear")
    return options
end

function main(args)
    options = parse_arguments(args)
    spec = options["--locations"]
    locations = get(PRESETS, spec, String.(split(spec, ',')))
    start, finish = Date(options["--start"]), Date(options["--end"])
    burn_in = Symbol(options["--burn-in"])
    population_path, births_path = options["--population"], options["--births"]
    opening_2012 = get(options, "--opening-2012", nothing)
    inputs = [("population", population_path), ("births", births_path)]
    opening_2012 === nothing || push!(inputs, ("opening_2012", opening_2012))
    output = options["--output"]
    sidecar = output * ".toml"
    for destination in (output, sidecar), (_, input) in inputs
        Base.Filesystem.samefile(destination, input) &&
            error("output path $(destination) aliases input $(input)")
    end

    digests = Dict(name => bytes2hex(open(sha256, path)) for (name, path) in inputs)
    demography, reference_dates = daily_demography(population_path, births_path, locations,
                                                   start, finish; burn_in=burn_in, opening_2012=opening_2012)
    metadata = Dict(
        "script" => "scripts/build_daily_demography.jl",
        "locations" => locations,
        "locations_argument" => spec,
        "start" => string(start),
        "end" => string(finish),
        "burn_in_population" => string(burn_in),
        "births_source_years" => [first(AUDITED_YEARS), last(AUDITED_YEARS)],
        "population_reference_dates" => string.(reference_dates),
        "generated_utc" => Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SS") * "Z",
    )
    opening_2012 === nothing || (metadata["opening_births_month"] = "2012-12")
    for (name, path) in inputs
        digest = digests[name]
        bytes2hex(open(sha256, path)) == digest || error("input changed while reading $(path)")
        metadata[name * "_input"] = basename(path)
        metadata[name * "_sha256"] = digest
    end

    directory = mkpath(dirname(abspath(output)))
    mktempdir(directory) do staging
        staged_output = joinpath(staging, "demography.csv")
        staged_sidecar = joinpath(staging, "demography.toml")
        open(staged_output, "w") do io
            println(io, "date,population,births")
            for t in eachindex(demography.population)
                # Shortest round-trip representations for the daily values.
                births = t <= model_days(demography) ? string(demography.births[t]) : ""
                println(io, start + Day(t - 1), ",", string(demography.population[t]), ",", births)
            end
        end
        metadata["output_sha256"] = bytes2hex(open(sha256, staged_output))
        open(staged_sidecar, "w") do io
            TOML.print(io, metadata; sorted=true)
        end
        # Publish the sidecar last so its digest can verify the resulting pair.
        Base.Filesystem.rename(staged_output, output)
        Base.Filesystem.rename(staged_sidecar, sidecar)
    end
    @printf("%s: %d days, population %.0f to %.0f, %.0f births\n", output, model_days(demography),
            first(demography.population), last(demography.population), sum(demography.births))
    return nothing
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
