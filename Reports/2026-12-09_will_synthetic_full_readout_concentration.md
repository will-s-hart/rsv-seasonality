# Reporting concentration on the full synthetic US readout grid

9 December 2026 · Starting main `dea8246cd4e5c04e3da0039005aade3c980a3299` · [Training contrast issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Fitting one shared reporting concentration preserved the binomial training winner in all eight seed-by-opening comparisons on the full 23-candidate grid. Fixing concentration at 350 changed all eight. The fixed fit selected one end of the weak direction in every long history and the exact `(0, -0.25)` alternative in every native history. The planted pair won in zero of the eight comparisons with either the fitted or binomial rule.

## Comparison

This replay extends the [three-pair opening and concentration fit](2026-12-08_will_synthetic_opening_free_concentration.md) to all 23 candidates for the first four consecutive seeds, 20261202–20261205. Each seed supplies 21 points along the weakest direction of the synthetic US weather design and the two exact equal-sum alternatives. The planted pair `(-0.125, -0.125)` is the centre of the weak-direction grid. The readout source recomputes the direction for each seed after centring both features within each location. It includes the predictor days from the generating start through the last training week. These are binomial-generated observations on 208 complete training weeks and 52 tuning weeks in each of two synthetic locations. [Readout source review](https://github.com/will-s-hart/rsv-seasonality/pull/100#issuecomment-7496144254)

The long history starts at the generating state. The native history searches 40 opening states. Both search the same 49 transmission intercepts and odds multipliers in `[0.1, 20]`. Each concentration refits the local intercept, odds and native opening, then pools the two training log likelihoods. The concentration search uses 21 finite log-spaced points, the fixed comparison at 350, and the exact binomial limit. A training gain of at most `1e-6` log units favours the limit. For each candidate and reporting rule, its training fit supplies the tuning score. [Concentration method](../notes/synthetic/synthetic-two-country-renewal.md#fit-one-pcr-concentration-with-the-opening-and-reporting-parameters)

## Results

The table gives the winning candidate on training weeks. A weak-direction displacement is measured from the planted pair along that seed’s unit vector oriented toward a lower temperature weight. The two exact equal-sum alternatives appear as coefficient pairs. Concentrations are rounded to the nearest integer.

| Seed | Opening history | Binomial and fitted winner | Fixed 350 winner | Fitted concentration |
| --- | --- | --- | --- | ---: |
| 20261202 | Long | Weak +0.225 | Weak −0.250 | 114,870 |
| 20261202 | Native | Weak +0.125 | `(0, -0.25)` | 4,472 |
| 20261203 | Long | Weak +0.250 | Weak −0.250 | 22,665 |
| 20261203 | Native | `(-0.25, 0)` | `(0, -0.25)` | 4,472 |
| 20261204 | Long | Weak +0.200 | Weak −0.250 | Binomial limit |
| 20261204 | Native | `(-0.25, 0)` | `(0, -0.25)` | 13,195 |
| 20261205 | Long | Weak +0.175 | Weak −0.250 | 22,665 |
| 20261205 | Native | `(-0.25, 0)` | `(0, -0.25)` | 2,604 |

Fitting concentration increased the pooled training score by 0–1.32 log units with the long history and by 1.63–29.34 with the native history. The smallest fitted winning margin was 0.052 log units, for the 20261202 native fit. The agreement in ranks across these four binomial-generated seeds still allows uncertainty about the best candidate along the weak direction and about the source of apparent dispersion under the native opening. Will can replay seeds 20261206–20261213 on the same grid. Will and Torkel own the empirical reporting and opening choices in the pilot freeze. [Issue #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Use Julia 1.11.2 and Python 3.12.14 with NumPy 2.3.5 and SciPy 1.17.0. Point `READOUT_CHECKOUT` to the clean reviewed readout commit `72dd5a82ecf7943be313648f3fd466d23cb90c13` and `OPENING_CHECKOUT` to the clean opening-fit commit `4df7469e52ca0734542d647dca43748e04c6d948`. Run from the repository root.

```sh
grid=results/synthetic-full-readout-grid-49
out=results/synthetic-full-readout-concentration
mkdir -p "$out"
julia --startup-file=no --project=. --threads=4 scripts/export_synthetic_us_opening_grid.jl \
    "$READOUT_CHECKOUT" "$OPENING_CHECKOUT" "$grid" 49 --full-readout \
    20261202 20261203 20261204 20261205
for seed in 20261202 20261203 20261204 20261205; do
    python3 -B scripts/profile_synthetic_us_opening_concentration.py "$grid/$seed" "$out/$seed.csv" || exit
done
```

The fits can run in parallel across seeds. Keep each seed directory’s numeric name and its parent `run.toml`, or pass the controls with `--run-controls`. The full export records the expected coefficient pairs separately for every seed. Both profilers require all declared candidate, location, opening and intercept combinations. The three-pair command still uses its original format and controls.

Concatenate `weeks.csv` and `grid.csv` for each seed in the listed order to obtain the input SHA-256 `3bcb7a3cc1088fb4ed6540975d0fb268d132c805b4aca8795ab6799ca08585bc`. The run-control SHA-256 is `f7752a066ec8980320a895ce7c1d6bf370424c70ba4ada05b649c3040e297327`.

Concatenate the four output CSVs, including their headers, in increasing seed order to obtain SHA-256 `3392294292509b0a0facb76926d6a858d406dd81ce01fae34932ef13dbaf06ce`.

## Validation

Each seed exported 92,414 trajectories and 520 dated observations and returned 2,116 local concentration fits. All 23 coefficient pairs and all 520 dated records per seed matched the separately produced output from the reviewed readout. The 1,104 fits on the three original candidates matched the published three-pair replay field for field across the four seeds. Separate beta-binomial and binomial log-mass calculations reproduced the training and tuning scores in all 8,464 fits within `5.79e-8` log units. Independent pooling reproduced the selected concentration for every candidate and opening history.

The default 49-point three-pair export reproduced the published weekly and trajectory files byte for byte for seed 20261202. Passing that smaller file to the full-readout profiler with the full controls returned a missing-candidate error and produced no fit file.

Julia setup passed on 1.10.14 and 1.11.2. All 22 Julia 1.11.2 test sets and all 223 Python fixtures passed. The two-intercept Julia 1.10.14 smoke test with the full 23 candidates completed both profilers. It wrote 184 fixed-family fits and 368 shared-concentration fits on a reduced concentration grid.
