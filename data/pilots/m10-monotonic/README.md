# Synthetic comparison of three climate responses

These [weekly counts](weekly.csv) and [daily log effects](daily.csv) are from one simulated panel. They preserve the fitted series requested in the [review of the regional fitter](https://github.com/will-s-hart/rsv-seasonality/pull/714). The weather, populations and surveillance are all synthetic. The example tests numerical recovery of a decreasing effect. It cannot estimate detection rates.

- Each row identifies the simulated location and the native dates. Locations 1 and 2 use the Japanese reporting model and locations 3 and 4 the US PCR model.
- Weekly values are case counts across 20 sentinel sites or positive tests out of 800. `simulated_count` is the draw. `generating_mean` and the three fitted means are expectations in the same units.
- Daily values are contributions to log reproduction before susceptible depletion. Each series is centred on the 2013–2015 mean, weighting locations equally. The opening days in December 2012 affect the trajectory but do not enter the mean or the error calculation.
- `free`, `increasing` and `decreasing` give the fitted series for the three networks in both files. The increasing fit is almost flat. The comparison keeps it for inspection.

From the repository root with the pinned fitting environment instantiated, run

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile --threads=2 \
  scripts/m10_synthetic.jl compare "$out/compare"
checksums="$PWD/data/pilots/m10-monotonic/SHA256SUMS"
(cd "$out/compare" && sha256sum -c "$checksums")
```

The command also generates a local `run.toml` with the seeds, input digest, optimiser settings, start diagnostics, selected coordinates and series digests. The [handoff](../../../reports/2026-12-30_torkel_m10-regional-trials.md) reports the comparison using Julia 1.13.5. Floating-point differences across installations can change the last digits or the optimiser path.
