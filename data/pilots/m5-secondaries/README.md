# M5 temporal secondary predictions and fits

Empirical. These are the saved 20 December 2026 fits and outcome-free weekly distributions for two [pre-registered M5 secondaries](../../../notes/decisions.md#freeze-addendum-20-december-2026). Each model has one distribution on each of the 414 primary native weeks in 2018–2019.

| Directory | Role | Provenance and reproduction |
| --- | --- | --- |
| `seasonal-profile-linear/` | Linear refit on the repeating 2013–2016 seasonal weather profile, using the pinned primary linear fit's centre and scale | [Published pins and producing commit](https://github.com/will-s-hart/rsv-seasonality/pull/548) · [Fit and prediction commands](../../../configs/m5/seasonal-profile-linear-temporal.md) |
| `shared-neural/` | Four-unit shared neural fit with L2 0.1 on actual weather, with the selected gradient below `1e-4` | [Published pins and fit and prediction commands](https://github.com/will-s-hart/rsv-seasonality/pull/545) · [Configuration](../../../configs/m5/shared-neural-temporal.toml) |

Each directory has a fit record and parameters under `fit/`, and a producer record and `distributions.csv` under `predictions/`. The records give the producing commits, Julia version, and input digests. For reproduction, use the saved fit and its two digests from `SHA256SUMS`, the pinned regional weather and demography, and the outcome-free baseline temporal exposure, target `none`. The seasonal-profile configuration also pins the [primary linear fit](../m5-blind/fits/temporal/linear/). A rerun writes new timestamps in the producer record.

Check the pinned bytes from the repository root.

```sh
(cd data/pilots/m5-secondaries && shasum -a 256 -c SHA256SUMS)
```

After the [outcome release](../../../notes/decisions.md#m5-production-on-wills-side-22-december-2026), score these on the common primary weeks as descriptive comparisons with both primary models. The [common-dispersion secondary](../m5-blind/README.md) is pinned alongside the primaries.
