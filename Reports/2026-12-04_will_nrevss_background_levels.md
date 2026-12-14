# US PCR-negative test volume with a changing annual level

4 December 2026. Started from GitHub main `a2fa6cda5219b3599025b84e487aa7910e2c407f`.

For historical PCR in HHS Regions 1 and 5, a forecast from the latest training-year level with half-damped drift had lower weekly volume errors in 2018–2019 than the original annual-wave and log-linear forecasts. The 2017 tuning score selected half damping on all three supports. Observed negative-test totals were 1.47 and 1.67 times predicted in Region 1, and 1.12 and 1.10 times predicted in Region 5. Full recent drift lowered error in Region 1 and raised it in Region 5. [Methods, complete results and reproduction](../notes/audits/nrevss-background-testing-2013-2019.md#forecasts-from-recent-testing-levels-in-hhs-regions-1-and-5)

The SHA-pinned CDC archive, independent replay of all 90 rows, held-out data perturbation, byte-identical previous command, 135 Python fixtures and Julia setup passed. This is a forecast of the reported testing stream. Will can carry the recent-level alternatives into the positivity sensitivity, then compare the fitted climate response across background assumptions. Stable-contributor, eligibility and repeat-testing evidence remain open.
