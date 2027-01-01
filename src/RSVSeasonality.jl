"""
    RSVSeasonality

Research package for climate-dependent RSV transmission models.

Provides aggregate surveillance observation likelihoods, a daily renewal
model with susceptible bookkeeping, the link from daily infections to weekly
observations, and samplers for synthetic surveillance responses.

See `notes/modelling-methodology.md` for the proposed model interfaces and design.
"""
module RSVSeasonality

export JapanObservation, SentinelSites, SentinelReporting,
       ReportingUnknown, ReportingIncomplete, ReportingComplete,
       USObservation, ReportedTests, LabMethod, PCR, Antigen,
       LabCoverage, AbsentWeek, ZeroTestWeek, TestedWeek, lab_coverage, observed_positivity,
       NB2, BinomialPositivity, BetaBinomialPositivity, observation_loglikelihood,
       fit_beta_binomial_scale, scale_beta_binomial_odds,
       DiscreteDelay, max_lag, delay_mass, mean_delay, discretize_delay,
       IncidenceLink, HazardIncidence, LinearIncidence, RenewalModel,
       Demography, constant_demography, model_days, InitialState,
       RenewalTrajectory, daily_infections, simulate_renewal,
       population_balance_error, euler_lotka_growth_rate,
       interpolate_population, spread_period_births, combine_demography,
       delayed_infections, weekly_totals, expected_weekly_reports,
       conditional_test_positivity, scale_observation, fit_observation_scale, total_loglikelihood,
       sample_poisson, sample_reports, sample_positives, climate_response,
       centred_climate_response, paired_climate_contrast, training_reports,
       climate_rises, climate_recovery, ClimateNetwork, LocationNetwork, ClimateFormula,
       location_surface, climate_parameters, climate_value_slope, climate_roughness,
       prepare_climate_panel, regional_climate_effects, target_climate_effect,
       geographic_folds, geographic_sensitivity_omissions,
       GeographicWeek, GeographicTarget, GeographicLocalParameters,
       predict_geographic_fold, geographic_renewal_predictions, score_geographic_predictions,
       week_block_refits, summarize_outbreak_refits, summarize_paired_outbreak_refits,
       annual_outbreaks, outbreak_years, seasonal_outbreaks, seasonal_surveillance_outbreaks,
       predictive_outbreak_counts,
       interpret_climate_comparison, clears_calibrated_fit_gain,
       compare_local_climate_responses, detects_local_climate_difference

include("observations.jl")
include("beta_binomial_calibration.jl")
include("renewal.jl")
include("climate_response.jl")
include("demography_inputs.jl")
include("observation_link.jl")
include("training_profile.jl")
include("synthetic.jl")
include("geographic_validation.jl")
include("regional_climate.jl")
include("climate_network.jl")
include("climate_formula.jl")
include("climate_contrasts.jl")
include("outbreak_uncertainty.jl")
include("outbreaks.jl")
include("seasonal_outbreaks.jl")
include("predictive_outbreak_counts.jl")
include("climate_comparison.jl")
include("climate_recovery.jl")
include("local_climate_comparison.jl")

end
