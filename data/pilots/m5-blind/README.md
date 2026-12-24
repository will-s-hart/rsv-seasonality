# M5 primary predictions and their pinned fits

Empirical. These are the exact fits and weekly distributions that M5 uses, committed so that anyone can check or use them from the repository. They hold model parameters and predicted weekly distributions, and no observed outcomes. Don't edit or regenerate them: a rerun with the same Julia version should reproduce the CSVs, but its TOMLs carry new timestamps and so new digests.

| Path | Contents |
| --- | --- |
| `fits/<fold>/<model>/` | `run.toml` and `parameters.toml` of the ten fits pinned by the [freeze](../../../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions) |
| `predictions/temporal/<model>/` | Producer `run.toml` and `distributions.csv`: 414 evaluation weeks in 2018–2019 |
| `predictions/hold-<target>/<model>/` | Producer `run.toml`, `distributions.csv` (2013–2016 calibration and 2018–2019 evaluation weeks) and `evaluation-distributions.csv` |
| `predictions/temporal-common-dispersion/<dispersion>-dispersion/<role>/` | The [common-dispersion secondary](../../../configs/m5/temporal-common-dispersion.md), made from the temporal pair |
| `calibrated/hold-<target>/` | Calibration `run.toml`, plus `<role>-producer.toml` and `<role>-distributions.csv` for `baseline` and `comparison` |
| `SHA256SUMS` | The published digest of every fit and prediction file; check with `shasum -a 256 -c SHA256SUMS` |

`harmonic` is the baseline role and `linear` is the comparison role.

**How they were made.** On 22 December 2026, Will's side ran the two producers at the `pilot-freeze` tag (`26d75ce`) with Julia 1.12.7, the pinned fits, demography and regional weather, and the outcome-free exposure exports. Every input matched its pin in the [input manifest](../../analysis-inputs.toml) or the freeze table. Running the same producers on `main` at `d9d9354` gave byte-identical CSVs. The common-dispersion producer isn't in the tag, so it ran on `main` at that commit. [Producer commands](../../../scripts/README.md#produce-the-temporal-distributions)

## Same-country calibration

On 22 December 2026, Will's side used Julia 1.12.7 at the `pilot-freeze` tag (`26d75ce`) to fit one observation multiplier per model on the target's complete baseline-screened 2013–2016 weeks. All four pairs are eligible. The Japanese multipliers scale the expected reports and the US multipliers scale PCR positivity odds. The calibrated files carry the adjusted distributions on the original evaluation weeks. [Frozen calibration procedure](../../../configs/frozen/README.md#calibrate-the-target-pair)

| Target | Calibration weeks per model | Evaluation weeks per model | Harmonic log multiplier | Linear log multiplier |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 207 | 104 | +0.021132 | −1.412757 |
| Okinawa | 207 | 104 | +2.343902 | +2.968846 |
| HHS Region 1 | 208 | 103 | −0.864594 | −0.940308 |
| HHS Region 5 | 208 | 103 | +0.722321 | +0.875732 |

All eight log multipliers are inside the bounds of −4 and +4. The four US likelihood upper bounds are within `1e-6` log units of the selected likelihoods. The pair records give the full-precision values, calibration input digest, frozen config and pins for the scoring files.

### Reproduce the calibration

From a checkout with the blind pins, set `PANEL` to the staged pilot panel directory containing `weekly.csv` and `manifest.json`. Set `OUT` to a fresh private output directory and `FROZEN` to a new worktree path. Use absolute paths, Python 3.11 or later and Julia 1.12.7. The calibration observation exports are private.

```sh
set -eu
umask 077
BLIND="$PWD/data/pilots/m5-blind"
mkdir "$OUT"
git worktree add --detach "$FROZEN" pilot-freeze
cd "$FROZEN"
pin() {
  awk -v path="$1" '$2 == path {print $1; found = 1} END {exit !found}' "$BLIND/SHA256SUMS"
}
while read -r fold target; do
  prefix="predictions/hold-$fold"
  obs="$OUT/$fold-observations.csv"
  python3 python/export_pilot_fit_observations.py "$PANEL" \
    --target "$target" --purpose calibration --screen baseline > "$obs"
  julia --startup-file=no --project=. scripts/pilot_target_calibration.jl \
    "$obs" \
    "$BLIND/$prefix/harmonic/distributions.csv" "$(pin "$prefix/harmonic/distributions.csv")" \
    "$BLIND/$prefix/harmonic/run.toml" "$(pin "$prefix/harmonic/run.toml")" \
    "$BLIND/$prefix/linear/distributions.csv" "$(pin "$prefix/linear/distributions.csv")" \
    "$BLIND/$prefix/linear/run.toml" "$(pin "$prefix/linear/run.toml")" \
    "$OUT/hold-$fold" --config "configs/frozen/calibration-$fold.toml"
done <<'TARGETS'
hokkaido JP-01
okinawa JP-47
hhs1 hhs1
hhs5 hhs5
TARGETS
```

The four pairs use empirical calibration outcomes from 2013–2016. Held-out performance still awaits scoring. Release the 2018–2019 outcomes after independent review and merge of these calibrated pins. [Release order](../../../notes/decisions.md#m5-production-on-wills-side-22-december-2026)
