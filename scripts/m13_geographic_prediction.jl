#!/usr/bin/env julia
module GeographicPrediction

include("m10_fit.jl")
using RSVSeasonality: _outbreak_observed_activity
using .M9FittingInputs: FittingBundle

const EXAMPLE = :kyushu_yamaguchi
const MODELS = (:free, :monotonic)
const GRID = (0, 1, 10, 100)
const WINDOW = (Date(2013,1,1), Date(2017,12,31))

function omission(group, kind)
    if group == EXAMPLE
        kind == "synthetic" || error("Kyushu and Yamaguchi require a synthetic panel")
        kyushu = only(f for f in geographic_folds() if f.id == :kyushu)
        return (; id=EXAMPLE, country_code="JP", targets=("JP-35",kyushu.targets...))
    end
    return only(f for f in geographic_folds() if f.id == group)
end

# Keep the transformed opening parameter out of the geographic average.
# The transfer rule uses actual susceptible and infection fractions.
function transfer_fit(retained, tuning)
    (ismissing(tuning.smoothing) || ismissing(tuning.refit) ||
     ismissing(tuning.refit.selected)) && return missing
    (; problem, result) = tuning.refit.selected
    fit = result.fit
    [s.id for s in retained] == [r.id for r in problem.panel] ||
        error("retained locations differ from those fitted")
    shared = (; surface=m10_surface(problem,result), result.reference, result.waning,
              fit.shape, fit.concentration)
    locals = Dict(site.id => GeographicLocalParameters(p[1], opening_susceptible_fraction(p),
                    exp(p[3]), p[4]) for (site,p) in zip(retained,fit.locals))
    return (; shared, locals)
end

function predict_target(shared, target, parameters, context)
    iszero(context) || error("a new location has no fitted context")
    effect = target_climate_effect(shared.surface, target, shared.reference)
    japan = target.country_code == "JP"
    delay = japan ? DELAYS.japan : DELAYS.us
    dispersion = japan ? shared.shape : shared.concentration
    return geographic_renewal_predictions(target, parameters, effect, MODEL, delay, dispersion;
        shared.waning, importation_fraction=IMPORTATION_FRACTION)
end

function fit_and_predict(inputs, fold, model; tuner=tune_network, settings...)
    # No access to the bundle, target observations or full-panel weather
    # scale in the inner comparison or in the retained 2013–2017 refit.
    tuning = Ref{Any}(nothing)
    function train(retained)
        tuning[] = tuner(retained,model; settings...)
        return transfer_fit(retained,tuning[])
    end
    prediction = predict_geographic_fold(train,predict_target,fold,inputs.retained,inputs.targets)
    status = isnothing(tuning[]) ? "no_donors" :
             ismissing(tuning[].smoothing) ? "unresolved_tuning" :
             ismissing(prediction.fit) ? "unresolved_refit" : "ok"
    return (; model, status, tuning=tuning[], prediction)
end

function predict_group(bundle, group; settings...)
    fold = omission(group, bundle.data_kind)
    inputs = geographic_fold_inputs(bundle,fold)
    free, monotonic = map(model -> fit_and_predict(inputs,fold,model; settings...), MODELS)
    return (; fold, inputs.targets, retained=[s.id for s in inputs.retained], free, monotonic)
end

function predicted_activity(predictions, key)
    ismissing(predictions) && return missing
    row = get(predictions, key, missing)
    ismissing(row) && return missing
    d = row.distribution
    return d isa NB2 ? d.mu/row.denominator : d.p
end

function score_group(bundle, group)
    # This is the first use of any omitted counts. Preserve the exposure
    # even when a report or a predictive distribution is missing.
    return map(group.targets) do target
        observations = geographic_observations(bundle[target.id])
        free, mono = (group[m].prediction.predictions[target.id] for m in MODELS)
        score_geographic_predictions(target, observations, free, mono)
    end
end

row(io, values...) = println(io,join(coalesce.(values,""),','))
function write_weekly(io, group, scores)
    println(io,"group,location_id,country_code,week_start,week_end,denominator,observed,paired,free_mass,mono_mass,gain,free_activity,monotonic_activity")
    for site in scores, week in site.rows
        free, mono = (group[m].prediction.predictions[site.id] for m in MODELS)
        row(io,group.fold.id,site.id,site.country_code,week.key[2],week.key[3],week.denominator,
            week.observed,week.paired,week.free_mass,week.mono_mass,week.gain,
            predicted_activity(free,week.key),predicted_activity(mono,week.key))
    end
end

function predicted_outbreaks(site, scores, group)
    origin = first(site.dates)
    starts = [Dates.value(w.start_date-origin) for w in site.weeks]
    native = [w.source_week_year => starts[i] for (i,w) in enumerate(site.weeks)
              if i==1 || w.source_week_year != site.weeks[i-1].source_week_year]
    reports = map(site.weeks) do w
        obs = weekly_observation(site,w)
        ismissing(obs) ? missing : _outbreak_observed_activity(obs)
    end
    years = outbreak_years(starts,reports,native)
    function expected(model)
        predictions = group[model].prediction.predictions[site.id]
        activity = Dict(w.key => predicted_activity(predictions,w.key) for w in scores.rows if w.observed)
        values = [get(activity,(site.id,w.start_date,w.end_date),missing) for w in site.weeks]
        return seasonal_outbreaks(starts,values,years)
    end
    free, mono = expected.((:free,:monotonic))
    observed = seasonal_outbreaks(starts,reports,years)
    return map(eachindex(years)) do i
        year, days = years[i]
        start = ismissing(days) ? missing : origin+Day(first(days))
        stop = ismissing(days) ? missing : origin+Day(last(days))
        (; site.id, year, start, stop, reported=observed[i].count, free=free[i].count,
           monotonic=mono[i].count)
    end
