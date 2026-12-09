# Training-only pilot profiles

This optional Julia 1.12 environment pins Optim 2.3.2, ForwardDiff 1.5.0 and
SpecialFunctions 2.9.2. The repository package remains dependency-free. Its
relative `../..` development path in `Manifest.toml` resolves to this checkout.

```sh
julia --startup-file=no --project=environments/pilot-profile -e 'using Pkg; Pkg.instantiate()'
julia --startup-file=no --project=environments/pilot-profile test/pilot_training_profile.jl
julia --startup-file=no --threads=8 --project=environments/pilot-profile \
  scripts/pilot_training_profile.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  results/pilot-training-profile baseline 0 8 1000
```

The final four arguments are the observation screen, fixed weather lag, number
of seeded unrestricted starts and iteration budget per start. Outputs need a
new directory. Only complete 2013–2016 retained weeks enter the objective.
The script verifies the pinned weekly and regional weather files, the
demography output sidecars and the committed demographic source digests.

The first implementation fits the all-location mixed two-feature model. It
profiles the weakest centred daily weather direction in signed RMS units
around the binomial training fit, and the direct US-minus-Japan joint-feature
coefficient difference, including equality. Every constrained fit refits the
remaining climate coefficients and each location's transmission intercept,
opening susceptible fraction, constant daily prehistory fraction and reporting
scale. Multiple starts run in parallel. An unconverged L-BFGS start receives a
BFGS polish. ForwardDiff differentiates the full daily renewal likelihood.
The selected fit also receives a BFGS gradient polish, with objective-change
stopping disabled, if its maximum absolute gradient exceeds `1e-4`.
If needed, a final Newton trust-region step uses the ForwardDiff Hessian to
resolve a stiff direction whose remaining score change is below floating
precision. The same gradient threshold determines convergence.

The susceptible parameter is a share of the population remaining after the
opening infected pool implied by the constant history. Outputs also record its
actual fraction of the total population. This keeps the enlarged history
search compartment-balanced. The default history ceiling is 0.02 per resident
per day. Set `RSV_PROFILE_HISTORY_MAX=0.005` for the narrower-bound sensitivity;
the value and both sets of bounds enter the run record.

Both PCR laws use reported tests as the background shape and conditioning
denominator. Beta-binomial fits profile a common concentration and include the
binomial limit explicitly. Japan uses count NB2 with fixed shape 15 and no
sentinel-size adjustment. The generation, recovery, reporting delays,
300-day immunity time and import pressure are specified in the script and run
record. These are provisional diagnostic assumptions requiring sensitivity
checks; this run does not establish an analysis-wide or scoring freeze.

Generated CSVs retain the exact likelihood keys, parameters, every start's
score and convergence diagnostic, and normalized weekly PCR scores for both
laws at every coordinate. The run TOML records input/source/environment
digests, native propagation dates, the signed direction, reference scaling,
parameter bounds and settings. Report convergence failures and boundary fits
before interpreting a profile. All generated outputs remain ignored.

Independently replay all saved fits using Python's scalar renewal recurrence
and SciPy's likelihoods. This also checks the pinned observations, native keys,
denominators, reference scaling, profile constraints, and saved output digests:

```sh
python -m pip install -r scripts/requirements-profile-validation.txt
python -B scripts/verify_pilot_training_profile.py \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER" results/pilot-training-profile
```
