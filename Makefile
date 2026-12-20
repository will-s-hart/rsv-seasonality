# Checks for this repository. CI runs the same targets, so a local pass means a CI pass.
# Run `make help` for the list.

JULIA ?= julia
PYTHON ?= python3
JL = $(JULIA) --startup-file=no
PROFILE = --project=environments/pilot-profile

.PHONY: help check test-profile test-python docs all

help:
	@echo "make check         package load check and package tests (after any Julia change)"
	@echo "make test-profile  fitting-environment tests (after changes to fitting, scoring or recovery code)"
	@echo "make test-python   Python staging tests (needs python/requirements-demography.txt installed)"
	@echo "make docs          links, anchors, size budgets and layout rules"
	@echo "make all           everything above"

check:
	$(JL) --project=. scripts/check_setup.jl
	$(JL) --project=. test/runtests.jl

# Tests that need the pinned fitting environment. Add new ones here.
test-profile:
	$(JL) $(PROFILE) -e 'using Pkg; Pkg.instantiate()'
	$(JL) --threads=4 $(PROFILE) test/pilot_training_profile.jl
	$(JL) $(PROFILE) test/pilot_tuning_score.jl
	$(JL) $(PROFILE) test/pilot_recovery_scenarios.jl
	$(JL) $(PROFILE) test/pilot_recovery_null_refit.jl
	$(JL) $(PROFILE) test/pilot_recovery_grid_summary.jl
	$(JL) $(PROFILE) test/pilot_temporal_predictions.jl
	$(JL) $(PROFILE) test/pilot_same_country_predictions.jl

test-python:
	$(PYTHON) -B -m unittest discover -s python -p 'test_*.py'

docs:
	$(PYTHON) .github/scripts/check_docs.py

all: check test-profile test-python docs