end

function write_outbreaks(io, bundle, group, scores)
    group.fold.id == EXAMPLE && bundle.data_kind == "synthetic" ||
        error("outbreak demonstration is separate from the validation groups")
    println(io,"location_id,year,start_date,end_date,reported,free,monotonic")
    for score in scores, season in predicted_outbreaks(bundle[score.id],score,group)
        row(io,values(season)...)
    end
end

function fit_record(attempt)
    record = Dict{String,Any}("status"=>attempt.status,"donors"=>attempt.prediction.donor_ids)
    t = attempt.tuning
    isnothing(t) && return record
    function candidates(search)
        return [Dict("direction"=>string(c.direction), "diagnostics"=>c.result.diagnostics,
            "log_likelihood"=>c.result.loglikelihood,
            "starts"=>[Dict("objective"=>-r.score,"maximum_gradient"=>r.gradient_maximum,
                            "iterations"=>r.iterations) for r in c.result.runs])
                for c in search.candidates]
    end
    # The default grid is a tuple. TOML arrays of tables need a vector.
    record["tuning"] = map(collect(t.trials)) do trial
        result = Dict{String,Any}("strength"=>trial.smoothing,"candidates"=>candidates(trial))
        ismissing(trial.score) || (result["score_2017"]=trial.score)
        ismissing(trial.selected) || (result["direction"]=string(trial.selected.direction))
        result
    end
    ismissing(t.smoothing) && return record
    record["selected_strength"] = t.smoothing
    record["refits"] = candidates(t.refit)
    if !ismissing(t.refit.selected)
        selected = t.refit.selected
        record["direction"] = string(selected.direction)
        record["coordinates"] = selected.result.fit.z
        record["centre"] = selected.result.reference.centre
        record["weather_scale"] = [Dict("centre"=>s.centre,"sd"=>s.sd) for s in selected.result.reference.scale]
    end
    return record
end

function run_omission(directory, group_id, output; starts=8, iterations=500, seed=SEED,
                      grid=GRID, tuner=tune_network)
    started = now(UTC)
    ispath(output) && error("choose a new result directory")
    manifest = TOML.parsefile(joinpath(directory,"manifest.toml"))
    group_id == EXAMPLE && manifest["data_kind"] != "synthetic" &&
        error("expected simulated reports for the extra omission")
    bundle = read_m9_bundle(directory)
    group = predict_group(bundle,group_id; tuner, grid, starts, iterations, seed)
    scores = score_group(bundle,group)
    example = group_id == EXAMPLE
    out = abspath(output)
    mktempdir(mkpath(dirname(out))) do tmp
        open(io -> write_weekly(io,group,scores), joinpath(tmp,example ? "example-weekly.csv" : "weekly.csv"),"w")
        if example
            open(io -> write_outbreaks(io,bundle,group,scores),joinpath(tmp,"example-outbreaks.csv"),"w")
        end
        record = Dict("commit"=>readchomp(`git -C $ROOT rev-parse HEAD`),
            "uncommitted_changes"=>!isempty(read(`git -C $ROOT status --porcelain`,String)),
            "julia_version"=>string(VERSION),
            "environment_manifest_sha256"=>digest(joinpath(dirname(Base.active_project()),"Manifest.toml")),
            "input_sha256"=>manifest["files"], "data_kind"=>bundle.data_kind,
            "simulation_id"=>get(manifest,"simulation_id",""), "validation_group"=>!example,
            "group"=>string(group_id),"targets"=>collect(group.fold.targets),"retained"=>group.retained,
            "training_bounds"=>string.(collect(WINDOW)),"inner_training_end"=>"2016-12-31",
            "tuning_year"=>2017,"grid"=>collect(grid),"units"=>4,"starts"=>starts,
            "estimated_immunity"=>true,"lag_days"=>0,"maximum_iterations"=>iterations,
            "optimiser_seed"=>seed,"japan_law"=>"NB2 with sentinel offset",
            "us_law"=>"beta-binomial PCR","screen"=>"complete weeks with positive exposure and a report",
            "free"=>fit_record(group.free),"monotonic"=>fit_record(group.monotonic),
            "started_at_utc"=>started,"finished_at_utc"=>now(UTC))
        open(io -> TOML.print(io,record;sorted=true),joinpath(tmp,"run.toml"),"w")
        mv(tmp,out)
    end
    return scores
end

end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS)==3 || error("usage: m13_geographic_prediction.jl BUNDLE GROUP OUTPUT")
    GeographicPrediction.BLAS.set_num_threads(1)
    GeographicPrediction.run_omission(ARGS[1],Symbol(ARGS[2]),ARGS[3])
end
