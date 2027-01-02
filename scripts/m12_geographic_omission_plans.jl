#!/usr/bin/env julia

module M12GeographicOmissionPlans

using RSVSeasonality: geographic_folds

include("simulation_detection_summary.jl")
include("m12_simulation_study_plans.jl")
using .M12SimulationStudyPlans: configuration, configuration_table, dataset, check_plan_file,
    DETECTION

"""
    write_geographic_omission_plan(calibration_path, evaluation_path, alpha, panels, output)

Plan geographic prediction for the reference temperature and humidity
comparison. Use the same completed calibration and evaluation tables as the
detection summary. A moderate-effect draw gets all 14 omissions only when
both the shape and calibrated gain criteria pass. The other planned draws
remain in the TOML with their eligibility status and an empty fold list.
The paths refer to simulation panels and are written without opening them.
"""
function write_geographic_omission_plan(calibration_path, evaluation_path, alpha, panels, output)
    inputs = read_detection_inputs(calibration_path, evaluation_path; planned_study=true)
    calibration = calibrate_gain(inputs.calibration, alpha)
    folds = geographic_folds()
    fold_ids = [string(fold.id) for fold in folds]
    panels = abspath(panels)
    draws = map(enumerate(moderate_evaluation(inputs.evaluation))) do (index, comparison)
        status = geographic_eligibility(comparison, calibration.cutoff)
        draw = dataset(panels, :evaluation, :moderate_nonmonotonic, index)
        return Dict("simulation_id" => comparison.simulation_id, "scenario" => string(draw.scenario),
                    "index" => draw.index, "panel" => draw.panel, "reporting" => string(draw.reporting),
                    "status" => status, "folds" => (status == "planned" ? fold_ids : String[]))
    end
    settings = configuration("shared", (DETECTION,))
    plan = Dict(
        "role" => "evaluation",
        "configuration" => configuration_table(settings, :smoothing, nothing),
        "smoothing_scope" => "retained_locations_per_fold",
        "alpha" => alpha, "calibration_status" => calibration.status,
        "calibration_sha256" => bytes2hex(sha256(inputs.calibration_csv)),
        "evaluation_sha256" => bytes2hex(sha256(inputs.evaluation_csv)),
        "dataset" => draws,
        "fold" => [Dict("id" => string(fold.id), "country_code" => fold.country_code,
                        "targets" => collect(fold.targets)) for fold in folds],
    )
    if !ismissing(calibration.cutoff)
        plan["loglik_gain_cutoff"] = calibration.cutoff
    end
    contents = sprint(io -> TOML.print(io, plan; sorted=true))
    output = abspath(output)
    check_plan_file(output, contents)
    if !isfile(output)
        mktemp(mkpath(dirname(output))) do path, io
            write(io, contents)
            close(io)
            mv(path, output)
        end
    end
    return output
end

function main(args)
    length(args) == 5 ||
        error("usage: m12_geographic_omission_plans.jl CALIBRATION.csv EVALUATION.csv ALPHA PANELS OUTPUT.toml")
    calibration, evaluation, alpha, panels, output = args
    write_geographic_omission_plan(calibration, evaluation, parse(Float64, alpha), panels, output)
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    M12GeographicOmissionPlans.main(ARGS)
end
