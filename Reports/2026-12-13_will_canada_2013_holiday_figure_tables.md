# Exact federal RSV figure pairs across the December 2013 holiday

13 December 2026 · [Starting main `d1b42c463b638f1ee744086ce4c491cc15a998d7`](https://github.com/will-s-hart/rsv-seasonality/commit/d1b42c463b638f1ee744086ce4c491cc15a998d7) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The 28 December, 4 January and 11 January issues of PHAC Figure 2 are preserved as bilingual numerical tables. The 4 January figure revises Quebec’s 21 December pair from 58 detections in 613 tests to 98 in 777 and adds 127 detections in 967 tests on 28 December. The original INSPQ figures for those two weeks are 58/613 and 127/967. Both revised federal pairs persist on 11 January. The first federal issue for 21 December remains unavailable, and the original 28 December Table 1 records Quebec at 0/0. Keep both original federal statuses in the matched comparison. [Figure 2 source ledger](../data/canada-rvdss-2013-holiday-figure-sources.csv) · [Original federal and INSPQ check](2026-12-11_will_canada_rvdss_2013_holiday.md)

| Native week and area | 28 December figure | 4 January figure | 11 January figure |
| --- | ---: | ---: | ---: |
| 21 December, Canada | 263 / 3,467 | 306 / 3,624 | 306 / 3,624 |
| 21 December, Quebec | 58 / 613 | 98 / 777 | 98 / 777 |
| 21 December, Ontario | 127 / 1,411 | 127 / 1,411 | 127 / 1,411 |
| 28 December, Canada | 169 / 3,104 | 363 / 4,232 | 363 / 4,272 |
| 28 December, Quebec | 0 / 0 | 127 / 967 | 127 / 967 |
| 28 December, Ontario | 109 / 1,392 | 147 / 1,522 | 147 / 1,522 |

Each pair gives detections / tests. Figure 2 prints exact test counts and positivity to two decimal places. Each positive test denominator has one compatible integer detection count. The recovered Ontario row prints 9.00% on 21 December. The earlier vector estimate was 9.02%, and the provincial PHO bulletin gives 10.3%. The national 11 January figure pairs for both holiday weeks match the separate committed seasonal workbook extraction. [Earlier vector check](2026-12-11_will_canada_rvdss_2013_holiday.md#the-21-december-federal-graph) · [National extraction](../data/pilots/canada-rvdss-national/counts.csv)

In the 4 January edition, Quebec’s cumulative increase beyond that edition’s current week is 167/1,131. The figure dates the 127/967 restoration to 28 December and the additional 40/164 revision to 21 December. In the separately parsed Table 2 contributor margins, Montréal–Laval is the only group whose net increase exceeds its own 28 December INSPQ pair, by precisely 40/164. Figure 2 supplies province totals. The group attribution comes from the cumulative margins, and the individual facility submissions and specimen weeks remain unverified. The figure’s 21 December national revision of +43 detections and +157 tests combines Quebec’s +40/+164 and British Columbia’s +3/−7. [Cumulative group controls](2026-12-11_will_canada_rvdss_2013_holiday.md#quebec-cumulative-check)

On the 29-week provincial and US PCR comparison calendar, using the 11 January Figure 2 pairs for both Ontario and Quebec on just the two holiday dates expands common support from 27 to 29 weeks and complete three-week centres from 23 to 27. All pooled maxima stay on their original dates. Ontario and Quebec peak on 1 March 2014, HHS Region 1 on 8 February and HHS Region 5 on 22 February. The 83-week comparison that also requires fixed cohorts retains its original dates. Will can request the missing federal Table 1 and the dated PHO and Montréal–Laval facility inputs. Torkel can assess weather comparability once the referral and residence evidence supports a reporting footprint. [Original training-winter comparison](2026-12-07_will_canada_training_winter_peaks.md) · [Matched cohorts](2026-12-09_will_canada_matched_cohort_timing.md)

## Reproduction

Save each of the six captures under its ledger filename from either the Internet Archive or Library and Archives Canada replay URL. The two services returned identical bytes for each capture. Their capture timestamps refer to July 2014 and their issue headings give the dates of the underlying editions. Stage the 14 and 28 December and 4 and 11 January PDFs from the [early federal ledger](../data/pilots/canada-rvdss-early/sources.csv) and the 14, 21 and 28 December and 4 January PDFs from the [INSPQ ledger](../data/canada-rvdss-quebec-2013-14-sources.csv).

```sh
python3 -B scripts/audit_canada_rvdss_2013_holiday_figures.py "$FIGURES" "$PHAC_PDFS" "$INSPQ_PDFS" \
  > results/canada-rvdss-2013-holiday-figure-tables.csv
python3 -B scripts/audit_canada_rvdss_2013_holiday_figures.py "$FIGURES" "$PHAC_PDFS" "$INSPQ_PDFS" \
  --timing "$PILOT_WEEKLY" > results/canada-rvdss-2013-holiday-figure-timing.csv
```

The 342-row figure receipt reproduces SHA-256 `02dd591067c154f7071a4b597bc3929d08d950553f9af30b9b2cc3598baf1f99`. The eight-row timing receipt reproduces `f725fbacf11a83d2d53c37d589f60da9335dc9ef8c5f94c0e5b8c8e1bebb4270` using the staged weekly panel with SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. The figure dates, bilingual rows, all 18 matching same-issue Table 1 pairs and all 18 matching Table 2 sums passed. A separate standard-library HTML parse and integer enumeration reproduced every figure pair. An independent calendar join and exact fractions reproduced all eight timing rows. Both receipts repeated byte for byte. Changed archive and original PDF bytes failed before output. The prior 48-row December audit reproduced its published digest. All 341 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed.
