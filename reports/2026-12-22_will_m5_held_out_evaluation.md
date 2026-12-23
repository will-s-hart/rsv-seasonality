# Frozen pilot evaluation for 2018–2019

**Empirical. Shared climate response supported under the registered temporal rule.** The four primary two-year gains for linear weather over harmonics were +182.17 in Hokkaido, +11.18 in Okinawa, +139.26 in HHS Region 1 and +162.30 in HHS Region 5. All four were positive. Hokkaido and both US regions exceeded their week-scaled benchmarks. Okinawa favored harmonics in 2018 and linear weather in 2019. [Registered rule](../notes/decisions.md#freeze-addendum-20-december-2026) · [M5 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/426)

The evaluation used the ten 2013–2016 fits fixed by [`pilot-freeze`](https://github.com/will-s-hart/rsv-seasonality/tree/pilot-freeze), the released four-location surveillance panel and the baseline screen. The temporal fold used the original four-location fits. Each geographic fold omitted the target from fitting. Blind predictions inherited the same-country donor's observation parameters. The calibrated predictions used the pre-pinned single target multiplier fitted on complete 2013–2016 target weeks, holding dynamics and dispersion fixed. Scores sum weekly log predictive masses on matched native weeks, with annual subtotals assigned by week midpoint. The benchmark is descriptive. Each location's scores stay on its native stream's scale. [Observation rules and folds](../notes/decisions.md#pilot-freeze) · [Calibration estimates](../data/pilots/m5-blind/README.md#same-country-calibration)

## Primary temporal fold

Japan uses NESID case counts and exposure in paediatric sentinel site-weeks. The US uses NREVSS PCR positives and exposure in reported tests. The paired difference D is linear weather minus harmonics. The two-year reference B is 6.14 × common weeks / 52.

| Location | Period | Weeks | Exposure | Harmonics | Linear weather | D | B |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | All | 104 | 14,450 | -831.54 | -649.37 | +182.17 | 12.28 |
| Hokkaido | 2018 | 52 | 7,275 | -467.54 | -325.37 | +142.17 |  |
| Hokkaido | 2019 | 52 | 7,175 | -364.00 | -324.00 | +40.00 |  |
| Okinawa | All | 104 | 3,532 | -513.78 | -502.59 | +11.18 | 12.28 |
| Okinawa | 2018 | 52 | 1,768 | -213.96 | -235.40 | -21.43 |  |
| Okinawa | 2019 | 52 | 1,764 | -299.81 | -267.19 | +32.62 |  |
| HHS Region 1 | All | 103 | 82,779 | -701.77 | -562.51 | +139.26 | 12.16 |
| HHS Region 1 | 2018 | 51 | 37,523 | -295.67 | -247.88 | +47.79 |  |
| HHS Region 1 | 2019 | 52 | 45,256 | -406.11 | -314.64 | +91.47 |  |
| HHS Region 5 | All | 103 | 405,646 | -846.63 | -684.32 | +162.30 | 12.16 |
| HHS Region 5 | 2018 | 51 | 195,739 | -378.87 | -325.10 | +53.77 |  |
| HHS Region 5 | 2019 | 52 | 209,907 | -467.76 | -359.23 | +108.53 |  |

## Same-country transfer

Linear weather led in two blind folds (Hokkaido and Region 5) and in all four calibrated folds. Calibration changed the preferred model in Okinawa and Region 1. Both calibrated models scored lower than their own blind predictions in Region 1. The two midpoint years agreed in sign within every target and mode. Each target had one same-country donor.

### Blind

| Target | Period | Weeks | Exposure | Harmonics | Linear weather | Linear minus harmonics |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | All | 104 | 14,450 | -1655.16 | -747.45 | +907.71 |
| Hokkaido | 2018 | 52 | 7,275 | -791.52 | -374.52 | +417.00 |
| Hokkaido | 2019 | 52 | 7,175 | -863.64 | -372.93 | +490.70 |
| Okinawa | All | 104 | 3,532 | -5939.61 | -6774.07 | -834.46 |
| Okinawa | 2018 | 52 | 1,768 | -2978.57 | -3187.43 | -208.87 |
| Okinawa | 2019 | 52 | 1,764 | -2961.05 | -3586.64 | -625.59 |
| HHS Region 1 | All | 103 | 82,779 | -447.17 | -491.74 | -44.57 |
| HHS Region 1 | 2018 | 51 | 37,523 | -196.43 | -229.71 | -33.28 |
| HHS Region 1 | 2019 | 52 | 45,256 | -250.74 | -262.03 | -11.29 |
| HHS Region 5 | All | 103 | 405,646 | -1200.63 | -874.74 | +325.89 |
| HHS Region 5 | 2018 | 51 | 195,739 | -550.26 | -412.42 | +137.84 |
| HHS Region 5 | 2019 | 52 | 209,907 | -650.37 | -462.32 | +188.05 |

### Calibrated

| Target | Period | Weeks | Exposure | Harmonics | Linear weather | Linear minus harmonics |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | All | 104 | 14,450 | -1656.53 | -596.41 | +1060.12 |
| Hokkaido | 2018 | 52 | 7,275 | -793.01 | -298.99 | +494.01 |
| Hokkaido | 2019 | 52 | 7,175 | -863.53 | -297.42 | +566.11 |
| Okinawa | All | 104 | 3,532 | -1533.83 | -1290.99 | +242.84 |
| Okinawa | 2018 | 52 | 1,768 | -734.11 | -583.43 | +150.68 |
| Okinawa | 2019 | 52 | 1,764 | -799.72 | -707.56 | +92.16 |
| HHS Region 1 | All | 103 | 82,779 | -664.03 | -614.97 | +49.05 |
| HHS Region 1 | 2018 | 51 | 37,523 | -288.92 | -274.92 | +14.00 |
| HHS Region 1 | 2019 | 52 | 45,256 | -375.11 | -340.06 | +35.06 |
| HHS Region 5 | All | 103 | 405,646 | -955.41 | -715.69 | +239.72 |
| HHS Region 5 | 2018 | 51 | 195,739 | -421.82 | -334.34 | +87.48 |
| HHS Region 5 | 2019 | 52 | 209,907 | -533.59 | -381.35 | +152.24 |

### Cross-country transfer

| Direction | Blind | Calibrated | Missing frozen observation rule |
| --- | --- | --- | --- |
| US to Japan | Unavailable | Unavailable | Expected diagnoses per sentinel and NB2 shape |
| Japan to US | Unavailable | Unavailable | PCR positivity mapping, background testing and beta-binomial concentration |

The Japan-to-US direction would also require a qualified harmonic fit on the Japanese donors. [Cross-country eligibility decision](../notes/decisions.md#cross-country-observation-eligibility-m4-follow-up-17-december-2026)

## Registered temporal secondaries

All three use the primary fold's exposure and week counts shown above. The primary class uses the original temporal pair.

### Common dispersion

At either shared dispersion, linear weather led over the two years in Hokkaido and both US regions, while harmonics led in Okinawa. Linear-minus-harmonic differences were lower than the primary differences at both anchors in all four locations. The Hokkaido advantage at common dispersion came from 2018, with harmonics scoring higher in 2019 at both anchors.

The harmonic anchor uses an NB2 shape of 8.698 and PCR concentration of 175.474. The linear anchor uses an NB2 shape of 3.719 and PCR concentration of 84.044. The model supplying the dispersion reproduces its original score at each anchor. The other model keeps its original forecast mean or PCR positivity. Columns H, L and D give harmonic, linear and linear minus harmonic scores at that anchor.

| Location | Period | Harmonic anchor H | Harmonic anchor L | Harmonic anchor D | Linear anchor H | Linear anchor L | Linear anchor D |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | All | -831.54 | -746.28 | +85.27 | -690.83 | -649.37 | +41.45 |
| Hokkaido | 2018 | -467.54 | -373.38 | +94.17 | -370.21 | -325.37 | +44.84 |
| Hokkaido | 2019 | -364.00 | -372.90 | -8.90 | -320.61 | -324.00 | -3.39 |
| Okinawa | All | -513.78 | -613.26 | -99.48 | -447.17 | -502.59 | -55.42 |
| Okinawa | 2018 | -213.96 | -263.64 | -49.67 | -208.13 | -235.40 | -27.27 |
| Okinawa | 2019 | -299.81 | -349.62 | -49.81 | -239.04 | -267.19 | -28.15 |
| HHS Region 1 | All | -701.77 | -696.63 | +5.15 | -583.19 | -562.51 | +20.68 |
| HHS Region 1 | 2018 | -295.67 | -296.53 | -0.87 | -254.72 | -247.88 | +6.84 |
| HHS Region 1 | 2019 | -406.11 | -400.09 | +6.01 | -328.48 | -314.64 | +13.84 |
| HHS Region 5 | All | -846.63 | -779.84 | +66.79 | -729.29 | -684.32 | +44.97 |
| HHS Region 5 | 2018 | -378.87 | -365.63 | +13.24 | -336.56 | -325.10 | +11.46 |
| HHS Region 5 | 2019 | -467.76 | -414.21 | +53.55 | -392.73 | -359.23 | +33.50 |

### Seasonal-profile linear and four-unit shared neural

Relative to the 2013–2016 mean seasonal weather profile, actual-weather linear gained +25.65 and +56.19 in the two US regions, and lost 2.96 and 8.13 in Hokkaido and Okinawa. Each location showed the same sign in both held-out years. The fitted four-unit shared neural model with L2 0.1 scored below actual-weather linear over the two years at every location. Its biggest shortfall was in Okinawa.

| Location | Period | Profile linear | Profile minus harmonics | Actual linear minus profile | Shared neural | Neural minus harmonics | Neural minus actual linear |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | All | -646.41 | +185.13 | -2.96 | -758.51 | +73.04 | -109.13 |
| Hokkaido | 2018 | -325.32 | +142.23 | -0.06 | -412.88 | +54.66 | -87.51 |
| Hokkaido | 2019 | -321.10 | +42.91 | -2.91 | -345.63 | +18.37 | -21.62 |
| Okinawa | All | -494.46 | +19.32 | -8.13 | -955.60 | -441.82 | -453.00 |
| Okinawa | 2018 | -229.20 | -15.23 | -6.20 | -622.79 | -408.82 | -387.39 |
| Okinawa | 2019 | -265.26 | +34.55 | -1.93 | -332.81 | -33.00 | -65.62 |
| HHS Region 1 | All | -588.16 | +113.61 | +25.65 | -568.08 | +133.69 | -5.57 |
| HHS Region 1 | 2018 | -258.75 | +36.92 | +10.87 | -249.66 | +46.01 | -1.78 |
| HHS Region 1 | 2019 | -329.41 | +76.69 | +14.78 | -318.42 | +87.68 | -3.79 |
| HHS Region 5 | All | -740.52 | +106.11 | +56.19 | -693.72 | +152.90 | -9.40 |
| HHS Region 5 | 2018 | -347.32 | +31.55 | +22.23 | -312.27 | +66.60 | +12.83 |
| HHS Region 5 | 2019 | -393.19 | +74.57 | +33.97 | -381.45 | +86.31 | -22.23 |

## Release and review

The 22 December run exported the 2018–2019 observations at 22:01 UTC, after the primary blind predictions and common-dispersion pairs merged at 11:03 UTC, the other secondaries at 19:04 UTC and all eligible calibrated pairs at 19:05 UTC. Julia 1.12.7 scored on clean main commit `2a553d5` using the frozen primary scoring configurations at tag commit `26d75ce`. The score run records give the observation-read timestamps and pin the exact observations, distributions, producer records, configuration and emitted weekly scores. This is a retrospective evaluation with recorded exposure and realized weather, and earlier project source QA included some evaluation-period observations. [Blind pins #592](https://github.com/will-s-hart/rsv-seasonality/pull/592) · [Secondary pins #596](https://github.com/will-s-hart/rsv-seasonality/pull/596) · [Calibrated pins #597](https://github.com/will-s-hart/rsv-seasonality/pull/597) · [Prior source access](../notes/pilot/pilot-evaluation-access.md)

The independent Python recomputation matched all 4,968 weekly log masses across 24 scoring roles, with a largest absolute discrepancy of `2.59e-11` log units and zero impossible weeks. All 60 report rows and the registered temporal classification matched. [Independent review](https://github.com/will-s-hart/rsv-seasonality/pull/600#issuecomment-7978819649)

## Reproduce the scores

Start from the scoring code at `2a553d5` or a checkout with the same scorer, prediction pins and reporting command. Set `PANEL` to the staged four-location panel, `OUT` to a new absolute path for private outputs, and `JULIA` to Julia 1.12.7. The release exporter checks the panel and common evaluation-exposure receipt against the committed pins. The Julia scorer checks the producer, distribution and observation digests and requires their native weeks to match. It writes a run record, keys and weekly log masses for every role. [Scorer and receiver commands](../notes/pilot/pilot-geographic-holdouts.md#score-pinned-weekly-distributions)

```bash
set -euo pipefail
umask 077
mkdir -p "$OUT/configs"
python3 -B python/audit_pilot_fold_screen_support.py "$PANEL" \
  --evaluation-exposure > "$OUT/evaluation-exposure.json"
for target in none JP-01 JP-47 hhs1 hhs5; do
  python3 -B python/export_pilot_evaluation_observations.py "$PANEL" \
    "$OUT/evaluation-exposure.json" --target "$target" --screen baseline \
    > "$OUT/$target-observations.csv"
done

pin() {
  awk -v path="$2" '$2 == path {print $1; found = 1} END {exit !found}' "$1/SHA256SUMS"
}

score() {
  local directory=$1 producer=$2 distribution=$3 config=$4 target=$5 result=$6
  local observations="$OUT/$target-observations.csv"
  "$JULIA" --startup-file=no --project=. scripts/pilot_evaluation_score.jl \
    --config "$config" "$directory/$producer" "$(pin "$directory" "$producer")" \
    "$directory/$distribution" "$(pin "$directory" "$distribution")" \
    "$observations" "$(sha256sum "$observations" | cut -d' ' -f1)" "$OUT/$result"
}

frozen_config() {
  git show "pilot-freeze:configs/frozen/$1" > "$OUT/configs/$1"
}

blind=data/pilots/m5-blind
secondaries=data/pilots/m5-secondaries
for role in baseline comparison; do
  model=harmonic
  if [ "$role" = comparison ]; then model=linear; fi
  config="score-temporal-$role.toml"
  frozen_config "$config"
  prefix="predictions/temporal/$model"
  score "$blind" "$prefix/run.toml" "$prefix/distributions.csv" \
    "$OUT/configs/$config" none "temporal/$role"
  for anchor in baseline comparison; do
    prefix="predictions/temporal-common-dispersion/$anchor-dispersion/$role"
    score "$blind" "$prefix/run.toml" "$prefix/distributions.csv" \
      "$OUT/configs/$config" none "common-$anchor/$role"
  done
  while read -r fold target; do
    config="score-hold-$fold-blind-$role.toml"
    frozen_config "$config"
    prefix="predictions/hold-$fold/$model"
    score "$blind" "$prefix/run.toml" "$prefix/evaluation-distributions.csv" \
      "$OUT/configs/$config" "$target" "hold-$fold/blind/$role"
    config="score-hold-$fold-calibrated-$role.toml"
    frozen_config "$config"
    prefix="calibrated/hold-$fold/$role"
    score "$blind" "$prefix-producer.toml" "$prefix-distributions.csv" \
      "$OUT/configs/$config" "$target" "hold-$fold/calibrated/$role"
  done <<'FOLDS'
hokkaido JP-01
okinawa JP-47
hhs1 hhs1
hhs5 hhs5
FOLDS
done
for model in seasonal-profile-linear shared-neural; do
  prefix="$model/predictions"
  score "$secondaries" "$prefix/run.toml" "$prefix/distributions.csv" \
    "configs/m5/score-temporal-$model.toml" none "$model"
done
```

Pass each pair of score directories to the [paired reporting command](../notes/pilot/pilot-geographic-holdouts.md#report-paired-scores-by-fold-and-location), with the corresponding target observation CSV. For the primary only, supply `--primary-temporal` with the harmonic and linear producer digests from `data/pilots/m5-blind/SHA256SUMS`, in that order. For seasonal-profile linear and the shared neural fit, pass each original primary role first and the secondary score second. For the two common-dispersion pairs, pass the baseline and comparison directories for the same anchor.

The review role can reproduce the scores from the staged panel and the pre-release prediction pins. It receives the original score run digests and private outputs for independent Python recomputation of the weekly log masses and verification of the location totals. [Independent verification command](../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses)
