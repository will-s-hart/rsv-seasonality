# Synthetic PCR dispersion and climate-scale calibration

5 December 2026 · Built from main `2898369fc417e960492edd96ebab1b1d28b9ead0`.

When the PCR observations were generated with beta-binomial variation, the nominal 95% likelihood-ratio check included the planted climate scale in 58 of 60 beta-binomial fits and 38 of 60 binomial fits. Under binomial generation, the fitted binomial included the truth 59 times. Forcing beta-binomial concentration 350 reduced that to zero and shifted the median scale to 0.9075 around the planted 1.0. The expected log score under that misspecification also peaked near 0.91. The 416 complete training weeks, fixed test totals, synthetic weather and nuisance settings were shared across comparisons. [Full design and checks](../notes/synthetic/synthetic-pcr-dispersion-slices.md)

Julia 1.11.2 ran 120 datasets. The independent replay covered 240 fits, 49,920 sampled counts and all 201 climate grid points, matching the selected scales and inclusion decisions. Both mismatched-law findings use a fixed dispersion and known nuisance parameters. Will can refit candidate dispersion around the training renewal means before using it in empirical profiles. [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)
