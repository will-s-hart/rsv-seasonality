#!/usr/bin/env julia
# Propagate a same-country donor fit using only target weather, demography and exposure.
include("pilot_blind_predictions.jl")

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 9 || throw(ArgumentError("usage: pilot_same_country_predictions.jl TARGET $PREDICTION_ARGUMENTS"))
    run_same_country_predictions(ARGS...)
end
