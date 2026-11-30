#!/usr/bin/env julia
#
# Build daily renewal-model demography for one model location from the audited
# annual population panel and monthly natality CSVs.
#
# Population: resident totals at each panel's reference date (October 1 for
# Japan, July 1 for US states), summed over the component geographies and
# interpolated linearly to day starts. Births: monthly totals summed over the
# components and spread uniformly within each month. Outside the audited
# 2013-2019 span (e.g. a burn-in), population is held flat or extended
# linearly, and each month's births reuse the same calendar month of the
# nearest audited year. Months cut by the model start or end keep the full
# month's daily rate.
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

function population_series(path, locations)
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
    dates = sort(collect(keys(totals)))
    return dates, [totals[d] for d in dates]
end

function monthly_births(path, locations)
    header, records = read_csv(path)
    require_columns(path, header, ["year", "month", "location_id", "births"])
    codes = Set(natality_code.(locations))
    totals = Dict{Tuple{Int, Int}, Float64}()
    seen = Dict{Tuple{Int, Int}, Set{String}}()
    for record in records
        code = record["location_id"]
        (code in codes && record["month"] != "annual") || continue
        key = (parse(Int, record["year"]), parse(Int, record["month"]))
        1 <= key[2] <= 12 || error("$(path): invalid month $(record["month"])")
        code in get!(seen, key, Set{String}()) && error("$(path): duplicate births for $(code) in $(key)")
        push!(seen[key], code)
        totals[key] = get(totals, key, 0.0) + parse(Float64, record["births"])
    end
    isempty(totals) && error("$(path): no monthly births for $(join(sort(collect(codes)), ", "))")
    for (key, present) in seen
        present == codes || error("$(path): $(key) lacks $(join(setdiff(codes, present), ", "))")
    end
    years = sort(unique(first.(collect(keys(totals)))))
    for year in years, month in 1:12
        haskey(totals, (year, month)) || error("$(path): missing births for $(year)-$(month)")
    end
    return totals, first(years), last(years)
end

function daily_demography(population_path, births_path, locations, start, finish; burn_in=:flat)
    finish >= start || error("--end must not precede --start")
    days = Dates.value(finish - start) + 1
    model_day(date) = Dates.value(date - start) + 1

    reference_dates, reference_population = population_series(population_path, locations)
    population = interpolate_population(model_day.(reference_dates), reference_population, days;
                                        before=burn_in, after=burn_in)

    totals, first_year, last_year = monthly_births(births_path, locations)
    periods, period_births = UnitRange{Int}[], Float64[]
    month_start = firstdayofmonth(start)
    while month_start <= finish
        month_end = lastdayofmonth(month_start)
        source_year = clamp(year(month_start), first_year, last_year)
        total = totals[(source_year, month(month_start))]
        first_day, last_day = max(month_start, start), min(month_end, finish)
        push!(periods, model_day(first_day):model_day(last_day))
        push!(period_births, total * (Dates.value(last_day - first_day) + 1) / daysinmonth(month_start))
        month_start = month_end + Day(1)
    end
    births = spread_period_births(periods, period_births, days)
    return Demography(population, births), (; reference_dates, first_year, last_year)
end

function parse_arguments(args)
    options = Dict{String, String}("--burn-in" => "flat")
    i = 1
    while i <= length(args)
        key = args[i]
        key in ("--population", "--births", "--locations", "--start", "--end", "--output", "--burn-in") ||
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
    demography, span = daily_demography(options["--population"], options["--births"], locations,
                                        start, finish; burn_in=burn_in)

    output = options["--output"]
    mkpath(dirname(abspath(output)))
    temporary = output * ".partial"
    open(temporary, "w") do io
        println(io, "date,population,births")
        for t in eachindex(demography.population)
            # Shortest round-trip representations, so daily values sum back to the totals.
            births = t <= model_days(demography) ? string(demography.births[t]) : ""
            println(io, start + Day(t - 1), ",", string(demography.population[t]), ",", births)
        end
    end
    mv(temporary, output; force=true)
    open(output * ".toml", "w") do io
        println(io, "script = \"scripts/build_daily_demography.jl\"")
        println(io, "locations = [", join(("\"$(l)\"" for l in locations), ", "), "]")
        println(io, "locations_argument = \"$(spec)\"")
        println(io, "start = \"$(start)\"")
        println(io, "end = \"$(finish)\"")
        println(io, "burn_in_population = \"$(burn_in)\"")
        println(io, "births_source_years = [$(span.first_year), $(span.last_year)]")
        println(io, "population_reference_dates = [",
                join(("\"$(d)\"" for d in span.reference_dates), ", "), "]")
        for (name, path) in (("population", options["--population"]), ("births", options["--births"]))
            println(io, "$(name)_input = \"$(basename(path))\"")
            println(io, "$(name)_sha256 = \"$(bytes2hex(open(sha256, path)))\"")
        end
        println(io, "generated_utc = \"$(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SS"))Z\"")
    end
    @printf("%s: %d days, population %.0f to %.0f, %.0f births\n", output, model_days(demography),
            first(demography.population), last(demography.population), sum(demography.births))
    return nothing
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
