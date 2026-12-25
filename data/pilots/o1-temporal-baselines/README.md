# O1 post hoc temporal baseline predictions

These empirical, outcome-free predictions implement the first phase of the [one-time O1 comparison](../../../notes/decisions.md#one-time-post-hoc-comparison-o1) approved in [#628](https://github.com/will-s-hart/rsv-seasonality/issues/628). All six arms cover the 414 complete native weeks in the registered temporal fold. The rows contain predicted distributions with the original exposure. The registered M5 scores and class stand.

| Arm | Fit |
| --- | --- |
| `c1-step-1` | C1 temporal harmonics from the pooled starts at the 1.05 floor |
| `c1-step-2` | C1 temporal harmonics at the 0.5 floor |
| `c2-a` | C2 calendar regression with location-specific annual and semiannual harmonics |
| `c2-b` | C2 renewal with shared annual and semiannual harmonics |
| `c2-c` | C2 renewal with constant local transmission |
| `c2-d` | C2 renewal with location-specific annual harmonics |

Each arm has `own`, `common_harmonic` and `common_linear` distribution CSVs and M5-compatible producer records. The two common settings use the frozen temporal harmonic and linear dispersions, respectively, and preserve each arm's forecast mean or PCR positivity probability. The corresponding linear files are already pinned in [M5 blind](../m5-blind/README.md). Use `predictions/temporal/linear/` for `own`. Use `predictions/temporal-common-dispersion/baseline-dispersion/comparison/` for `common_harmonic` and `predictions/temporal-common-dispersion/comparison-dispersion/comparison/` for `common_linear`.

`SHA256SUMS` identifies the prediction CSVs and records for scoring. Check the published pins with `sha256sum -c SHA256SUMS` in this directory. The top-level `run.toml` records all six arm statuses. Scoring begins only once every approved prediction is on `main`. Report all comparisons together under O1 with the existing M5 temporal scorer and the `score-temporal-baseline.toml` and `score-temporal-comparison.toml` configurations. [M5 scorer command](../../../configs/m5/temporal-common-dispersion.md#score-after-the-evaluation-outcome-release)

## Reproduce the predictions

Use Julia 1.12.7, the pinned weather and demography, and the existing M5 outcome-free exposure export for the temporal fold. Use the retained C1 temporal fit directory from [#637](https://github.com/will-s-hart/rsv-seasonality/pull/637) as `C1_TEMPORAL` and the retained arm (c) fit directory from [#633](https://github.com/will-s-hart/rsv-seasonality/pull/633) as `C2_CONSTANT`. The archives' SHA-256 values are `9f6b0b97008cafe75e8170f302163f6e7a9e6f5a56fbb797b856c96b7a2df7a9` and `15de78e2088d573427ccaa1222fbe13644dc567ed2c215009fbe76af71bf0f93`, respectively.

Regenerate the other three C2 endpoints with the merged [C2 recipes](https://github.com/will-s-hart/rsv-seasonality/pull/633). These commands select endpoints on 2013–2016 before scoring 2017. Set `TRAINING_CSV` and `TUNING_CSV` to the isolated temporal exports and `OUT_A`, `OUT_BCD` and `OUT_O1` to fresh directories. Use the original archived arm (c) for its own forecasts. The renewal command regenerates arm (c) as part of the fixed warm-start procedure for arms (b) and (d).

```sh
export OPENBLAS_NUM_THREADS=1
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_calendar_regression.jl \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$OUT_A"
julia --startup-file=no --threads=4 --project=environments/pilot-profile scripts/pilot_calendar_renewal.jl \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" "$OUT_BCD"
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_o1_predictions.jl \
  "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$TEMPORAL_EXPOSURE_CSV" \
  "$C1_TEMPORAL" "$OUT_A" "$OUT_BCD" "$C2_CONSTANT" "$OUT_O1"
```

The prediction command uses the selected fit records, the outcome-free exposure export, the pinned weather and demography, and the existing M5 forecast files. It starts renewal trajectories at their 2013 opening states, with no reset in 2017 or 2018. It requires an exact match to the M5 linear week keys and records the source fit digests and convergence diagnostics. Producer record digests include timestamps. The published files identify the exact forecasts to score.

## Reproduce the O1 comparison

The authorized run scored all six baselines together on the 414 complete native
weeks of the 2018–2019 temporal fold. [Results and provenance](https://github.com/will-s-hart/rsv-seasonality/pull/645).
Reviewers can check the aggregates from the retained private score records and
weekly log masses without reopening the outcomes. The command documents the
authorized run and any later correction follows [O1](../../../notes/decisions.md#one-time-post-hoc-comparison-o1).

Run from the repository root with Bash and Julia 1.12.7. Set `PANEL` to the staged
released panel, `M5_EXPOSURE` to the retained evaluation exposure receipt and
`M5_TEMPORAL_RUN` to the original M5 temporal linear score's `run.toml`.
Use a fresh private directory for `OUT` and set `JULIA` to the Julia executable.
The exporter recovers the temporal observation CSV from the existing M5
release. Its digest and the scored week keys must match the original M5 run.

```bash
set -euo pipefail
umask 077
mkdir "$OUT"
obs="$OUT/observations.csv"
obs_pin=$(awk -F '"' '/^evaluation_observations_sha256 = / {print $2}' "$M5_TEMPORAL_RUN")
keys_pin=$(awk -F '"' '/^evaluation_keys_sha256 = / {print $2}' "$M5_TEMPORAL_RUN")
python3 -B python/export_pilot_evaluation_observations.py "$PANEL" "$M5_EXPOSURE" \
  --target none --screen baseline > "$obs"
printf '%s  %s\n' "$obs_pin" "$obs" | sha256sum --check --status

pin() {
  awk -v path="$2" '$2 == path {print $1; found = 1} END {exit !found}' "$1/SHA256SUMS"
}

score() {
  local pins=$1 path=$2 role=$3 result=$4
  "$JULIA" --startup-file=no --project=. scripts/pilot_evaluation_score.jl \
    --config "configs/frozen/score-temporal-$role.toml" \
    "$pins/$path/run.toml" "$(pin "$pins" "$path/run.toml")" \
    "$pins/$path/distributions.csv" "$(pin "$pins" "$path/distributions.csv")" \
    "$obs" "$obs_pin" "$OUT/$result"
  printf '%s  %s\n' "$keys_pin" "$OUT/$result/keys.csv" | sha256sum --check --status
}

o1=data/pilots/o1-temporal-baselines
m5=data/pilots/m5-blind
for arm in c1-step-1 c1-step-2 c2-a c2-b c2-c c2-d; do
  for setting in own common_harmonic common_linear; do
    score "$o1" "$arm/$setting" baseline "$setting/$arm"
  done
done
score "$m5" predictions/temporal/linear comparison own/linear
score "$m5" predictions/temporal-common-dispersion/baseline-dispersion/comparison \
  comparison common_harmonic/linear
score "$m5" predictions/temporal-common-dispersion/comparison-dispersion/comparison \
  comparison common_linear/linear
```

The M5 scorer writes a run record, exact keys and weekly log masses for each
role and setting. Sum `log_mass` within each location and subtract the baseline
total from the linear total at the corresponding dispersion setting. This
reports the six paired comparisons at each setting on each location's own
scale.
