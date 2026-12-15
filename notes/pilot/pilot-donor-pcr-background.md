# Donor background-testing sensitivity for the US pilot

Two candidate background proxies are available for the single-region US holdouts. The first uses the target’s reported total PCR tests $N$. The second uses $N(1-\hat p_D)$, where $\hat p_D$ is a seasonal PCR-positive share fitted to retained-region weeks. Both use total tests as the trial count. Under the [conditional positivity link](../modelling-methodology.md#daily-renewal-implementation), error in the log background changes the log odds by the same magnitude in the opposite direction at fixed expected positives.

## Training replay

Fit one intercept and one annual sine/cosine pair to the retained region’s PCR counts by binomial log likelihood. The phase uses each native week’s midpoint in days since 1 January 2013, divided by 365.2425 and multiplied by $2\pi$. Use only complete 2013–2016 retained weeks passing the chosen test-count floor. Form the prediction using the retained fit and the target week’s dates and total tests. Then compare both proxies with the target’s reported negatives, $N-Y$, on matching complete 2013–2016 weeks where both streams meet the same floor. With a floor of 100 tests, the Region 5 fit still uses 208 weeks and the target comparison uses 172. The 2017 tuning weeks, 2018–2019 evaluation weeks and CDC outlier flags are outside this diagnostic.

| Donor to target | PCR tests per side | Donor fit weeks | Matched weeks | Total tests median absolute log error | Donor share median absolute log error |
| --- | ---: | ---: | ---: | ---: | ---: |
| Region 1 to 5 | ≥1 | 208 | 208 | 0.02588 | 0.00624 |
| Region 1 to 5 | ≥100 | 172 | 172 | 0.03410 | 0.00800 |
| Region 5 to 1 | ≥1 | 208 | 208 | 0.01772 | 0.00992 |
| Region 5 to 1 | ≥100 | 208 | 172 | 0.02016 | 0.01041 |

Across complete paired weeks, the donor-share predicted-to-observed negative volume ratios were 1.0132 for Region 5 and 0.9876 for Region 1. The total-test ratios were 1.0767 and 1.0615. To assess the weekly shape separately from a constant offset, subtract each method’s median log error on the comparison weeks. The 90th percentile of the remaining absolute errors was 0.0332 and 0.0419 for donor share, compared with 0.1284 and 0.1033 for total tests. The centered comparison is retrospective and does not enter either prediction or fit.

The donor-share rule supports a within-US sensitivity before the [joint observation and scoring freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108). It relies on the reported tested mix transferring between the two regions and on target test totals being available. The fit does not establish conditional independence, testing eligibility or an independently justified reporting multiplier. The Japan-to-US holdout has no retained PCR donor, so Will and Torkel still need to agree on its background and whether a blind score is supported. Keep the comparator and renewal predictions fixed when comparing background assumptions after the freeze.

The [fixed-prediction background check](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-10_will_pilot_pcr_background_score_sensitivity.md) compares reported-test and same-region seasonal backgrounds on the two receiving profile replays. Changing the background reduces the training score at the tested coordinates under both laws, including after a separate one-level adjustment per region. This comparison fixes the saved weekly predictions and finite concentration. Torkel can run separate full training refits on the same keys with the two columns and record the column digest. Will can reconcile the resulting reporting scores before choosing a background for evaluation.

## Reproduction

Use the verified [first panel bundle](../modelling-methodology.md#first-pilot-inputs) and Python with NumPy and SciPy.

```sh
python -B scripts/audit_pilot_donor_pcr_background.py "$PILOT_BUNDLE" > results/pilot-donor-pcr-background.json
```

The command verifies the staged weekly digest and source identities, and reports the coefficients and error metrics for each direction and floor. The [replay report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-07_will_pilot_donor_pcr_background.md) records pins and independent checks.

## Candidate backgrounds for the first all-location training profile

The [training-year replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_pcr_background_training_years.md) compared the shape of reported-test and seasonal-share backgrounds on the same weeks. Export the two candidates on the verified all-location PCR fitting support before beginning the paired reporting-law comparison.

```sh
python3 -B scripts/export_pilot_pcr_background.py "$PILOT_BUNDLE" --screen baseline \
    > results/pilot-pcr-background-baseline.csv
```

Use `reported_tests` as the simple conditional background candidate. `background_seasonal_share` multiplies it by the fitted negative share from the other three training years in the same region. The output contains the native interval keys and both candidates on the same rows. Select one background column for both PCR laws and retain the file digest, screen and column in the run record. Run `--screen min_100_tests` to export the screened support and repeat the reference fits on that support. The seasonal candidate uses training reporting data and should be interpreted as a sensitivity. These are all-location training inputs. The transfer and evaluation decisions remain open. [Export verification](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-09_will_pcr_background_offsets.md)
