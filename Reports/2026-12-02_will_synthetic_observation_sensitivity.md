# Synthetic sensitivity to reporting and generation intervals

2 December 2026 · Run starting commit `1c12d8c57f96e5c9898887b272c49446321777e8` · Branch parent `bc387919a43f329712d46a9e6cd3e530d26a4701`

The two-country script now profiles a 50% US negative-testing step, a separate Japan reporting step and shorter and longer generation intervals. Ignoring the observation steps degraded the fits in both seeds, with shared scale shifts below 1.5%. Fitting a 5.5-day interval instead of 7.5 days reduced the scale by 24–26%, and fitting 9.5 days increased it by 23–25%. These scenario results use synthetic panels with a fixed response shape. [Design, output and limitations](https://github.com/will-s-hart/rsv-seasonality/blob/f22ca4d35c6610e43ec751f2f83f4b1bac247912/notes/synthetic-two-country-renewal.md#observation-and-generation-interval-sensitivity).

The default full search and a second seed with the coarser search both completed on Julia 1.11.7. All 18 package test sets passed. The six existing quick-run CSVs matched the baseline byte for byte. The longer interval needed a larger lag cutoff to pass the normal delay-mass check. Will can carry the generation and observation sensitivities into recovery across more weather draws and the eventual Stage 3 model comparison. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#renewal-backbone-and-synthetic-two-country-check).

## 6 December refresh

The sampled reporting steps now have a separate entry point using the current common profile search. In Julia 1.11.2 the omitted Japan steps lost 107.92–128.06 log units and the omitted US steps lost 474.83–507.79 on identical sampled datasets. The largest change in shared scale was 0.0149. Julia 1.10.14 produced different draws. The two-seed replay uses the known generating reporting jumps and constructed responses. Kernel and score sensitivity has its own matched replay on main. [Sampled results](../notes/synthetic/synthetic-two-country-renewal.md#sampled-reporting-step-sensitivity) · [Paired kernel replay](https://github.com/will-s-hart/rsv-seasonality/pull/46)
