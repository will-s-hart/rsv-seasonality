# See paper/figure-five-fit-and-climate.md for the inputs and plotting command.
module M13FigureFive

using Dates: Date, Day, dayofweek
using RSVSeasonality: climate_rises, _climate_coverage, _paired_log_gain, _training_comparison

include("simulation_detection_summary.jl")

export figure_five_summary, write_figure_five

const SETTINGS = (
    ("shared", "Temperature and humidity", :without_rain, 2),
    ("rainfall", "With rainfall", :with_rain, 3),
    ("japan_baseline_change", "Japan baseline change", :japan_baseline_change, 2),
)
const START_DATE = Date(2013, 1, 1)
const END_DATE = Date(2017, 12, 31)
const WEATHER_LEVELS = range(-1, 1; length=41)

finite_number(x) = x isa Real && !(x isa Bool) && isfinite(x)

function calibration_cutoffs(paths)
    planned, _ = planned_detection_datasets(; local_responses=false)
    sources = Dict(map(collect(paths)) do (name, path)
        source = realpath(path)
        basename(source) == "$name-comparison.csv" ||
            throw(ArgumentError("expected the calibration batch's $name-comparison.csv"))
        return name => source
    end)
    return Dict(map(SETTINGS) do (name, _, _, _)
        result = if haskey(sources, name)
            path = sources[name]
            comparisons, _ = read_comparisons(read(path, String), path; allow_empty=true)
            calibrate_gain(complete_comparisons(comparisons, planned, path), 0.05)
        else
            (; scenario="monotonic", total=length(planned), unusable=length(planned),
               alpha=0.05, status="not_supplied", cutoff=missing)
        end
        name => result
    end)
end

function planned_weeks(coverage)
    plan = _climate_coverage(coverage)
    for location in values(plan)
        start_day = location.country_code == "JP" ? 1 : 7
        for (_, start, stop) in keys(location.weeks)
            start isa Date && stop isa Date && START_DATE <= start <= stop <= END_DATE &&
                stop == start + Day(6) && dayofweek(start) == start_day ||
                throw(ArgumentError("planned weeks must be complete native weeks in 2013–2017"))
        end
    end
    return plan
end

mass_at(masses, key) = ismissing(masses) ? missing : get(masses, key, missing)

function score_locations(plan, unconstrained, monotonic)
    for masses in (unconstrained, monotonic)
        ismissing(masses) && continue
        for (key, value) in pairs(masses)
            key isa Tuple && length(key) == 3 && haskey(plan, first(key)) &&
                haskey(plan[first(key)].weeks, key) ||
                throw(ArgumentError("a fit score is outside the planned calendar: $key"))
            (ismissing(value) || finite_number(value) || value == -Inf) ||
                throw(ArgumentError("invalid weekly log mass at $key"))
        end
    end
    return map(sort!(collect(keys(plan)))) do id
        location = plan[id]
        rows = map(sort!(collect(keys(location.weeks)))) do key
            free_mass, mono_mass = mass_at(unconstrained, key), mass_at(monotonic, key)
            # A supplied mass states that the fit used an observation on that week.
            observed = location.weeks[key] || !ismissing(free_mass) || !ismissing(mono_mass)
            paired = observed && !ismissing(free_mass) && !ismissing(mono_mass)
            return (; key, observed, paired, free_mass, mono_mass)
        end
        observed_weeks = count(row -> row.observed, rows)
        paired = filter(row -> row.paired, rows)
        paired_weeks = length(paired)
        free = isempty(paired) ? missing : sum(row -> row.free_mass, paired)
        mono = isempty(paired) ? missing : sum(row -> row.mono_mass, paired)
        gain = isempty(paired) ? missing : _paired_log_gain(free, mono)
        return (; id, location.country_code, rows, observed_weeks, paired_weeks,
                unconstrained_log_mass=free, monotonic_log_mass=mono,
                complete_comparison=observed_weeks > 0 && paired_weeks == observed_weeks &&
                                    finite_number(free) && finite_number(mono) && finite_number(gain))
    end
end

physical(value, scale) = scale.centre + scale.sd * value
standardise(value, scale) = (value - scale.centre) / scale.sd

# Keep the prepared panel's member order, days and population shares. Use
# the exact coordinates directly when the shared and fitted scales agree.
function weather_on_fit_scale(weather, fit_scale)
    original = weather.scale[1:length(fit_scale)]
    return map(weather.rows) do row
        coordinates = map(row.weather) do x
            map(x[1:length(fit_scale)], original, fit_scale) do value, from, to
                from == to ? value : standardise(physical(value, from), to)
            end
        end
        return (; row..., weather=coordinates)
    end
end

function curve_on_common_weather(climate, weather, path, n)
    unavailable = fill(missing, length(path))
    (ismissing(climate) || length(weather.scale) < n) &&
        return (; shape=missing, multiplier=unavailable)
    fit_scale = Tuple(climate.scale)
    length(fit_scale) == n && all(s -> finite_number(s.centre) && finite_number(s.sd) && s.sd > 0, fit_scale) ||
        throw(ArgumentError("climate effect requires the weather scale from its fitting configuration"))
    panel = weather_on_fit_scale(weather, fit_scale)
    shape = climate_rises(x -> climate.surface(Tuple(x)), panel)
    coordinates = map(path) do point
        map(standardise, point[1:n], fit_scale)
    end
    # The common reference is the middle of the plotted temperature/humidity
    # path, with the same fixed rainfall as all other points in the rain curve.
    centre = coordinates[cld(length(path), 2)]
    supported(x) = _climate_coverage(panel, x, 0.25, 14, 2).supported
    reference = supported(centre) ? climate.surface(centre) : missing
    finite_number(reference) || return (; shape, multiplier=unavailable)
    multiplier = map(coordinates) do x
        effect = supported(x) ? climate.surface(x) : missing
        finite_number(effect) || return missing
        value = exp(effect - reference)
        return finite_number(value) && value > 0 ? value : missing
    end
    return (; shape, multiplier)
