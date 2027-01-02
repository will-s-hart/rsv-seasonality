module M9FittingInputs

using Dates
using RSVSeasonality: Demography, JapanObservation, SentinelSites, ReportingUnknown,
    USObservation, ReportedTests, PCR, GeographicTarget, GeographicWeek
import RSVSeasonality: _geographic_reporting_offset
using TOML

include("m9_bundle_format.jl")
using .M9BundleFormat: read_table, geography, parse_measurement, day_index, native_week_starts,
    FIRST_DAY, LAST_DAY, TERMINAL_DAY, WEATHER_COLUMNS, WEEKLY_COLUMNS, DEMOGRAPHY_HEADER,
    STATE_POPULATION_HEADER, COVERAGE_HEADER

export read_m9_bundle, available_locations, renewal_demography, weekly_observation,
    geographic_fold_inputs, geographic_observations

const DailyValue = Union{Missing, Float64}
const DailyValues = Vector{DailyValue}
const DEMOGRAPHY_COLUMNS = split(DEMOGRAPHY_HEADER, ',')
const STATE_POPULATION_COLUMNS = split(STATE_POPULATION_HEADER, ',')
const COVERAGE_COLUMNS = split(COVERAGE_HEADER, ',')

struct NativeWeek
    start_date::Date
    end_date::Date
    days::UnitRange{Int}
    source_week_year::Int
    source_week_code::Union{Missing, String}
    count::Union{Missing, Int}
    denominator::Union{Missing, Int}
    source_outlier::Union{Missing, Bool}
    coverage::String
    split::Union{Missing, Symbol}
end

struct MemberWeather
    id::String
    temperature_c::DailyValues
    specific_humidity_g_kg::DailyValues
    precipitation_mm::DailyValues
    population::DailyValues
    population_share::DailyValues
end

struct LocationCoverage
    weeks_present::Int
    weeks_with_exposure::Int
    temperature_missing_days::Int
    humidity_missing_days::Int
    rainfall_missing_days::Int
    population_missing_days::Int
    births_missing_days::Int
    population_2017_07_01::Union{Missing, Float64}
    status::String
    reason::String
end

struct FittingLocation
    id::String
    country_code::String
    name::String
    source_region_id::String
    source_calendar::String
    dates::StepRange{Date, Day}
    weeks::Vector{NativeWeek}
    population::DailyValues
    births::DailyValues
    members::Vector{MemberWeather}
    coverage::LocationCoverage
end

struct FittingBundle
    data_kind::String
    locations::Vector{FittingLocation}
end

function Base.getindex(bundle::FittingBundle, id::AbstractString)
    index = findfirst(location -> location.id == id, bundle.locations)
    isnothing(index) && throw(KeyError(id))
    return bundle.locations[index]
end

optional(f, value) = isempty(value) ? missing : f(value)
optional_float(value) = optional(text -> parse(Float64, text), value)

# Read one typed series per geography, in the format's expected date order.
# Checking the keys as we assign values prevents gaps or ordering errors from
# moving later data onto the wrong model day.
function read_series(row_value, path, columns, ids, expected_dates)
    rows = read_table(path, columns)
    id_column, date_column = columns[1:2]
    row_index = 0
    result = map(ids) do id
        map(expected_dates(id)) do date
            row_index += 1
            row_index <= length(rows) || error("$(path): missing row for $(id) on $(date)")
            row = rows[row_index]
            row[id_column] == id && row[date_column] == string(date) ||
                error("$(path): expected row for $(id) on $(date)")
            row_value(row, date)
        end
    end
    row_index == length(rows) || error("$(path): unexpected extra rows")
    return Dict(zip(ids, result))
end

