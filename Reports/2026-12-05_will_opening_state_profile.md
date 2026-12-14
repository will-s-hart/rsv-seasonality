# Training-only fits of the synthetic opening state

5 December 2026 · Starting GitHub main `37ffe0d0890bb371b15539eda1ab0f0f59d62afe` · [Earlier fixed-state check](https://github.com/will-s-hart/rsv-seasonality/pull/62) · [Climate contrast issue](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The generic native opening selected climate scale 1.25, the upper search bound, in all six replicates. Fitting the native susceptible fraction and prehistory rate on complete 2013–2016 weeks recovered 0.9375–1.0, with generating scale 1.0. The fixed 182-day run-in produced a wider range of 0.8125–1.0625. The fitted native state's 2018–2019 log scores differed from the long-run reference by −0.028 to +0.002 per week when averaged by location across seeds. [Detailed comparison](../notes/synthetic/synthetic-two-country-renewal.md#fit-the-opening-state-on-training-weeks)

Julia 1.11.2 evaluated 9,288 candidate location trajectories on training weeks. Package and direct likelihood differences agreed, and a separate log-mass replay reproduced all 288 scores from 34,848 weekly rows to within 4.6 × 10⁻⁶. It also checked every training profile's selected grid point and confirmed that observation counts and conditioning denominators match across comparisons.

The synthetic trajectories used known transmission intercepts, observation parameters and weather. The comparison supports testing fitted initial states for native starts. Will can profile the intercept and observation sensitivities next. The requirement for earlier empirical weather remains a joint decision after those checks and continuous weather support. [Working plan](../notes/analysis-plan.md)
