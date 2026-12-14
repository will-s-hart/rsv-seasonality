# PCR test totals as a background proxy on training weeks

7 December 2026 · Starting main `59e9d6acd5c9055e647a8b87f516e48eb07c5e69` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Replacing reported negative PCR tests with total tests at fixed expected positives lowers conditional log odds by a median of 0.0177 in HHS Region 1 and 0.0259 in Region 5. The decrease reaches 0.1 or more in 39 and 50 of the 208 complete training weeks, respectively. This quantifies one possible background substitution in the [existing negative-test forecast analysis](../notes/audits/nrevss-background-testing-2013-2019.md). The [paired exposure audit](https://github.com/will-s-hart/rsv-seasonality/pull/135) covers the same calendars using only total tests and site counts.

| PCR support | Region | Weeks | Median decrease | Maximum decrease | Week ending at maximum | Weeks at or above 0.1 |
| --- | ---: | ---: | ---: | ---: | --- | ---: |
| All tested | 1 | 208 | 0.0177 | 0.2748 | 16 February 2013 | 39 |
| All tested | 5 | 208 | 0.0259 | 0.2016 | 7 February 2015 | 50 |
| Both regions have at least 100 tests | 1 | 172 | 0.0202 | 0.2748 | 16 February 2013 | 34 |
| Both regions have at least 100 tests | 5 | 172 | 0.0341 | 0.2016 | 7 February 2015 | 47 |

Let `N` be reported PCR tests, `Y` be reported positive PCR tests and `A > 0` be fixed expected positives. With background `B`, the conditional log odds are `log(A / B)`. Substituting `N` for `N − Y` lowers them by exactly `log(N / (N − Y))`. All retained training weeks have positive negative-test counts. The diagnostic evaluates this algebra on observed training counts and fits no background or transmission model. The binomial likelihood still uses the reported total `N` as its trial count. [Observation link](../notes/modelling-methodology.md#daily-renewal-implementation)

The same diagnostic on the target side of a geographic fold would depend on held positive counts. The blind prediction needs its background shape from retained locations or external evidence. Will can use this training sensitivity to compare candidate background rules and retain the joint decision on the observation link, dispersion and scoring protocol. [Blind transfer protocol](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

The original CDC file matched SHA-256 `157893051636c43a29b7a881e6d031dc2381ce157c553b33c3586f992e7348cc`. An independent date replay matched all 416 selected pairs to the staged panel and reproduced all 12 summaries by directly evaluating both log odds. The receipt reproduced at SHA-256 `07064b05956f48148c764e0215d50c666124d70c0303296eb411568fa74da272`. Both existing command outputs remained byte-identical, and all 183 Python fixtures, Julia 1.11.2 setup and the whitespace check passed. [Background replay command](../notes/audits/nrevss-background-testing-2013-2019.md#training-only-use-of-total-tests-as-a-background-proxy)
