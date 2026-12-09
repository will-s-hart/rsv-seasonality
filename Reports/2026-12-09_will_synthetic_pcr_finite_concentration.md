# Recovering finite reporting concentration in the synthetic US opening grid

9 December 2026 · [Training contrast issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

With positive PCR counts drawn at beta-binomial concentration 350, the shared fit selected 350 in six of eight seed-by-opening comparisons and 299 in the other two. The fit chose the planted climate coefficients in five comparisons. Fixing concentration at 350 chose the same climate pair as the fitted rule in all eight. The binomial rule changed one native-history winner. [Earlier binomial-generated controls](2026-12-08_will_synthetic_opening_free_concentration.md)

## Training winners

The table reports the winning pair under the three reporting assumptions. The score gain compares the best pooled training score from the fitted rule with the best binomial training score. Concentrations are rounded to whole numbers.

| Seed | Opening | Fitted pair | Fitted concentration | Binomial pair | Training gain | Fixed-350 pair |
| --- | --- | --- | ---: | --- | ---: | --- |
| 20261202 | Long | (-0.125, -0.125) | 350 | (-0.125, -0.125) | 567.61 | (-0.125, -0.125) |
| 20261202 | Native | (-0.125, -0.125) | 350 | (-0.125, -0.125) | 600.34 | (-0.125, -0.125) |
| 20261203 | Long | (-0.25, 0.0) | 350 | (-0.25, 0.0) | 589.78 | (-0.25, 0.0) |
| 20261203 | Native | (-0.25, 0.0) | 350 | (-0.25, 0.0) | 631.42 | (-0.25, 0.0) |
| 20261204 | Long | (-0.125, -0.125) | 350 | (-0.125, -0.125) | 595.04 | (-0.125, -0.125) |
| 20261204 | Native | (-0.125, -0.125) | 350 | (-0.25, 0.0) | 656.16 | (-0.125, -0.125) |
| 20261205 | Long | (-0.125, -0.125) | 299 | (-0.125, -0.125) | 665.82 | (-0.125, -0.125) |
| 20261205 | Native | (-0.25, 0.0) | 299 | (-0.25, 0.0) | 698.52 | (-0.25, 0.0) |

The fitted beta-binomial gains range from 567.61 to 665.82 log units with long histories and from 600.34 to 698.52 with native openings. Both openings select the same concentration within each seed. The smallest fitted margin between the leading two climate pairs is 0.239 log units. The strong reporting-law differences coexist with weak distinctions between these climate pairs. Will can carry both reporting laws into the planned training-only sensitivity, with the observation, opening and scoring rules still subject to the joint freeze. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Design

The generating model uses the planted US coefficient pair `(-0.125, -0.125)`, the full generating history and the known intercepts and reporting scale. Keep the synthetic test totals and 208 training and 52 tuning weeks per location from the earlier binomial fixture. Sample positive counts conditionally with a beta-binomial concentration of 350 and a separate draw seeded with the weather seed plus 1,000,000. The four weather seeds are 20261202–20261205. Each fit uses the same three equal-sum candidates, 49 local intercepts and two opening rules as the earlier three-pair experiment. Refit the local intercept and reporting odds at every candidate and concentration. The native rule also refits its opening state over the existing 40-state grid. Select the climate pair and any free concentration on training weeks only. [Earlier binomial comparison](2026-12-08_will_synthetic_opening_free_concentration.md)

## Reproduction

Use Julia 1.11.2, Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0. Point `READOUT_CHECKOUT` and `OPENING_CHECKOUT` to the clean commits `72dd5a82ecf7943be313648f3fd466d23cb90c13` and `4df7469e52ca0734542d647dca43748e04c6d948`. The generating code matches the reviewed readout source. The grid export and profiler preserve the default three-pair format of the earlier replay.

```sh
grid=results/synthetic-opening-grid-49-control
samples=results/synthetic-opening-concentration-350-draws
out=results/synthetic-opening-concentration-350-fits
mkdir -p "$samples" "$out"
julia --startup-file=no --project=. --threads=4 scripts/export_synthetic_us_opening_grid.jl \
    "$READOUT_CHECKOUT" "$OPENING_CHECKOUT" "$grid" 49 20261202 20261203 20261204 20261205
cp "$grid/run.toml" "$samples/run.toml"
for seed in 20261202 20261203 20261204 20261205; do
    mkdir -p "$samples/$seed"
    ln -s "$PWD/$grid/$seed/grid.csv" "$samples/$seed/grid.csv"
    julia --startup-file=no --project=. scripts/resample_synthetic_pcr_opening_weeks.jl \
        "$seed" 350 "$samples/$seed/weeks.csv" || exit
    OPENBLAS_NUM_THREADS=1 python3 -B scripts/profile_synthetic_us_opening_concentration.py \
        "$samples/$seed" "$out/$seed.csv" || exit
done
```

Concatenate the four `weeks.csv` inputs in seed order for SHA-256 `927f2764e634c2e4e6f5ff8c951ffbdace57867807fbaa5ae48e374e29d3e426`. The four shared `grid.csv` files in the same order give `5569263fc193867306ec8f6ac9e8fff420121072edfb31c2778e33f7587333d6`. An independent replay from the reviewed planted probabilities reproduced all 2,080 sampled outcomes exactly. Every observation key and test total matched the binomial fixture. Rerunning the command reproduced bytes, and invalid concentration or an existing destination produced an error before publishing a file.

An independent SciPy log-mass calculation reproduced all 1,104 training and tuning fit pairs within `4.4e-8` log units, and independent pooling reproduced every fitted concentration and winning pair. Concatenate the four fit CSVs in seed order with their headers for SHA-256 `1b8742e23c7407e4118c63a1a9e33c7dda4fd22b5cd634415a73b20605178163`. Julia 1.10.14 setup and a reduced smoke check also passed. The smoke check produced 520 valid distinct weekly outcomes for one seed.