function read_weeks(path, ids, countries; outcomes::Bool=true)
    return read_series(path, WEEKLY_COLUMNS, ids, id -> native_week_starts(countries[id])) do row, start
        finish = start + Day(6)
        source_year = year(start + Day(3))
        row["week_end"] == string(finish) && row["source_week_year"] == string(source_year) ||
            error("$(path): unexpected end date or source year for $(row["location_id"]) on $(start)")
        country = countries[row["location_id"]]
        first_day = day_index(start, FIRST_DAY[country])
        return NativeWeek(start, finish, first_day:(first_day + 6), source_year,
                          optional(identity, row["source_week_code"]),
                          outcomes ? parse_measurement(Int, row["count"], path) : missing,
                          parse_measurement(Int, row["denominator"], path),
                          outcomes ? optional(value -> parse(Bool, value), row["source_outlier"]) : missing,
                          row["coverage"], optional(Symbol, row["split"]))
    end
end

function read_demography(path, ids, countries)
    return read_series(path, DEMOGRAPHY_COLUMNS, ids, id -> FIRST_DAY[countries[id]]:TERMINAL_DAY) do row, date
        population = parse_measurement(Float64, row["population"], path; strictly_positive=true)
        births = parse_measurement(Float64, row["births"], path)
        date == TERMINAL_DAY && !ismissing(births) && error("$(path): terminal births must be blank")
        return (population, births)
    end
end

function read_coverage(path, ids)
    rows = read_table(path, COVERAGE_COLUMNS)
    [row["location_id"] for row in rows] == ids || error("$(path): expected one coverage row per location")
    return map(rows) do row
        counts = [parse(Int, row[column]) for column in COVERAGE_COLUMNS[2:8]]
        return LocationCoverage(counts..., optional_float(row["population_2017_07_01"]),
                                row["status"], row["reason"])
    end
end

"""
    read_m9_bundle(directory; outcomes=true)

Read the staged version 1 bundle into ordered fitting locations, including
locations with missing inputs. Use `bundle[id]` to retrieve a location.
Set `outcomes=false` to skip parsing case counts and source outlier flags.
Weekly denominators, native dates and coverage remain available.
"""
function read_m9_bundle(directory; outcomes::Bool=true)
    path(name) = joinpath(directory, name)
    manifest = TOML.parsefile(path("manifest.toml"))
    get(manifest, "schema_version", nothing) === 1 || error("expected M9 bundle schema version 1")

    g = geography(path("locations.csv"), path("hhs_members.csv"))
    dates(id) = FIRST_DAY[g.countries[id]]:LAST_DAY
    prefectures = filter(id -> g.countries[id] == "JP", g.ids)
    weather_path = path("weather_daily.csv")
    weather = read_series(weather_path, WEATHER_COLUMNS, vcat(prefectures, g.states),
                          id -> FIRST_DAY[startswith(id, "US-") ? "US" : "JP"]:LAST_DAY) do row, _
        return (optional_float(row["temperature_c"]), optional_float(row["specific_humidity_g_kg"]),
                optional_float(row["precipitation_mm"]))
    end
    daily = read_demography(path("demography_daily.csv"), g.ids, g.countries)
    state_path = path("state_population_daily.csv")
    states = read_series(state_path, STATE_POPULATION_COLUMNS, g.states,
                         _ -> FIRST_DAY["US"]:TERMINAL_DAY) do row, _
        return parse_measurement(Float64, row["population"], state_path; strictly_positive=true)
    end
    weeks = read_weeks(path("weekly.csv"), g.ids, g.countries; outcomes)
    coverage = read_coverage(path("coverage.csv"), g.ids)

    locations = map(zip(g.locations, coverage)) do (row, availability)
        id = row["location_id"]
        day_dates = dates(id)
        population = DailyValue[first(day) for day in daily[id]]
        births = DailyValue[last(daily[id][day]) for day in eachindex(day_dates)]
        member_ids = g.members[id]
        member_populations = row["country_code"] == "JP" ? [population] : [states[m] for m in member_ids]
        # A missing member population leaves every share on that day undefined.
        # Member weather gaps have no effect on the shares.
        totals = sum(member_populations)
        members = map(member_ids, member_populations) do member, people
            fields = weather[member]
            shares = DailyValue[people[day] / totals[day] for day in eachindex(day_dates)]
            return MemberWeather(member, getindex.(fields, 1), getindex.(fields, 2),
                                 getindex.(fields, 3), people, shares)
        end
        return FittingLocation(id, row["country_code"], row["location_name"], row["source_region_id"],
                               row["source_calendar"], day_dates, weeks[id], population, births,
                               members, availability)
    end
    return FittingBundle(manifest["data_kind"], locations)
