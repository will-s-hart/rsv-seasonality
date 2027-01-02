**Ready for review**

# Fit the climate networks on the original surveillance weeks

**In a four-location simulation the fit missed the largest weekly counts.**
In Okinawa the largest fitted expectation was 165 cases, compared with
409 simulated reports. The fitted means followed the broader seasonal
pattern. Even under a correct model the highest expected count can differ
from the maximum of noisy weekly reports.

The [command](../scripts/README.md#fit-the-climate-networks-on-original-weeks)
uses the [simulation plan](../scripts/m12_simulation_study_plans.jl) to
match each network to its own pooled smoothing choice. The four-unit
and eight-unit networks each use separate choices for temperature and
humidity, added rainfall and a change in the Japanese baseline. Only the
four-unit fits without rainfall also estimate a local climate response.

The original fits and the [paired refits](../paper/figure-two-three-refits.md)
now share the selection code. Both monotonic directions must qualify.
The local network starts once at the shared solution in addition to its
eight random starts. I corrected that extra start to preserve the Japanese
baseline changes. The previous calculation counted those parameters twice.

## Synthetic checks

The [four-location test](../test/m13_original_regional_fits.jl) constructs
the optimiser results, including their likelihoods and convergence flags.
It uses simulated surveillance and computes the weekly probabilities from
the saved coefficients. The table counts weeks with scores from both
the shared and monotonic networks on the original calendar.

| Input to the comparison | Paired weeks out of 1,039 | What remained available |
| --- | ---: | --- |
| All smoothing choices supplied | 1,039 in each setting | Both networks in all six settings |
| One day of rain missing in Hokkaido | 779 with rain | Other three locations |
| Increasing fit failed with rain | 0 with rain | Shared fit and the unselected decreasing fit |
| Shared smoothing unresolved | 0 for the primary comparison | Monotonic fit only |

The Hokkaido gap leaves all 260 eligible weeks visible as unpaired.
At the extra local start every weekly log probability matched the
shared fit, including with two distinct baseline changes.

## One optimisation on simulated reports

I also ran the optimiser on the example with a warm, humid peak. This
uses the simulator’s pilot-derived settings. The fit allowed one baseline
change in each Japanese location. I supplied smoothing strength 100
for the shared network alone to test a partial run. It passed the
checks on this branch after eight starts. The largest absolute objective
derivative was 4.47 × 10⁻⁵. The estimated mean duration of immunity was
304 days. The local and monotonic fits remained unavailable because I
supplied no smoothing strengths for them.

| Simulated location | Highest weekly report | Highest fitted weekly mean | Range of daily log climate effect |
| --- | ---: | ---: | ---: |
| Hokkaido | 243 | 179 | −0.139 to 0.240 |
| Okinawa | 409 | 165 | −0.139 to 0.176 |
| HHS Region 1 | 138 | 107 | −0.150 to 0.174 |
| HHS Region 5 | 186 | 108 | −0.139 to 0.175 |

The columns show separate maxima of cases in Japan and PCR positives
in the US. I inspected the simulated reports, fitted means and log effects
in consecutive groups of 13 eligible weeks. The log effect rose and fell
each year. This example tests execution and recovery of saved estimates.
It cannot establish which climate response is needed.

## Scope and reproduction

This branch starts from `main` at `dff168e` and advances
[M13 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663),
parts B and E, estimating the climate effect and testing alternatives.
It stops at the original-week fits for Figures 2 and 5. The main fits
and simulation study await Methods approval. I used no empirical cases
or 2018–2019 outcomes.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m13_original_regional_fits.jl "$out"
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m13_original_regional_fits.jl "$out/example-constant" \
  "$out/partial.toml" "$out/smoke" japan_baseline_change
julia --startup-file=no --project=environments/pilot-profile - \
  "$out/example-constant" "$out/smoke/japan_baseline_change" <<'JL'
include("scripts/m13_original_regional_fits.jl")
O = M13OriginalRegionalFits
R = O.R
saved = O.load_original_fits(ARGS...)
record = saved.original["fits"]["free"]["free"]
@show record["status"] record["gradient_maximum"] record["immunity_days"]
p = R.paired_regional_problem(saved.rows, saved.run["settings"], :free, :free)
fit = p.decode(record["coordinates"])
response = R.training_response(fit.weights, first(p.panel).features)
waning = R.fitted_waning(fit, p.settings.waning)
blocks(x) = round.([sum(b)/length(b) for b in Iterators.partition(x, 13)]; digits=3)
for (i, row) in enumerate(p.panel)
    means, _ = R.fit_expected_reports(row, fit.weights, fit.locals[i], p.offset; response, waning)
    counts = [o isa R.JapanObservation ? o.cases : o.positives for o in row.observations]
    expected = [o isa R.JapanObservation ? m :
        o.denominator.tests * R.conditional_test_positivity(m, o.denominator.tests)
        for (o, m) in zip(row.observations, means)]
    effect = R.m10_effect(view(fit.weights, row.weights), row.features, response)
    @show row.id maximum(counts) maximum(expected) extrema(effect)
    @show blocks(counts) blocks(expected) blocks([sum(effect[w])/7 for w in row.weeks])
end
JL
make check
OPENBLAS_NUM_THREADS=1 make -j3 test-profile
make docs PYTHON='python3 -B'
```

On Julia 1.13.5, all 32 fitting targets passed. The 388 checks of the
new command passed separately and within the existing
[paired refit tests](../test/m13_paired_regional_refits.jl). In the
[geographic comparison test](../test/m13_geographic_climate_refits.jl)
I used an equivalent date predicate because the direct lookup failed
on a range of dates.

The first package check stopped because the disposable copy lacked a
Git commit for the run record. The full package check passed once the
copy had a commit. Documentation and Git whitespace checks passed.

The [Figure 5 summary](../scripts/m13_figure_five.jl) consumed the
restored synthetic fits. The Figure 2 exporter in
[#770](https://github.com/will-s-hart/rsv-seasonality/pull/770) and the
additional coefficient checks in
[#771](https://github.com/will-s-hart/rsv-seasonality/pull/771) were
absent from this snapshot. I tested the paired endpoint reader on
`main` and could not test integration with those two branches.

Run: 2027-01-02 13:16

## Publication record

Starting commit `dff168ec38f3459d32c4c0c55ab409057040e29d`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2027-01-02-m13-original-fits` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2027-01-02-m13-original-fits?expand=1).

- Added `reports/2027-01-02_torkel_m13-original-fits.md`
- Edited `scripts/README.md`
- Added `scripts/m13_original_regional_fits.jl`
- Edited `scripts/m13_paired_regional_refits.jl`
- Edited `test/m13_geographic_climate_refits.jl`
- Added `test/m13_original_regional_fits.jl`
- Edited `test/m13_paired_regional_refits.jl`