end

"""
    figure_five_summary(coverage, fits, calibrations, weather)

Supply the common native-week plan, with one record per eligible location
containing `id`, `country_code` and a `weeks` dictionary. Keys are
`(location_id, week_start, week_end)` and values indicate whether
surveillance supplies an eligible observation. Include known unavailable
weeks. Supply only complete native weeks in 2013–2017.

Key both `fits` and `calibrations` by configuration name (`"shared"`,
`"rainfall"` or `"japan_baseline_change"`). Omit an unavailable entry.
Each fit entry contains the selected `unconstrained` and `monotonic`
week-to-log-mass dictionaries, or `missing` for an unusable fit. It also
contains `climate=(surface=..., scale=...)` from the qualified unconstrained
fit, or `climate=missing`. The surface takes one tuple of standardised
weather and gives the shared log climate effect alone. Each calibration
path is its batch's `<configuration>-comparison.csv` for the same fitting and
selection procedure as the key's training fit. A missing planned replicate
or unusable calibration fit leaves the corresponding cutoff blank.

Supply a common weather panel from `prepare_climate_panel` with only
2013–2017 reference days. Include rainfall if available. The displayed
path runs through paired training means plus or minus one standard
deviation. Hold rainfall fixed at the common mean of log(1 + daily mm).
Evaluate each curve on its fit's scale and divide by its fitted multiplier
at the middle of the path. Require joint support within 0.25 fitted SD
on 14 population-weighted days in at least two locations at each plotted
point and at the reference. The separate three-point shape criterion uses
the same thresholds at each fit's own standardised endpoints and midpoint.
"""
function figure_five_summary(coverage, fits, calibrations, weather)
    configuration_names = first.(SETTINGS)
    all(k -> k in configuration_names, keys(fits)) &&
        all(k -> k in configuration_names, keys(calibrations)) ||
        throw(ArgumentError("unknown Figure 5 fitting configuration"))
    length(weather.scale) in (2, 3) && !isempty(weather.rows) ||
        throw(ArgumentError("expected a prepared temperature and humidity weather panel"))
    plan = planned_weeks(coverage)
    length(weather.rows) == length(plan) && Set(row.id for row in weather.rows) == Set(keys(plan)) ||
        throw(ArgumentError("weather must cover the same planned locations as surveillance"))
    cutoffs = calibration_cutoffs(calibrations)
    path = map(WEATHER_LEVELS) do z
        length(weather.scale) == 2 ?
            (physical(z, weather.scale[1]), physical(z, weather.scale[2])) :
            (physical(z, weather.scale[1]), physical(z, weather.scale[2]), weather.scale[3].centre)
    end
    summaries = map(SETTINGS) do (configuration, setting, column, n)
        fit = get(fits, configuration, (; unconstrained=missing, monotonic=missing, climate=missing))
        scores = score_locations(plan, fit.unconstrained, fit.monotonic)
        calibration = cutoffs[configuration]
        curve = curve_on_common_weather(fit.climate, weather, path, n)
        shape = curve.shape
        usable_shape = !ismissing(shape) && !ismissing(shape.supported_interior_minimum)
        cold_dry = usable_shape ? shape.cold_rise > 0 : missing
        hot_humid = usable_shape ? shape.hot_rise > 0 : missing
        interpretation = (; scores, calibration.cutoff, cold_dry, hot_humid)
        training = _training_comparison(interpretation, plan)
        return (; configuration, setting, column, calibration, training, interpretation, curve)
    end
    reference = (; temperature_c=weather.scale[1].centre,
                 specific_humidity_g_kg=weather.scale[2].centre,
                 rainfall_mm=length(weather.scale) == 3 ? expm1(weather.scale[3].centre) : missing)
    return (; summaries, path, reference)
end

csv_row(io, fields...) = println(io, join((coalesce(value, "") for value in fields), ','))

"""
    write_figure_five(directory, summary; include_japan_baseline=false)

Write the two Figure 5 renderer inputs. Include the Japan baseline-change
sensitivity in the main figure when the full interpretation requires it.
All three comparisons remain in `summary.summaries` for the supplement
and for passing `interpretation` to `interpret_climate_comparison`.
"""
function write_figure_five(directory, summary; include_japan_baseline=false)
    mkpath(directory)
    comparisons = include_japan_baseline ? summary.summaries : summary.summaries[1:2]
    open(joinpath(directory, "fit-gains.csv"), "w") do io
        csv_row(io, "setting", "gain", "cutoff")
        for comparison in comparisons
            csv_row(io, comparison.setting, comparison.training.gain, comparison.training.cutoff)
        end
    end
    open(joinpath(directory, "climate-effects.csv"), "w") do io
        csv_row(io, "weather_index", "temperature_c", "specific_humidity_g_kg",
                (comparison.column for comparison in comparisons)...)
        for (i, point) in enumerate(summary.path)
            csv_row(io, i, point[1], point[2],
                    (comparison.curve.multiplier[i] for comparison in comparisons)...)
        end
    end
    return nothing
end

end # module
