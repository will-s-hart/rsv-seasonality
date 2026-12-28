module M9BundleFormat

using Dates

module DemographyInputCSV
include("build_daily_demography.jl")
end

using .DemographyInputCSV: read_csv, require_columns, natality_code

const FIRST_DAY = Dict("JP" => Date(2012, 12, 31), "US" => Date(2012, 12, 30))
const LAST_DAY = Date(2017, 12, 31)
const TERMINAL_DAY = LAST_DAY + Day(1)
const LOCATION_COLUMNS = split("location_id,country_code,location_name,source_region_id,source_calendar", ',')
const MEMBER_COLUMNS = split("location_id,state_id,state_name", ',')
const WEATHER_FIELDS = ("temperature_c", "specific_humidity_g_kg", "precipitation_mm")
const WEATHER_COLUMNS = ["weather_id", "date", WEATHER_FIELDS...]
const WEEKLY_COLUMNS = split("location_id,week_start,week_end,source_week_year,source_week_code,count,denominator,source_outlier,coverage,split", ',')
const DEMOGRAPHY_HEADER = "location_id,date,population,births"
const STATE_POPULATION_HEADER = "state_id,date,population"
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
    return (; locations, ids, countries, members, states=sort!(states))
end

function parse_measurement(::Type{T}, value, path; strictly_positive=false) where T
    isempty(value) && return missing
    number = parse(T, value)
    isfinite(number) && (strictly_positive ? number > 0 : number >= 0) ||
        error("$(path): invalid value $(value)")
    return number
end

# Dates are local day starts. Week starts differ by source calendar.
day_index(date, first_day) = Dates.value(date - first_day) + 1
native_week_starts(country) = range(FIRST_DAY[country]; step=Week(1), length=261)

end # module
