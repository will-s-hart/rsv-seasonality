# Opening-state sensitivity in the synthetic US readout profile

6 December 2026 · Started from live main `2cc96f9401fea105c107abee5e86f5f91feca8f0` · [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Fitting the opening state reduced the bias from a generic native start, and the separate US readout remained sensitive to the start. With a long opening history and fitted local intercepts and reporting scales, one of 12 training winners was the planted pair. With a fitted native opening, each winning candidate decreased the temperature weight from the planted −0.125, and the exact same-sum `(-0.25, 0)` won five times. A fixed generic native opening selected that pair in every seed. The best fitted native training scores were 30.16–167.30 log units below the corresponding best long-history scores. [Separate-US profile](https://github.com/will-s-hart/rsv-seasonality/pull/100) · [Local nuisance fit](https://github.com/will-s-hart/rsv-seasonality/pull/79)

The replay uses all 23 candidates and the same complete US weeks and synthetic counts in seeds `20261202` through `20261213`. Each candidate scores 416 training and 104 tuning location-weeks. Each native fit starts on 30 December 2012 and uses the opening-state grid and intercept and reporting bounds from the earlier nuisance replay. The long-history reference starts on 1 December 2008. The first row below holds its nuisance settings at their generating values. The remaining rows refit the two local intercepts and reporting scales on training weeks. All rows use the same binomial likelihood, fixed hidden features, renewal settings and negative-test backgrounds. The training fit is carried forward for tuning. [Entry point](../scripts/synthetic_us_opening_profile.jl) · [Generating settings](../scripts/synthetic_two_country.jl)

| Opening and nuisance rule | Planted training wins | Training winner also led tuning | Median training gain over planted | Median tuning loss to tuning maximum | Median daily response RMSE at the training winner |
| --- | ---: | ---: | ---: | ---: | ---: |
| Long history, generating local parameters | 3/12 | 1/12 | 0.352 | 0.130 | 0.00197 |
| Long history, fitted local parameters | 1/12 | 2/12 | 0.243 | 0.113 | 0.00264 |
| Generic native opening, fitted local parameters | 0/12 | 3/12 | 199.925 | 10.063 | 0.01014 |
| Fitted native opening and local parameters | 0/12 | 0/12 | 6.811 | 0.669 | 0.01034 |

For seed `20261206`, the long-history fit with local parameters refitted moved the training winner to weak displacement +0.150. Its training gain over the planted pair was 1.92 log units and it lost 2.98 to the tuning maximum at −0.150. The fitted native opening selected `(-0.25, 0)` again, with a training gain of 10.95 over the planted pair and a tuning loss of 2.19 to the maximum at +0.050. The response RMSE measures only deviations in the known synthetic log-response on 2017 weather. The comparisons depend on the tested native-state grid and the constant prehistory approximation. They leave the needed empirical initialization window and reporting family open. [Reporting calibration on the long-history probabilities](https://github.com/will-s-hart/rsv-seasonality/pull/101)

## Reproduction and checks

The replay uses Torkel's source profile at `72dd5a82ecf7943be313648f3fd466d23cb90c13` and Will's earlier nuisance-fit code at `4df7469e52ca0734542d647dca43748e04c6d948`. It takes their checkout directories as arguments. With no seed arguments it runs all 12 and writes their fit and dated probability CSVs under `results/synthetic-us-opening-profile/`.

```sh
git fetch origin main refs/pull/79/head
git worktree add --detach /tmp/rsv-readout-source 72dd5a82ecf7943be313648f3fd466d23cb90c13
git worktree add --detach /tmp/rsv-opening-source 4df7469e52ca0734542d647dca43748e04c6d948
julia --startup-file=no --project=. --threads=3 scripts/synthetic_us_opening_profile.jl \
    /tmp/rsv-readout-source /tmp/rsv-opening-source
```

An independent binomial-mass calculation matched 574,080 dated rows and all 2,208 candidate-location summaries within `5.1e-6` log units. The observed counts and 520 location-week keys agree with the pinned source for every candidate and rule. The generating-setting replay reproduced the examined source probabilities, and all 3,312 feasible ±0.1% perturbations of estimated reporting multipliers lowered the training score. Replacing the tuning counts in seed `20261206` preserved all 184 training fits and changed every tuning score. The replay is conditional on Julia 1.11.2 draws. On 7 December, the source head above passed independent review and merged through #100. A full 12-seed replay at that source and the same nuisance-fit pin reproduced all 574,080 dated rows and 2,208 fit rows byte for byte against the preceding independent replay. The starting-state, candidate and observation comparisons therefore retain their reported values. Will can compare the opening-state settings with jointly fitted reporting dispersion on the same training weeks. [Verified exact-source review](https://github.com/will-s-hart/rsv-seasonality/pull/100#issuecomment-7496144254)
