# Do same-country rank reversals persist with seasonal target weather?

Empirical. In Okinawa and HHS Region 1, harmonics still led blind and linear weather still led after reporting calibration when the linear forecast used the target’s 2013–2016 seasonal weather profile. Measured 2017 weather improved both linear scores in Okinawa. In Region 1 it lowered the blind linear score and raised the calibrated score. Calibration lowered the absolute 2017 scores of all three Region 1 forecasts, with the harmonic score falling the most. [Measured-weather comparison](https://github.com/will-s-hart/rsv-seasonality/pull/448)

| Target | Mode | Weeks | Harmonics | Linear, measured | Linear, profile | Measured minus profile | Profile minus harmonics | Measured minus harmonics |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Okinawa | Blind | 52 | −2587.75 | −2697.34 | −2813.26 | +115.93 | −225.52 | −109.59 |
| Okinawa | Calibrated | 52 | −625.64 | −484.37 | −507.99 | +23.62 | +117.65 | +141.26 |
| HHS Region 1 | Blind | 52 | −172.84 | −191.56 | −181.14 | −10.43 | −8.30 | −18.72 |
| HHS Region 1 | Calibrated | 52 | −241.84 | −226.58 | −231.35 | +4.77 | +10.49 | +15.26 |

The replay applies the same design as #517 to the two targets with reversals in #448. Okinawa borrows Hokkaido’s parameters and HHS Region 1 borrows HHS Region 5’s. For each date from 1 January 2017, the profile uses the unsmoothed mean of the four temperatures and four specific humidities for the same month and day in 2013–2016. Both linear forecasts use the same measured weather and renewal state up to the switch, zero lag, scaling across the three retained locations, donor parameters and fitted dispersion. The score sums the weekly log predictive probabilities on the same 52 complete native weeks in each target. The within-linear score gaps measure the effect of substituting 2017 weather under the saved fit. The gaps versus harmonics compare the two complete predictive distributions, including their different donor parameters and dispersions. [Profile design](2026-12-19_will_same_country_target_weather_profile.md) · [Candidate fit pairs](https://github.com/will-s-hart/rsv-seasonality/pull/437)

The harmonic and linear calibration multipliers were 10.42183 and 19.46944 on the NB2 expected reports with sentinel-site offsets in Okinawa (207 target training weeks). They were 0.42122 and 0.39051 on the beta-binomial PCR positivity odds conditional on reported tests in Region 1 (208 weeks). Each linear pair shares a multiplier. All four log multipliers were interior to `[-4, 4]`. The maximum Region 1 gap to the training log-likelihood upper bound was `5.78e-7`, within the `1e-6` tolerance. The harmonic and linear NB2 shapes were 7.825 and 4.664. The corresponding beta-binomial concentrations were 134.611 and 91.670.

These two same-country transfers cover one retrospective tuning year. The result informs the scoring and transfer-fold interpretation in the first M4 checklist item, the freeze proposal. Will and Torkel own the production fit and transfer decisions. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Run from the repository root at `6e3ba8a` with Julia 1.12.7 and the pinned pilot-profile environment. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged daily inputs. Set `OBSERVATION_EXPORTS` to the directory containing baseline exports `temporal/training.csv`, `temporal/tuning.csv`, `hold-okinawa/training.csv` and `hold-hhs1/training.csv`. Set `SAVED_FITS` to the #437 candidate fit directory with the `hold-okinawa/` and `hold-hhs1/` pairs. Set `RSV_JULIA` to Julia 1.12.7, `REPLAY` to a scratch file and `OUTPUT` to a new scratch directory. [Observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Configured fit recipe](https://github.com/will-s-hart/rsv-seasonality/pull/432)

The replay checks the regional weather and saved fit digests, the exact native week boundaries, and equal pre-switch weather, infection histories, renewal states and training observation means across the two linear forecasts. All eight #448 scores and four linear-minus-harmonic gaps matched at two decimals. All four calibration multipliers matched at five decimals. The score table rounds after calculating differences. The recipe reuses the #517 scoring code and writes disposable `scores.csv` (SHA-256 `66740b9320fae7320bc8453418b63b6319010e12f394a73611ca3b8adf729977`) and `run.toml` with the input digests, configurations, scaling, calibration, dispersion and fit diagnostics.

<details>
<summary>Julia command</summary>

```sh
PRIOR_REPORT=reports/2026-12-19_will_same_country_target_weather_profile.md
{
    awk '/^include\(joinpath/ { copy = 1 } /^targets = / { exit } copy' "$PRIOR_REPORT"
    cat <<'JULIA'
targets = (
    ("JP-47", "okinawa",
     (("0a07d7b6f85e295fbfd43e5fe343d958841f97148d7f972738d9f3494da737ec",
       "3d245ef29415465124faae0bba90171f45b3782d0475a8417f4a1c69111c8fc3"),
      ("628d073d96d51ccafe4d07d3dcfbc952dc64341211d77f0723ceac315011da12",
       "92b99f00784cb1f976fcf20628c1a6db9a8570a8e5487b1f7c4237ff90dfda6a")),
     ((-2587.75, -2697.34, -109.59), (-625.64, -484.37, 141.26))),
    ("hhs1", "hhs1",
     (("d19d753be97a8f5c7d697a2ec8984ee6ec20ad2201b613a0526dde84c1ced236",
       "88c8210cd31d593f7cf045bccfde05e07842db71aceb9235c77c766a04be5184"),
      ("c8e4c31a620c612679e13612562a4e8258d48fe32d19c6b051a8d1d81150054c",
       "8e973eefa09cee6fd01d0908849bc9ee862b25eb15b6f35db757937152835d98")),
     ((-172.84, -191.56, -18.72), (-241.84, -226.58, 15.26))),
)
JULIA
    awk '/^results = map/ { copy = 1 } /^JULIA$/ { exit } copy' "$PRIOR_REPORT"
    cat <<'JULIA'
published_multipliers = ((10.42183, 19.46944), (0.42122, 0.39051))
for (result, expected) in zip(results, published_multipliers)
    fits = [fit["calibration_fit"] for fit in result.settings["fits"]]
    multipliers = [exp(fit[:log_multiplier]) for fit in fits]
    @assert Tuple(round.(multipliers; digits=5)) == expected
end
JULIA
} > "$REPLAY"
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 "$RSV_JULIA" --startup-file=no --threads=1 \
    --project=environments/pilot-profile "$REPLAY" \
    "$DEMOGRAPHY_DIR" "$OBSERVATION_EXPORTS" "$REGIONAL_WEATHER" "$SAVED_FITS" "$OUTPUT"
```

</details>
