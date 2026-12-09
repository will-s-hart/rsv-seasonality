# Finite reporting concentration across the full synthetic US readout grid

9 December 2026 · Starting integration commit `cc793aa23854900812343f364c732eb87a81f95e` · [Training contrast #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

On the full 23-candidate grid, fitting a shared reporting concentration recovered the same concentration as the earlier three-candidate comparison in all eight seed-by-opening fits. Six select the generating value of **350** and two select **299**. The planted climate pair wins **one of eight** comparisons on the full grid, compared with five on the smaller grid.

## Training winners

The direction coordinate measures displacement from the planted pair `(-0.125, -0.125)` along each seed’s weakest unit vector, oriented toward a lower temperature weight. The two exact alternatives are shown as coefficient pairs. Concentrations are rounded to whole numbers.

| Seed | Opening | Binomial winner | Fixed-350 winner | Fitted winner | Fitted concentration |
| --- | --- | --- | --- | --- | ---: |
| 20261202 | Long | Weak -0.250 | Weak +0.125 | Weak +0.125 | 350 |
| 20261202 | Native | Weak -0.025 | Weak +0.000 | Weak +0.000 | 350 |
| 20261203 | Long | Weak +0.250 | Weak +0.200 | Weak +0.200 | 350 |
| 20261203 | Native | Weak +0.250 | Weak +0.250 | Weak +0.250 | 350 |
| 20261204 | Long | Weak +0.075 | Weak -0.250 | Weak -0.250 | 350 |
| 20261204 | Native | (-0.25, 0.0) | Weak -0.025 | Weak -0.025 | 350 |
| 20261205 | Long | Weak -0.100 | Weak +0.250 | Weak -0.100 | 299 |
| 20261205 | Native | Weak +0.200 | Weak +0.225 | Weak +0.200 | 299 |

The fitted and fixed-350 rules choose the same climate candidate in six comparisons. The two exceptions are the long and native histories for seed 20261205. The fitted and binomial rules agree in three comparisons. Across the eight fits, fitting concentration gains 563.90–696.45 training log units over the best binomial candidate. The smallest fitted winning margin is 0.0042 log units. For these draws, recovering the reporting parameter is compatible with close scores along the weak climate direction.

## Design and replay

The four synthetic seeds are 20261202–20261205. Each seed preserves the 208 training and 52 tuning weeks in each of two US synthetic locations. Their tests, dates and 23 candidate trajectories are those of the [full-grid binomial comparison](2026-12-09_will_synthetic_full_readout_concentration.md). The positives are the same draws at concentration 350 as in the [three-candidate finite-concentration check](2026-12-09_will_synthetic_pcr_finite_concentration.md). This isolates the effect of expanding that candidate grid.

The long history uses the generating opening. The native history searches 40 opening states. Both use 49 intercepts and refit reporting odds on training weeks. For each candidate and shared concentration, the profiler refits each location and pools the training scores. Compare the 21 finite log-spaced points, fixed concentration 350 and the binomial limit. A training gain of at most `1e-6` favours the binomial limit. Tuning scores use the training fit.

Use Julia 1.11.2, Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0. First reproduce the original four-seed full grid at the pinned source using the [full-grid replay](2026-12-09_will_synthetic_full_readout_concentration.md#reproduction). Set `FULL_GRID` to its absolute path. Run on the merged source recorded above.

```sh
samples=results/synthetic-finite-full-samples
out=results/synthetic-finite-full-fits
mkdir -p "$samples" "$out"
cp "$FULL_GRID/run.toml" "$samples/run.toml"
for seed in 20261202 20261203 20261204 20261205; do
    mkdir "$samples/$seed"
    ln -s "$FULL_GRID/$seed/grid.csv" "$samples/$seed/grid.csv"
    julia --startup-file=no --project=. scripts/resample_synthetic_pcr_opening_weeks.jl \
        "$seed" 350 "$samples/$seed/weeks.csv" || exit
done
for seed in 20261202 20261203 20261204 20261205; do
    OPENBLAS_NUM_THREADS=1 python3 -B scripts/profile_synthetic_us_opening_concentration.py \
        "$samples/$seed" "$out/$seed.csv" || exit
done
```

The run control matched its published SHA-256 `f7752a066ec8980320a895ce7c1d6bf370424c70ba4ada05b649c3040e297327`. All 2,080 finite draws reproduced their previous bytes and matched the full-grid dates, locations, splits and test totals. Concatenating `weeks.csv` then `grid.csv` for each seed in ascending order gives input SHA-256 `3c284f2202b108f37438eb9a7ba7afc3f7676d5e06ede175c53dc7208d97b514`.

The four output CSVs contain 8,464 fit rows and concatenate in seed order to SHA-256 `1cad49ead029acf0be89852a3c8f749e2e052519f3d146a10002b23eff1ffefd`. An independent SciPy log-mass calculation reproduced all training and tuning score pairs at the reported nuisance values within `4.8e-8` log units. Independent pooling reproduced the selected concentrations and winning pairs. The 1,104 rows on the three original candidates matched the earlier finite-concentration fit field for field.

Will can carry the paired reporting laws into the training sensitivity on the actual retained weeks. Torkel can refit the agreed nuisance parameters at each candidate and supply the exact profile keys. Will and Torkel own the empirical reporting and opening choices and the separate scoring freeze. [Likelihood handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7546196999) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
