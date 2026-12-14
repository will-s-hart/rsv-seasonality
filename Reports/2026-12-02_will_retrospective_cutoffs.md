# Retrospective split for the Japan–US panel

2 December 2026 · PR base `02ec1219ec166511154ca1d0bf672f0cfcbf71e3`

Will proposed using complete local observation intervals for the primary retrospective comparison. Torkel confirmed the rule and specified that daily model trajectories should continue through excluded weeks. The method retains source-week labels for sensitivity and requires the entire contributor span for any derived row. A row with an unknown contributor span remains unassigned. [Issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34) · [Torkel’s answer](https://github.com/will-s-hart/rsv-seasonality/blob/9d1f0ee72555d30d1f68066be2527ba3a09bcf8d/Reports/2026-12-02_2_torkel_codex.md) · [Methodology](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs).

The full pinned surveillance replay covers 24,455 rows. The rule leaves 94 Japan prefecture-weeks and 40 US region–assay weeks unassigned. The Japan weeks cover 3,605 final reports and 6,132 designated paediatric sentinel site-weeks. The historical CDC and final Japan replays are recorded in the export note. [Merged audit](https://github.com/will-s-hart/rsv-seasonality/pull/41) · [Weekly export](../notes/audits/weekly-observations-2013-2019.md#final-nesid-cutoff-replay).

Will can apply the agreed assignments when assembling the first panel. Torkel can carry them into the daily weather and model joins. Geographic folds and the final analysis freeze still need a joint decision. Prospective evaluation still needs dated release evidence matched to the source bytes. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#initial-data-and-held-out-design).
