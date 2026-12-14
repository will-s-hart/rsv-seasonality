# Synthetic PCR readout sensitivity with matched weeks

6 December 2026 · Started from `98a01d385bd16d3ea00f832bb0e5bc41302b0ded`.

The generating binomial family chose the planted pair in 10 of 12 synthetic training comparisons, with the same training winners when the location reporting odds were refitted. Forcing beta-binomial concentration 350 selected `(0, -0.25)` in all 12 seeds under both calibration settings. All three compared readouts had the same coefficient sum. In seed `20261206`, the binomial training advantage for `(-0.25, 0)` fell from 2.47 to 2.20 log units with calibration. Its tuning deficit increased from 4.45 to 4.96 log units. [Design and scores](../notes/synthetic/synthetic-pcr-readout-sensitivity.md) · [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

An independent calculation matched all 288 fitted summaries and evaluated their scores from 18,720 weekly rows. Replacing selected tuning outcomes left all 24 training fits identical for that seed. The original pooling grid and fits for seed `20261206` reproduced byte for byte, and 21 Julia test sets and 135 Python fixtures passed. [Replay](../scripts/synthetic_pcr_readout_sensitivity.jl)

This is a synthetic slice with known hidden features and fixed opening states, intercepts and negative-test background. Torkel can use the full weak-direction grids to distinguish this slice from other directions. Will can check repeat recovery with refitted opening states and a justified reporting-family specification. [Pooling model](../notes/modelling-methodology.md#synthetic-comparison-of-shared-and-country-specific-neural-weights)
