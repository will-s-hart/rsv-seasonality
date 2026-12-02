# Synthetic sensitivity to reporting and generation intervals

2 December 2026 · Run starting commit `1c12d8c57f96e5c9898887b272c49446321777e8` · Branch parent `bc387919a43f329712d46a9e6cd3e530d26a4701`

The two-country script now profiles a 50% US negative-testing step, a separate Japan reporting step and shorter and longer generation intervals. Ignoring the observation steps degraded the fits in both seeds, with shared scale shifts below 1.5%. Fitting a 5.5-day interval instead of 7.5 days reduced the scale by 24–26%, and fitting 9.5 days increased it by 23–25%. These scenario results use synthetic panels with a fixed response shape. [Design, output and limitations](../notes/synthetic-two-country-renewal.md#observation-and-generation-interval-sensitivity).

The default full search and a second seed with the coarser search both completed on Julia 1.11.7. All 18 package test sets passed. The six existing quick-run CSVs matched the baseline byte for byte. The longer interval needed a larger lag cutoff to pass the normal delay-mass check. Will can carry the generation and observation sensitivities into recovery across more weather draws and the eventual Stage 3 model comparison. [Analysis plan](../notes/analysis-plan.md#renewal-backbone-and-synthetic-two-country-check).
