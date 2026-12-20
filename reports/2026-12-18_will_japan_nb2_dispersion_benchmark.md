# Japan reporting dispersion and the 6.14-log-unit benchmark

Synthetic. Under harmonic forcing, a mid-2016 change in Japan’s reporting dispersion produced a linear-weather gain above 6.14 log units in **one of 20 draws**, compared with **zero of 20** with constant dispersion. The crossing was +12.39 in Hokkaido on the first seed. The highest gain on the fresh seed was +5.92, also in Hokkaido. All 40 harmonic–linear fit pairs met the gradient cutoff. This advances the score interpretation in the [M4 freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411). [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Generator seed | Japan observation shape | Qualified draws | Draws with any linear win | Draws with any gain above 6.14 | Largest gain |
| --- | --- | ---: | ---: | ---: | ---: |
| 202612173 | Lower from July 2016 | 10 | 3 | 1 | +12.39 |
| 202612173 | Constant | 10 | 0 | 0 | −6.19 |
| 202612181 | Lower from July 2016 | 10 | 2 | 0 | +5.92 |
| 202612181 | Constant | 10 | 0 | 0 | −5.96 |

All five linear wins with a shift were in Hokkaido. Across both seeds, Hokkaido’s median gain was −4.52 with a shift and −18.27 with constant shape. Harmonics led in every Okinawa, Region 1 and Region 5 comparison in both scenarios. The separate US PCR odds-shift sensitivity had zero crossings in ten draws. [US PCR sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/453)

## Design and interpretation

The generator uses the four-location 24-start harmonic fit. For native Japan weeks starting on or after 1 July 2016, the shift lowers the NB2 shape from 8.698 to 3.719, increasing variance at the same expected report count. That covers 25 training weeks and 52 tuning weeks per prefecture. The constant-shape controls use 8.698 throughout. The generating trajectory, Japan sentinel offsets, expected reports, observation denominators and US PCR distribution parameters are fixed across scenarios. Both refitted models use time-constant dispersion, eight starts, optimizer seed `20261209`, zero weather lag and a 0.02 opening prehistory cap. [Generating fit](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Each gain subtracts harmonic from linear predictive log score on 52 common complete 2017-equivalent native weeks. The event counts use the maximum over the four location gains within a draw. The outcomes pair the two models within each scenario and draw. Across scenarios the seeds and observation design match, while the sampler can consume different random numbers once the shape changes. The fresh sweep had 10,380 identical week and exposure keys, with some different sampled counts even in the US where the observation law stayed fixed. Scenario counts are descriptive.

The benchmark rounds up the largest linear gain in the original synthetic null comparisons. The +12.39 result shows that a gain above that benchmark can occur when observation dispersion changes under harmonic forcing. The fresh seed illustrates the variation across small batches. These sweeps cover one generating fit, one shift size and one shift date. Will and Torkel can use the result when interpreting the descriptive benchmark in M4. [Original benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

## Reproduction

Use Julia 1.12.6, the pinned pilot-profile environment, the isolated 2013–2016 training and 2017 tuning exports and the saved temporal harmonic fit from [#432](https://github.com/will-s-hart/rsv-seasonality/pull/432). Reproduce the four batches with the source-pinned commands below. Each produces a scenario run record and one `locations.csv` and `run.toml` per paired refit.

| Generator seed | Shape | Producing ref | Command |
| --- | --- | --- | --- |
| 202612173 | Lower from July 2016 | `0d8245e` | [Initial shift setup and command](https://github.com/will-s-hart/rsv-seasonality/blob/724e4f026c8bd54da1c173899d13967f29a817b4/reports/2026-12-17_will_japan_nb2_dispersion_null.md#reproduction) |
| 202612173 | Constant | `6e95e31` | [Initial constant-shape command](https://github.com/will-s-hart/rsv-seasonality/blob/e53759e6c13cf80ac80e91cb543833ecd4f0f161/reports/2026-12-17_will_us_pcr_unshifted_control.md#reproduction) |
| 202612181 | Both | `724e4f0` | [Fresh seed commands](https://github.com/will-s-hart/rsv-seasonality/blob/e0821cd10a8f45555ef31540c9bd411650267590/reports/2026-12-18_will_japan_nb2_dispersion_replication.md#reproduction) |

Set the four directory variables to the corresponding completed batch roots containing the `refits/` directory. The command summarizes the four batches in table order and pools the Hokkaido gains within each shape scenario.

```sh
python3 - "$INITIAL_SHIFT" "$INITIAL_CONSTANT" "$FRESH_SHIFT" "$FRESH_CONSTANT" <<'PY'
import csv
from pathlib import Path
from statistics import median
import sys

locations = ("JP-01", "JP-47", "hhs1", "hhs5")
models = ("no_climate", "linear")
hokkaido = {"shift": [], "constant": []}
for shape, folder in zip(("shift", "constant") * 2, sys.argv[1:], strict=True):
    draw_maxima = []
    for draw in range(1, 11):
        path = Path(folder) / "refits" / f"replicate-{draw}" / "locations.csv"
        with path.open(newline="") as stream:
            scores = list(csv.DictReader(stream))
        paired = {(row["location_id"], row["variant"]): row for row in scores}
        assert len(scores) == 8 and paired.keys() == {
            (location, model) for location in locations for model in models
        }
        assert all(int(row["replicate"]) == draw and row["tuning_weeks"] == "52" for row in scores)
        if max(float(row["training_gradient_maximum"]) for row in scores) > 1e-4:
            continue
        gains = {
            location: float(paired[location, "linear"]["tuning_log_score"])
            - float(paired[location, "no_climate"]["tuning_log_score"])
            for location in locations
        }
        draw_maxima.append(max(gains.values()))
        hokkaido[shape].append(gains["JP-01"])
        for location, gain in gains.items():
            if gain > 0:
                print(f"draw {draw}, {location}, linear gain {gain:+.2f}")
    print(shape, len(draw_maxima), sum(gain > 0 for gain in draw_maxima),
          sum(gain > 6.14 for gain in draw_maxima), f"{max(draw_maxima):+.2f}")

for shape, gains in hokkaido.items():
    print(f"Hokkaido {shape}, pooled median {median(gains):+.2f}")
PY
```

The consolidation reaggregated the 40 saved refit pairs and matched the selected gradients to their run records. It checked the shared generating fit and input pins across the four batches and the fresh week keys and exposures. Refit and score records use synthetic outcomes from the 2013–2017 design.
