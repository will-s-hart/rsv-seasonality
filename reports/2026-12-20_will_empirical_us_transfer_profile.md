# Japan-to-US empirical weather contrast profile

**Empirical result.** The unrestricted linear and four-unit shared neural fits to Japanese surveillance gave negative warm-minus-mild contrasts on HHS Regions 1 and 5 weather. Forcing a contrast of +0.10 increased the linear training objective by 101.75 and 105.24 log units. The neural increases were 14.56 and 6.28. In all four comparisons, the positive contrast improved Hokkaido’s 2017 source log score and lowered Okinawa’s. The two source prefectures therefore gave opposite tuning preferences between the free and positive endpoints.

This advances the first M4 checklist item by adding empirical evidence on what source-country training and tuning can establish for the cross-country portion of the freeze proposal. The analysis ends after source fitting, source tuning and the weather contrast on the two US targets. The US input to the profiles is daily 2013–2016 weather. Geographic eligibility still awaits target observation rules and the owners’ decision. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Original profile design](https://github.com/will-s-hart/rsv-seasonality/pull/483)

## Design and weather support

The fit uses 207 complete 2013–2016 NESID diagnosis weeks each from Hokkaido (`JP-01`) and Okinawa (`JP-47`). The zero-lag daily renewal model uses an NB2 observation law with a paediatric sentinel-site offset and one fitted shape across the two prefectures. After fitting, each profile point advances the source states with fixed parameters and sums weekly log predictive mass across the 52 complete 2017 weeks in each prefecture, from 2 January to 31 December.

At each US region, the contrast is the difference in mean weather contribution to log reproduction between the 146 hottest days in 2013–2016 and the 146 days around the median temperature. Specific humidity stays paired with the temperature observed on each day. The source reference weights Hokkaido and Okinawa equally. Distances use the same source-standardised temperature and humidity as the fit. The benchmark is the 95th percentile of source days’ nearest-neighbour distance to source weather in other years.

| Target | Warm days beyond benchmark | Mild days beyond benchmark |
| --- | ---: | ---: |
| HHS Region 1 | 23 / 146 | 36 / 146 |
| HHS Region 5 | 14 / 146 | 19 / 146 |

Each four-unit tanh fit used L2 penalty 0.1. The original grid fixes each region’s contrast separately at −0.10, 0 and +0.10 after a single unrestricted fit per model. The eight constrained starts begin from the source fits, with the preceding grid endpoint replacing the weakest start after the first point. The original optimiser uses seed 20261209, up to 1,000 L-BFGS iterations per start and the built-in refinement when needed.

## Profile results

The objective is the negative joint training log likelihood plus the penalty. Its change is relative to the free fit of the same model. The same free endpoint gives both regions’ free contrasts, so its source scores and objective repeat. Tuning columns are sums of weekly log scores at each source location, with higher scores preferred. The maximum absolute gradient is measured in optimiser coordinates.

### Linear

| HHS region | Contrast | Training log likelihood | Penalty | Objective | Change in objective | Hokkaido score | Okinawa score | Max gradient |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 1 | Free (−0.078) | −1825.19 | 0.00 | 1825.19 | 0.00 | −462.79 | −211.00 | `9.97e-11` |
| 1 | −0.10 | −1826.84 | 0.00 | 1826.84 | +1.65 | −459.70 | −211.23 | `1.49e-4` **Fail** |
| 1 | 0.00 | −1863.68 | 0.00 | 1863.68 | +38.49 | −415.57 | −209.00 | `7.83e-5` |
| 1 | +0.10 | −1926.94 | 0.00 | 1926.94 | +101.75 | −300.97 | −221.93 | `6.06e-5` |
| 5 | Free (−0.060) | −1825.19 | 0.00 | 1825.19 | 0.00 | −462.79 | −211.00 | `9.97e-11` |
| 5 | −0.10 | −1829.97 | 0.00 | 1829.97 | +4.78 | −448.69 | −211.33 | `6.15e-11` |
| 5 | 0.00 | −1846.41 | 0.00 | 1846.41 | +21.21 | −432.94 | −208.69 | `3.65e-5` |
| 5 | +0.10 | −1930.43 | 0.00 | 1930.43 | +105.24 | −301.04 | −224.01 | `6.85e-5` |

### Shared neural

| HHS region | Contrast | Training log likelihood | Penalty | Objective | Change in objective | Hokkaido score | Okinawa score | Max gradient |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 1 | Free (−0.228) | −1661.40 | 10.93 | 1672.33 | 0.00 | −492.87 | −204.51 | `3.22e-6` |
| 1 | −0.10 | −1656.98 | 13.94 | 1670.92 | −1.42 | −448.31 | −218.43 | `2.57e-7` |
| 1 | 0.00 | −1663.37 | 13.85 | 1677.22 | +4.89 | −408.37 | −233.10 | `4.33e-6` |
| 1 | +0.10 | −1673.25 | 13.64 | 1686.90 | +14.56 | −373.28 | −247.89 | `1.29e-7` |
| 5 | Free (−0.164) | −1661.40 | 10.93 | 1672.33 | 0.00 | −492.87 | −204.51 | `3.22e-6` |
| 5 | −0.10 | −1663.34 | 11.96 | 1675.30 | +2.97 | −491.21 | −211.80 | `5.20e-5` |
| 5 | 0.00 | −1659.39 | 14.49 | 1673.88 | +1.54 | −432.64 | −220.90 | `1.23e-7` |
| 5 | +0.10 | −1665.28 | 13.34 | 1678.62 | +6.28 | −432.34 | −210.08 | `4.50e-5` |

Both linear zero-contrast fits improved the tuning score in both prefectures, with Hokkaido gains of +47.22 and +29.85 log units and Okinawa gains of +2.00 and +2.31. The zero neural fits cost 4.89 and 1.54 training objective units and split the source tuning preferences. At +0.10 the linear Hokkaido gains were +161.82 and +161.75, with Okinawa losses of 10.93 and 13.01. The neural Hokkaido gains were +119.59 and +60.52, with Okinawa losses of 43.38 and 5.56. The Japanese training and tuning criteria thus give different rankings of the tested profiles, with tuning preference depending on which source location is scored.

## Checks and limits

Thirteen of the 14 distinct fits met the original `1e-4` maximum gradient cutoff, including every zero and positive fit. The Region 1 linear −0.10 point reported `1.49e-4` and is flagged above. The script checked population balance, replayed the penalised training objective within `1e-6` and enforced fixed contrasts within `1e-9`. The run record reports eight starts for each fit.

The Region 1 neural −0.10 endpoint reached a training objective 1.42 units below the free endpoint. The three best L-BFGS endpoints before refinement spanned up to 38.43 objective units at the Region 1 linear +0.10 point. These are local endpoint comparisons from the original continuation grid. The 2017 scores evaluate the Japanese source series, and the weather-distance counts describe the target temperatures and humidities relative to the source reference. Together they describe the evidence available before a target likelihood is specified.

## Reproduction

The profile ran from the clean #483 source at `00d8059a98521c993b5ef7934cba5b3a31392b38` on Julia 1.12.7. From a checkout with that commit available, set `RSV_ARTIFACTS` to the staged pilot artifact directory and `JULIA_BIN` to a Julia 1.12.7 executable. Use Bash. [Source checkout](https://github.com/will-s-hart/rsv-seasonality/tree/00d8059a98521c993b5ef7934cba5b3a31392b38)

```bash
set -euo pipefail
work=$(mktemp -d)
git worktree add --detach "$work/source" 00d8059a98521c993b5ef7934cba5b3a31392b38
release="$RSV_ARTIFACTS/inputs/first-panel-release-bd99a425"
weather="$RSV_ARTIFACTS/inputs/measured-weather-20261207-2100/weather_daily.csv"
for split in training tuning; do
    awk -F, 'NR == 1 || $1 ~ /^JP-(01|47)$/' \
        "$release/observation-exports/temporal/$split.csv" > "$work/$split.csv"
done
cd "$work/source"
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 \
    "$JULIA_BIN" --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/pilot_transfer_profile.jl "$work/us" us "$release/extracted/demography" \
    "$work/training.csv" "$work/tuning.csv" "$weather"
```

The command writes `profiles.csv` and `run.toml` in `$work/us`. The run record gives the input and environment digests, settings, source order and objective and gradient for all eight starts at every fit.

The source checkout was clean. The script checked the exact regional weather pin, verified both Japanese daily demography files against their sidecars and committed source pins, and validated the native weeks in the isolated observation exports. The nearest-source distance benchmark was 0.036588 on the source-standardised scale. The command took 8 minutes 29 seconds.

| Run record item | SHA-256 |
| --- | --- |
| Profile script | `9ae952545cc6ef36ead8942cd1ddfc093230b4787b214448d963c5ef9f98dc5b` |
| Pinned environment manifest | `ac20653977175c2b06d2b7fa648e1a40a00e496060e2a4851687b4cfad3cdad0` |
| Regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Japan training export | `f95e1ff478986c679bc67b2bc77dd65910d20e81ffd6986dc2ba4bc035991f2d` |
| Japan tuning export | `7a1095677fb38c33687f2a2051f39438a573a3be5e460adc907d7bb4c69d60de` |
| Hokkaido demography | `19c57099da75843c9297be709144672f0e4df04eb9918f3e64e30561540b001f` |
| Okinawa demography | `4e6462dbd7f4293e0455982f7610ae000e848dc02374a087bd606483978064af` |
| Profile CSV | `8c01f982ffa251adf0d5b9b9484e4c46e01f3d69555bcff38f8d41e5569ddf2b` |
