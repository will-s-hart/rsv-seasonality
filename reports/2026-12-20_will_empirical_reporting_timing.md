# Seven-day weather and reporting shifts on the pilot panel

Both seven-day shifts improved Hokkaido’s empirical 2017 log score by about 14.2 units and lowered it at the other three pilot locations. At every location the shifted fits scored within 0.045 log units of each other on the same 52 complete native weeks.

The comparison informs the lag and observation assumptions in the M4 freeze proposal. Each shared linear weather model was fit jointly on 2013–2016 and propagated through 2017 with its fitted parameters fixed. The baseline used current weather and the original infection-to-report kernels. The weather-lag fit used temperature and specific humidity from seven days earlier. The reporting-shift fit moved both country kernels seven days later, keeping observations and exposures attached to their original native weeks. All three fits shared the opening dates, daily demography, unlagged training-weather standardisation, and baseline screens. Japan used NB2 with the sentinel-site offset and a fitted common shape. The US used beta-binomial PCR positives conditional on reported tests with a fitted common concentration. [M4 tracking issue](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Torkel’s synthetic timing comparison](https://github.com/will-s-hart/rsv-seasonality/blob/12e4af5af18c6474847cc834b01e8fc46e4cb29d/reports/2026-12-20_torkel_codex.md)

| Location | Baseline log score | Weather lag log score | Reporting shift log score | Weather lag − baseline | Reporting shift − baseline | Weather lag − reporting shift |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | −396.327 | −382.153 | −382.108 | +14.175 | +14.219 | −0.044 |
| Okinawa | −216.520 | −219.739 | −219.743 | −3.219 | −3.223 | +0.003 |
| HHS Region 1 | −215.353 | −216.770 | −216.742 | −1.417 | −1.389 | −0.028 |
| HHS Region 5 | −269.282 | −269.779 | −269.793 | −0.497 | −0.511 | +0.014 |

Differences use the unrounded sums of weekly log predictive mass. The single 2017 tuning year gives little empirical separation between the two timing explanations.

| Fit | Training objective | Maximum absolute gradient | Best-three objective spread before selected-fit polish |
| --- | ---: | ---: | ---: |
| Baseline | 3333.46851 | `2.73e-7` | `4.48e-7` |
| Weather lag | 3352.42435 | `1.75e-6` | `2.13e-7` |
| Reporting shift | 3352.45877 | `2.69e-7` | `1.25e-7` |

All three eight-start fits met P8’s gradient cutoff of `1e-4`. Each used 207 complete training weeks per Japanese location and 208 per US region. The retained observation reader validated the native week keys, and the timing variants reused those same weeks and denominators. The recipe checked population balance and replayed each selected training objective within `1e-6`. The gradient cutoff checks local convergence.

## Reproduction

Use Julia 1.12.7. Set `SOURCE` to a new worktree path and `OUTPUT` to a fresh results directory. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged daily inputs, and `OBSERVATION_EXPORTS` to the directory containing `temporal/training.csv` and `temporal/tuning.csv`. The command uses the pinned regional digest and includes the seven days preceding each location’s native opening for lagged weather. [Producing recipe](https://github.com/will-s-hart/rsv-seasonality/blob/12e4af5af18c6474847cc834b01e8fc46e4cb29d/scripts/pilot_lag_timing.jl) · [Observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

```sh
git worktree add --detach "$SOURCE" 12e4af5af18c6474847cc834b01e8fc46e4cb29d
cd "$SOURCE"
"${RSV_JULIA:-julia}" --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_lag_timing.jl "$OUTPUT" linear "$DEMOGRAPHY_DIR" \
  "$OBSERVATION_EXPORTS/temporal/training.csv" "$OBSERVATION_EXPORTS/temporal/tuning.csv" \
  "$REGIONAL_WEATHER"
```

The recipe sets one BLAS thread and seed `20261209`. It writes `scores.csv` and `run.toml` with the clean producing commit, input digests, settings, and all 24 start diagnostics.
