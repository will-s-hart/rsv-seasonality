# Verified daily demography from the bundled pilot inputs

3 December 2026 · Starting main `ae194434acb72358f1d0ff839aaa3ff360dac635`

The four checksum-pinned demographic extracts produced verified daily births and populations for Hokkaido, Okinawa and US HHS Regions 1 and 5 in both population extrapolation modes. A separate calculation checked all 32,372 output rows, monthly allocations, and eight input and output checksum sidecars. Julia 1.11.2 setup and all 18 Julia test sets passed. The US build uses the freshly reconciled D66 release introduced in [#57](https://github.com/will-s-hart/rsv-seasonality/pull/57), which supplies the monthly inputs unavailable in the earlier [population-only check](https://github.com/will-s-hart/rsv-seasonality/pull/54). [Results and reproduction](../notes/audits/daily-demography-committed-pilot.md)

At the first source-week start, population extrapolation changes the inputs by less than 0.43% across these four locations. With the illustrative December 2008 start, 37.24–38.93% of allocated births come from repeated 2013 monthly counts. Will and Torkel can use this comparison when choosing the empirical simulation start and the demographic sensitivity runs. Full weather coverage and the final simulation start and lag remain open. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#annual-demographics)