end

"""
    available_locations(bundle; rainfall=false)

Select locations marked available by staging. Require complete precipitation
too when `rainfall=true`.
"""
function available_locations(bundle::FittingBundle; rainfall=false)
    return filter(bundle.locations) do location
        location.coverage.status == "available" &&
            (!rainfall || location.coverage.rainfall_missing_days == 0)
    end
end

"""
    renewal_demography(location)

Use complete daily population and births to construct the renewal model's
`Demography`, including the population at the start of the terminal day.
"""
function renewal_demography(location::FittingLocation)
    if any(ismissing, location.population) || any(ismissing, location.births)
        throw(ArgumentError("incomplete daily demography for $(location.id)"))
    end
    return Demography(Float64.(location.population), Float64.(location.births))
end

"""
    weekly_observation(location, week)
    weekly_observation(country_code, week)

Construct the model's observation for a week with a count and positive
denominator, or return `missing`. Choose the weeks for each fold separately.
"""
weekly_observation(location::FittingLocation, week::NativeWeek) =
    weekly_observation(location.country_code, week)

function weekly_observation(country_code::AbstractString, week::NativeWeek)
    (ismissing(week.count) || ismissing(week.denominator) || iszero(week.denominator)) && return missing
    if country_code == "JP"
        return JapanObservation(week.count, SentinelSites(week.denominator, ReportingUnknown))
    end
    country_code == "US" || throw(ArgumentError("unsupported country $country_code"))
    return USObservation(PCR, week.count, ReportedTests(PCR, week.denominator);
                         source_outlier=week.source_outlier)
end

# The geographic comparison has one outer evaluation window. The preliminary
# train/tune split is available to choose settings within retained locations.
_geographic_week(week) =
    Date(2013, 1, 1) <= week.start_date <= week.end_date <= LAST_DAY

_geographic_reporting_offset(location::FittingLocation) =
    _geographic_reporting_offset(location.country_code, first(location.population),
                                 Iterators.filter(_geographic_week, location.weeks))

"""
    geographic_fold_inputs(bundle, fold; rainfall=false)

Return retained fitting locations and outcome-free prediction targets for one
geographic fold. Prepare every target independently of its surveillance
coverage, even if it has no observed responses. Target weeks carry dates,
model-day ranges and exposure only. Check target weather and demography
without reading counts or the staged outcome-derived availability status.
"""
function geographic_fold_inputs(bundle::FittingBundle, fold; rainfall=false)
    retained_bundle = FittingBundle(bundle.data_kind,
                                    filter(l -> l.id ∉ fold.targets, bundle.locations))
    retained = available_locations(retained_bundle; rainfall)
    targets = map(fold.targets) do id
        location = bundle[id]
        weeks = [GeographicWeek(week.start_date, week.end_date, week.days, week.denominator)
                 for week in location.weeks if _geographic_week(week)]
        demography = if any(ismissing, location.population) || any(ismissing, location.births)
            missing
        else
            renewal_demography(location)
        end
        weather_available = all(location.members) do member
            !any(ismissing, member.temperature_c) &&
            !any(ismissing, member.specific_humidity_g_kg) &&
            !any(ismissing, member.population_share) &&
            (!rainfall || !any(ismissing, member.precipitation_mm))
        end
        return GeographicTarget(location.id, location.country_code, location.dates, location.members,
                                demography, weather_available, weeks)
    end
    return (; retained, targets)
end

"""
    geographic_observations(location)

Read the matching target responses for scoring after both models have
produced their outcome-free predictions. Preserve unavailable native weeks
with a `missing` observation.
"""
function geographic_observations(location::FittingLocation)
    return Dict((location.id, week.start_date, week.end_date) =>
                weekly_observation(location, week)
                for week in location.weeks if _geographic_week(week))
end

end # module
