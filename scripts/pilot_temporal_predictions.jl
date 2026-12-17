#!/usr/bin/env julia
# Propagate the saved temporal fit using outcome-free exposures.
include("pilot_blind_predictions.jl")

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 8 || throw(ArgumentError("usage: pilot_temporal_predictions.jl $PREDICTION_ARGUMENTS"))
    run_temporal_predictions(ARGS...)
end
