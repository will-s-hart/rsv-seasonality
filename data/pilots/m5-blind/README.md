# M5 blind predictions and their pinned fits

Empirical. These are the exact files that M5 calibrates and scores, committed so that anyone can check or use them from the repository. They hold model parameters and predicted weekly distributions, and no observed outcomes. Don't edit or regenerate them: a rerun with the same Julia version should reproduce the CSVs, but its TOMLs carry new timestamps and so new digests.

| Path | Contents |
| --- | --- |
| `fits/<fold>/<model>/` | `run.toml` and `parameters.toml` of the ten fits pinned by the [freeze](../../../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions) |
| `predictions/temporal/<model>/` | Producer `run.toml` and `distributions.csv`: 414 evaluation weeks in 2018–2019 |
| `predictions/hold-<target>/<model>/` | Producer `run.toml`, `distributions.csv` (2013–2016 calibration and 2018–2019 evaluation weeks) and `evaluation-distributions.csv` |
| `predictions/temporal-common-dispersion/<dispersion>-dispersion/<role>/` | The [common-dispersion secondary](../../../configs/m5/temporal-common-dispersion.md), made from the temporal pair |
| `SHA256SUMS` | The published digest of every fit and prediction file; check with `shasum -a 256 -c SHA256SUMS` |

`harmonic` is the baseline role and `linear` is the comparison role.

**How they were made.** On 22 December 2026, Will's side ran the two producers at the `pilot-freeze` tag (`26d75ce`) with Julia 1.12.7, the pinned fits, demography and regional weather, and the outcome-free exposure exports. Every input matched its pin in the [input manifest](../../analysis-inputs.toml) or the freeze table. Running the same producers on `main` at `d9d9354` gave byte-identical CSVs. The common-dispersion producer isn't in the tag, so it ran on `main` at that commit. [Producer commands](../../../scripts/README.md#produce-the-temporal-distributions)

**Next.** Fit each same-country target's reporting multiplier with the [calibration command](../../../configs/frozen/README.md#calibrate-the-target-pair), taking the distributions, producer records and digests from here, and add its output under `calibrated/`. Release the 2018–2019 outcomes only after those files are on `main` too. [Release order](../../../notes/decisions.md#m5-production-on-wills-side-22-december-2026)
