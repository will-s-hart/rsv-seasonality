**Ready for review**

# Produce the fixed temporal predictive distributions

This prepares the four-location temporal scoring checklist in [M5 #426](https://github.com/will-s-hart/rsv-seasonality/issues/426). From main at `c0cc774`, the new producer takes a saved fit, the independent pins of its two TOMLs, the matching training recipe, and outcome-free predictors. It applies the trained observation model to complete native evaluation weeks and emits the scorer's weekly parameter CSV. Each producer record identifies its comparator role, source fit pins, exposure and distribution pins.

The synthetic fixture generates eight distributions per comparator, two weeks per location. Japan's expected reports and shape and the US PCR probabilities and concentration match direct replay of the fitted daily model. The configured scorer in #434 accepts both producer records and matches all 16 log masses within `1e-10` log units. The producer rejects altered fit pins and observation-bearing exposure files. The fixture supplies synthetic fit parameters, weather, demography, exposure and outcomes. [Configured scorer used for the handoff](https://github.com/will-s-hart/rsv-seasonality/pull/434/commits/f1c1482624cbab5266e5a8a40e29ff72d43bb70b)

From this branch, run the producer fixture on pinned Julia 1.12.6. To include the scorer in the fixture, pass the path to `scripts/pilot_evaluation_score.jl` in a separate checkout at `f1c1482`.

```sh
julia --startup-file=no --project=environments/pilot-profile \
    test/pilot_temporal_predictions.jl "$SCORER_CHECKOUT/scripts/pilot_evaluation_score.jl"
```

The scope ends at temporal distribution production and the synthetic scoring handoff. After the freeze tag, Will and Torkel select the published saved fit pins. Torkel runs each temporal producer from the released predictors and pins both distributions before Will releases evaluation counts. Same-country donor propagation has its own follow-up. [Production command](../scripts/README.md#produce-the-temporal-distributions) · [M4 approval](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Run: 2026-12-17 01:00
