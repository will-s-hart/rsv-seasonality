# Donor and target exposure on the same training weeks

7 December 2026 · Starting main `59e9d6acd5c9055e647a8b87f516e48eb07c5e69` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The [proposed donor rule](../notes/modelling-methodology.md#proposed-target-transmission-intercept-and-opening-state) pairs Hokkaido with Okinawa and HHS Region 1 with Region 5 for single-location holdouts. All 207 complete Japan training weeks and all 208 complete US training weeks have positive exposure on both sides of their pair. The weekly Okinawa-to-Hokkaido site-count ratio ranges from 0.231 to 0.239. The Region 5-to-Region 1 test-count ratio ranges from 2.276 to 349.

| Pair ratio | Training window | Positive-exposure pairs | Pooled target / donor exposure | Median weekly target / donor exposure |
| --- | --- | ---: | ---: | ---: |
| Okinawa / Hokkaido sites | 2013–2016 | 207 | 0.238 | 0.238 |
| Region 5 / Region 1 PCR tests | 2013 | 52 | 10.112 | 16.632 |
| Region 5 / Region 1 PCR tests | 2014 | 52 | 5.148 | 4.584 |
| Region 5 / Region 1 PCR tests | 2015 | 52 | 5.569 | 5.216 |
| Region 5 / Region 1 PCR tests | 2016 | 52 | 7.078 | 6.833 |
| Region 5 / Region 1 PCR tests | 2013–2016 | 208 | 6.460 | 6.415 |

| PCR minimum on both sides | Paired weeks | Weeks only Region 5 meets minimum | Paired Region 1 tests | Paired Region 5 tests | Median weekly Region 5 / Region 1 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 test | 208 | 0 | 53,365 | 344,733 | 6.415 |
| 25 tests | 191 | 17 | 53,225 | 336,099 | 6.236 |
| 100 tests | 172 | 36 | 51,774 | 316,585 | 6.061 |

The 100-test cutoff removes 30 pairs in 2013, four in 2014 and two in 2016. Restricting both locations to common support drops 1,591 Region 1 tests (3.0%) and 28,148 Region 5 tests (8.2%), even though every removed Region 5 week meets the cutoff. The retained weekly ratios span 2.276–15.744. The choice of pair calendar can therefore change the exposure represented in both regions. [Existing screen definitions and date support](../notes/audits/weekly-reporting-qa-2013-2019.md#pcr-screen-support-in-the-two-us-pilot-regions)

The replay verifies the staged weekly SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` and the native calendar. It compares complete 2013–2016 intervals using both endpoints. Annual rows use the week-start year. Each pooled ratio divides the target total by the donor total over the selected pairs. The receipt includes both donor directions, screen membership counts, unmatched intervals, and weekly ratio ranges. Source flags depend in part on detections and stay outside this exposure-only comparison.

```sh
python3 -B scripts/audit_pilot_donor_exposure.py "$PILOT_BUNDLE" > results/pilot-donor-exposure.json
```

An independent SQLite replay matched all 40 direction, window and screen summaries. Replacing outcomes, flags, coverage fields and every denominator outside training left the summaries identical, with a new digest recording the altered input. The original receipt reproduced at SHA-256 `2423c8caffb04ce254fda53cc77ebcdd25542116d96dcb8eded3d12e16bc11d3`. All 183 Python fixtures, Julia 1.11.2 setup and the whitespace check passed.

The site counts describe designated networks. Estimating the share of infections reported requires evidence on weekly RSV testing, participation and catchment. PCR totals condition the positivity score. Its negative-test background and the infection-to-observation multiplier require separate assumptions. Cross-country transfer needs target-specific observation rules because the streams use different exposure units and native calendars. Will can use the paired dates when comparing observation assumptions and keep the reporting scale, dispersion and PCR background open for the joint freeze. [Blind observation inputs](../notes/modelling-methodology.md#observation-inputs-for-blind-transfer)
