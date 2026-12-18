# Checks for this repository. CI runs the same targets, so a local pass means a CI pass.
# Run `make help` for the list.

JULIA ?= julia
PYTHON ?= python3
JL = $(JULIA) --startup-file=no
PROFILE = --project=environments/pilot-profile
PROFILE_TESTS = pilot_recovery_scenarios pilot_recovery_null_refit \
	pilot_training_profile pilot_tuning_score pilot_recovery_grid_summary \
	pilot_temporal_predictions pilot_same_country_predictions
PROFILE_TARGETS = $(PROFILE_TESTS:%=test-profile-%)

.PHONY: help check test-profile test-profile-setup test-profile-remaining $(PROFILE_TARGETS) test-python docs all

help:
	@echo "make check         package load check and package tests (after any Julia change)"
	@echo "make test-profile  fitting-environment tests (after changes to fitting, scoring or recovery code)"
	@echo "make test-python   Python staging tests (needs python/requirements-demography.txt installed)"
	@echo "make docs          links, anchors, size budgets and layout rules"
	@echo "make all           everything above"

check:
	$(JL) --project=. scripts/check_setup.jl
	$(JL) --project=. test/runtests.jl

# Each file runs in its own Julia process. Start the longest files first when
# running in parallel and instantiate the environment once before any tests.
test-profile: $(PROFILE_TARGETS)

# CI runs the slow recovery scenario on its own runner.
test-profile-remaining: $(filter-out test-profile-pilot_recovery_scenarios,$(PROFILE_TARGETS))

test-profile-setup:
	$(JL) $(PROFILE) -e 'using Pkg; Pkg.instantiate()'

test-profile-pilot_training_profile: PROFILE_TEST_THREADS = --threads=4

$(PROFILE_TARGETS): test-profile-%: test/%.jl | test-profile-setup
	$(JL) $(PROFILE_TEST_THREADS) $(PROFILE) $<

test-python:
	$(PYTHON) -B -m unittest discover -s python -p 'test_*.py'

docs:
	$(PYTHON) .github/scripts/check_docs.py

all: check test-profile test-python docs
