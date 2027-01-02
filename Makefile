# Checks for this repository. CI runs the same targets, so a local pass means a CI pass.
# Run `make help` for the list.

JULIA ?= julia
PYTHON ?= python3
JL = $(JULIA) --startup-file=no
PROFILE = --project=environments/pilot-profile
PROFILE_REFITS = test-profile-pilot_recovery_null_refit test-profile-pilot_recovery_grid_summary \
	test-profile-simulation_detection_summary test-profile-m12_local_response_export
PROFILE_FIT_AND_PREDICT = test-profile-pilot_training_profile test-profile-pilot_tuning_score \
	test-profile-pilot_temporal_predictions test-profile-pilot_same_country_predictions \
	test-profile-pilot_temporal_shared_neural test-profile-pilot_hokkaido_joint_contrast
PROFILE_FIT_AND_PREDICT += test-profile-m12_climate_fit_agreement test-profile-m12_geographic_climate_sensitivity
PROFILE_FIT_AND_PREDICT += test-profile-m13_geographic_climate_refits
PROFILE_TARGETS = test-profile-pilot_recovery_scenarios $(PROFILE_REFITS) $(PROFILE_FIT_AND_PREDICT)
PROFILE_FIT_AND_PREDICT += test-profile-pilot_nested_temperature_map
PROFILE_TARGETS += test-profile-pilot_temporal_seasonal_profile

PROFILE_FIT_AND_PREDICT += test-profile-pilot_temperature_contrast test-profile-pilot_joint_country_profile
PROFILE_FIT_AND_PREDICT += test-profile-pilot_timing_scenario
PROFILE_FIT_AND_PREDICT += test-profile-pilot_rainfall_comparison
PROFILE_FIT_AND_PREDICT += test-profile-pilot_c1_harmonic_refits
PROFILE_FIT_AND_PREDICT += test-profile-pilot_climate_slope_profile
PROFILE_FIT_AND_PREDICT += test-profile-pilot_calendar_regression
PROFILE_FIT_AND_PREDICT += test-profile-pilot_c6_borrowed_slopes
PROFILE_FIT_AND_PREDICT += test-profile-m12_simple_comparator_cv
PROFILE_FIT_AND_PREDICT += test-profile-m12_pooled_smoothing_export
PROFILE_FIT_AND_PREDICT += test-profile-m12_nuisance_profiles
PROFILE_FIT_AND_PREDICT += test-profile-m12_immunity_profile
PROFILE_FIT_AND_PREDICT += test-profile-m13_regional_alternatives test-profile-m13_paired_regional_refits
PROFILE_FIT_AND_PREDICT += test-profile-m13_figure_three_scenarios
PROFILE_FIT_AND_PREDICT += test-profile-m12_simulation_batch
PROFILE_FIT_AND_PREDICT += test-profile-m12_simulation_study_plans

.PHONY: help check test-profile test-profile-setup test-profile-refits test-profile-fit-and-predict \
	$(PROFILE_TARGETS) test-python docs all

help:
	@echo "make check         package load check and package tests (after any Julia change)"
	@echo "make test-profile  fitting-environment tests (after changes to fitting, scoring or recovery code)"
	@echo "make test-python   Python staging tests (needs python/requirements-demography.txt installed)"
	@echo "make docs          links, anchors, size budgets and layout rules"
	@echo "make all           everything above"

check:
	$(JL) --project=. scripts/check_setup.jl
	$(JL) --project=. test/runtests.jl

# Each file runs in its own Julia process after the environment is instantiated.
test-profile: $(PROFILE_TARGETS)

# CI runs recovery scenarios, refits and fitted predictions on separate runners.
test-profile-refits: $(PROFILE_REFITS)
test-profile-fit-and-predict: $(PROFILE_FIT_AND_PREDICT) test-profile-pilot_temporal_seasonal_profile

test-profile-setup:
	$(JL) $(PROFILE) -e 'using Pkg; Pkg.instantiate()'

test-profile-pilot_training_profile: PROFILE_TEST_THREADS = --threads=4
test-profile-m12_simulation_batch: PROFILE_TEST_THREADS = --threads=4
test-profile-m13_paired_regional_refits: PROFILE_TEST_THREADS = --threads=2

$(PROFILE_TARGETS): test-profile-%: test/%.jl | test-profile-setup
	$(JL) $(PROFILE_TEST_THREADS) $(PROFILE) $<

test-python:
	$(PYTHON) -B -m unittest discover -s python -p 'test_*.py'

docs:
	$(PYTHON) .github/scripts/check_docs.py

all: check test-profile test-python docs
