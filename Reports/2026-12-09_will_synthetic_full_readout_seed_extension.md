# Additional seeds for the full synthetic US readout grid

9 December 2026 · [Training contrast issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The full 23-candidate replay extends the original comparison by 8 synthetic weather seeds. Fitting concentration preserves 15 of their 16 binomial training winners. The fitted rule changed the winner from weak +0.075 to weak +0.050 for the native history in seed 20261207. Fixed concentration 350 changes 16 of 16 winners. Across the 12 full-grid seeds verified in both reports, fitting concentration preserves 23 of 24 binomial winners. [Original four-seed report](2026-12-09_will_synthetic_full_readout_concentration.md)

## Training winners

The two exact equal-sum alternatives appear as coefficient pairs. Other rows give the displacement along that seed’s weakest weather direction, oriented toward a lower temperature weight. Concentrations are rounded to whole numbers.

| Seed | Opening | Binomial winner | Fitted-concentration winner | Fixed-350 winner | Fitted concentration |
| --- | --- | --- | --- | --- | ---: |
| 20261206 | Long | weak +0.250 | weak +0.250 | weak -0.250 | 22665 |
| 20261206 | Native | (-0.25, 0.0) | (-0.25, 0.0) | (0.0, -0.25) | 4472 |
| 20261207 | Long | weak +0.125 | weak +0.125 | weak -0.250 | Binomial limit |
| 20261207 | Native | weak +0.075 | weak +0.050 | (0.0, -0.25) | 2604 |
| 20261208 | Long | weak +0.250 | weak +0.250 | weak -0.250 | Binomial limit |
| 20261208 | Native | (-0.25, 0.0) | (-0.25, 0.0) | (0.0, -0.25) | 7682 |
| 20261209 | Long | weak +0.175 | weak +0.175 | weak -0.250 | 22665 |
| 20261209 | Native | weak +0.000 | weak +0.000 | (0.0, -0.25) | 2604 |
| 20261210 | Long | weak +0.175 | weak +0.175 | weak -0.250 | Binomial limit |
| 20261210 | Native | (-0.25, 0.0) | (-0.25, 0.0) | (0.0, -0.25) | 4472 |
| 20261211 | Long | weak +0.225 | weak +0.225 | weak -0.250 | 22665 |
| 20261211 | Native | (-0.25, 0.0) | (-0.25, 0.0) | (0.0, -0.25) | 2604 |
| 20261212 | Long | weak +0.150 | weak +0.150 | weak -0.250 | 38932 |
| 20261212 | Native | (-0.25, 0.0) | (-0.25, 0.0) | (0.0, -0.25) | 13195 |
| 20261213 | Long | weak +0.175 | weak +0.175 | weak -0.250 | 22665 |
| 20261213 | Native | weak +0.100 | weak +0.100 | (0.0, -0.25) | 4472 |

Fitting concentration gains 0.00–0.95 training log units with the long history and 3.76–46.01 with the native history, relative to each history’s best binomial score. The smallest fitted winning margin is 0.034 training log units. The planted pair wins 1 comparisons with binomial reporting, 1 with fitted concentration and 0 with fixed concentration across the additional seeds. Will can carry both observation laws into the matched-week sensitivity. Torkel can use the exact weak direction and fitted nuisance parameters to compare the profiles on the actual training keys. [Likelihood profile handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7541939639)

## Reproduction

Use Julia 1.11.2, Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0. Check out the merged grid source at `b3c1c6b9733e65ebf82ff40c63ecd0d4fb9f825b`. Its synthetic exporter and profilers are identical to head `02f1e8d390b8adc935e1ed186e58b877f01688fa`, used for the run. Set `READOUT_CHECKOUT` to clean `72dd5a82ecf7943be313648f3fd466d23cb90c13` and `OPENING_CHECKOUT` to clean `4df7469e52ca0734542d647dca43748e04c6d948`. Reuse the earlier output for seeds 20261202–20261205 or include them in a separate export upon replay.

```sh
grid=results/synthetic-full-readout-grid-49-extension
out=results/synthetic-full-readout-concentration-extension
mkdir -p "$out"
julia --startup-file=no --project=. --threads=4 scripts/export_synthetic_us_opening_grid.jl \
    "$READOUT_CHECKOUT" "$OPENING_CHECKOUT" "$grid" 49 --full-readout \
    20261206 20261207 20261208 20261209 20261210 20261211 20261212 20261213
for seed in 20261206 20261207 20261208 20261209 20261210 20261211 20261212 20261213; do
    OPENBLAS_NUM_THREADS=1 python3 -B scripts/profile_synthetic_us_opening_concentration.py \
        "$grid/$seed" "$out/$seed.csv" || exit
done
```

Concatenate `weeks.csv` then `grid.csv` for each seed in ascending order to obtain SHA-256 `066cd512d29e1c03f791561900fd57b84bf2cffc17fed1caee55e32b9c1858e1`. The run-control SHA-256 is `aebb2cdaea7f2df9e34fb74fcc7c06c8ec1675d2a538e70ac9888145b1af9cd5`. Each seed’s 520 dated counts and 23 full-precision coefficient pairs match the clean reviewed readout. The 92,414 trajectories per seed use the exporter’s documented ten-significant-digit output. [Original report and validation](2026-12-09_will_synthetic_full_readout_concentration.md)

Independent SciPy log masses reproduced all 16,928 local training and tuning score pairs within `4.75e-08` log units. Independent pooling reproduced every selected concentration and climate winner. All 2,208 local fits on the three equal-sum candidates match the earlier concentration replay field for field. Concatenate the fitted CSVs in increasing seed order with their headers for SHA-256 `40910a0137603d5ed765e6c52dfdeb406172a06223f2b34e6a69d93a8a6e7991`. For seeds after 20261208, the run reused those three candidate rows after matching all source observation bytes, checking the trajectory bytes group by group, and verifying the previously published fit digest. Reassembling the known full-grid result for seed 20261202 with the same reuse rule reproduced its exact bytes. The commands above refit every candidate.
