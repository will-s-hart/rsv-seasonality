# Native-week PCR test changes between the December 2019 and March 2020 CDC dashboards

14 December 2026 · [Starting main `49803ce1b80c06944b93a97248f5c1a8c5707631`](https://github.com/will-s-hart/rsv-seasonality/commit/49803ce1b80c06944b93a97248f5c1a8c5707631) · [Reporting and cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The archived CDC PCR dashboards require test-count changes on at least **4 of 39 common native weeks in HHS Region 1 and 8 of 39 in Region 5** between the December 2019 and March 2020 editions. Allowing every integer weekly count sequence compatible with each chart’s 50 interior labels still forces at least one change by 9 November in Region 1 and 12 October in Region 5. Those dates precede the last December label by four and eight weeks, respectively. [December and March capture times and literal labels](2026-12-09_will_nrevss_pcr_graph_labels.md)

| Region | Common native test weeks | Minimum differences between chart editions | At least one difference by |
| --- | --- | ---: | --- |
| HHS Region 1 | 16 March–7 December 2019 | 4 of 39 | 9 November 2019 |
| HHS Region 5 | 16 March–7 December 2019 | 8 of 39 | 12 October 2019 |

## Right-edge sensitivity

All nine later precise CDC tables independently match the arithmetic mean of the last two native test counts at their right edge. Applying that same two-week rule to both charts preserves the chart-to-chart minima and prefix dates. It narrows the compatible Region 5 count for 7 December from 1,925–6,132 to **1,925–4,696** in the December chart. On the same date the March interval narrows from 4,779–8,986 to **4,779–7,598**. These conditional ranges force an increase of at least 83 tests. The later sources give 6,138 in the public-use export and 6,403 in the reconstructed August table. The contemporaneous contributors and exact dashboard endpoint rule remain for CDC to verify. [Precise table controls](2026-12-11_will_nrevss_precise_dashboard_weekly_pairs.md) · [Interior-only count bounds](2026-12-11_will_nrevss_pcr_weekly_count_bounds.md)

| Region | Minimum December differences from public-use export, interior only → two-week edge | Minimum December differences from August dashboard, interior only → two-week edge |
| --- | ---: | ---: |
| HHS Region 1 | 42 → 42 of 52 | 4 → 4 of 18 |
| HHS Region 5 | 49 → 51 of 52 | 16 → 17 of 18 |

## Reproduction and verification

Save the four December and March SVG responses and their headers under the timestamp and region names in the graph recipe. The March responses used gzip transfer encoding. Decode before checking the SVG body digests. Use the nine precise numeric tables and the ordered CDC public-use export from the existing recipes. The replay verifies body hashes, dates, all nine precise-table right-edge controls, and the source export pin. [SVG and header recipe](../notes/audits/surveillance-audit-2013-2019.md#literal-weekly-labels-from-archived-pcr-graphics) · [Precise table recipe](2026-12-11_will_nrevss_precise_dashboard_weekly_pairs.md#reconstruction-and-verification) · [Ordered CDC public-use export](https://data.cdc.gov/resource/52kb-ccu2.csv?$limit=20000&$order=:id)

```sh
python3 -B scripts/audit_nrevss_pcr_dashboard_vintage_overlap.py \
  "$ARCHIVED_GRAPHS" "$ARCHIVED_TABLES" "$PINNED_NREVSS_CSV" > "$OVERLAP_RECEIPT"
sha256sum "$OVERLAP_RECEIPT"
```

A rounded interior test label determines an integer sum of three consecutive native weeks. Successive sums give the change three weeks apart. Each weekly sequence is its vector of minima plus three offsets with a fixed sum. Match weeks only on common Saturday endings. All matching weeks in one repeating third-week phase require the same offset difference between charts. The replay tests the match choices for each phase and checks whether both sums of offsets can be satisfied. When the final label is treated as a two-week mean, that sum fixes the offset for the phase absent from the final two weeks. [Audit script](../scripts/audit_nrevss_pcr_dashboard_vintage_overlap.py)

The JSON receipt SHA-256 is `24dbbd7917f04a9f77842f3a6da383bfb889c27da1ab0a7752660bef314d48b3`. An independent XML reader and integer program with a separate variable for each raw weekly count reproduced all 12 minimum difference counts, first forced-change dates and the 24 last-common-week intervals. For each prefix it found a feasible integer series pair through the previous week and proved that matching through the next week was infeasible. The nine precise-table reconstructions reproduced the existing receipt `8bbfbb458aeff83abb410ba52206dca73333414b9e0cf925d04c28af82b73916`. Exhaustive enumeration of 400 small synthetic chart pairs also matched the phase calculation. All 347 Python fixtures and Julia 1.11.2 package setup passed. A changed March SVG failed its source digest before the replay wrote a receipt. The endpoint sensitivity and both chart comparisons concern aggregate tests and leave the original weekly detections and tests, contributor eligibility and first-release and correction times unresolved.

Will can request the original March and December test and detection pairs for the 39 common weeks, including Region 5’s October change window and 7 December. Will and Torkel can compare the original outcome-release dates with dated predictor origins when those records are available. The primary retrospective comparison retains the agreed final-vintage panel. [Reporting and cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
