# Federal RSV figure revisions in the 2016–17 Ontario and Quebec winter

11 December 2026 · [Starting main `22e7bc4b6d3038052fcd9f17e03a7b376ab1f647`](https://github.com/will-s-hart/rsv-seasonality/commit/22e7bc4b6d3038052fcd9f17e03a7b376ab1f647) · [Canadian comparator qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The federal issue for 31 December 2016 assigns **227 Quebec RSV detections in 1,750 tests to the week ending 24 December** in the RSV figure’s text-equivalent table. That pair matches the same-week INSPQ province total and corroborates the 53 detections and 475 tests already isolated in the federal cumulative replay. The 7 January issue changes the 24 December pair again, to 231 detections in 1,808 tests. Keep the original Table 1 pair with the matched federal comparison and the figure editions with the separate reporting-vintage sensitivity. [Federal 31 December issue, RSV figure](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-52-ending-december-31-2016.html#f2) · [INSPQ 24 December, page 1](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2016-51.pdf#page=1) · [Cumulative replay](2026-12-10_will_quebec_2016_17_group_assays.md#the-24-december-difference)

## The 24 December observation

| Federal issue containing the 24 December observation | Quebec detections / tests | Quebec printed positivity | Ontario detections / tests | Canada detections / tests |
| --- | ---: | ---: | ---: | ---: |
| [24 December 2016](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-51-ending-december-24-2016.html#f2) | 174 / 1,275 | 13.65% | 355 / 2,516 | 1,011 / 6,521 |
| [31 December 2016](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-52-ending-december-31-2016.html#f2) | 227 / 1,750 | 12.97% | 355 / 2,516 | 1,120 / 7,329 |
| [7 January 2017](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-1-ending-january-7-2017.html#f2) | 231 / 1,808 | 12.78% | 356 / 2,516 | 1,125 / 7,386 |
| [4 March 2017](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-09-ending-march-4-2017.html#f2) | Unresolved / 1,809 | 12.78% | 356 / 2,516 | 1,125 / 7,386 |
| [8 April 2017](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-14-ending-april-8-2017.html#f2) | 231 / 1,808 | 12.78% | 356 / 2,516 | 1,125 / 7,386 |

The six regions sum to the national pair in the 24 December, 31 December and 7 January figures. The 31 December figure also assigns an extra 56 detections and 333 tests to the Prairies for that date. The national 7 January figure pair matches the separately published seasonal row. The five editions from 4 March through 1 April print 1,809 Quebec tests at 12.78%. No integer detection count is compatible with that percentage under two-decimal rounding, and the six region denominators exceed the national figure by one test. The 8 April edition returns to 1,808 with the same percentage. The five checked French text equivalents agree with their English counterparts for all seven geographic rows on 24 December. [National seasonal extraction](../data/pilots/canada-rvdss-national/counts.csv) · [March French issue](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2016-2017/detection-isolement-virus-voies-respiratoires-semaine-09-terminant-4-mars-2017.html#f2) · [April French issue](https://www.canada.ca/fr/sante-publique/services/surveillance/detection-virus-voies-respiratoires-canada/2016-2017/detection-isolement-virus-voies-respiratoires-semaine-14-terminant-8-avril-2017.html#f2)

The INSPQ PDF capture dated 26 December 2018 matches the official 24 December issue byte for byte. The provider’s province total is unchanged between these downloads. The separate [fine-region check in PR #271](https://github.com/will-s-hart/rsv-seasonality/pull/271) records the infeasible Saguenay–Lac-Saint-Jean row. The provincial figure gives no corrected regional row or assay breakdown. [Archived INSPQ PDF](https://web.archive.org/web/20181226132434id_/https://www.inspq.qc.ca/sites/default/files/documents/influenza/20162017/2016-51.pdf) · [INSPQ PDF pin](../data/canada-rvdss-quebec-2016-17-assay-sources.csv)

## Comparison on the same 29 native Saturdays

The source check spans the 29 issues from 8 October 2016 through 22 April 2017. Each repeats earlier report weeks in its figure. On the unchanged native calendar, the last checked figure has different pairs on 26 Ontario and 12 Quebec dates compared with each date’s original Table 1. The figure supplies a unique integer reconstruction on all 58 province-weeks in that last edition. Superseded editions are kept in the receipt. [Federal 22 April issue, RSV figure](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-16-ending-april-22-2017.html#f2)

| Province and original period | Weeks with a changed pair | Original detections / tests | 22 April figure detections / tests |
| --- | ---: | ---: | ---: |
| Ontario training, 13 weeks | 12 | 1,429 / 17,597 | 1,498 / 19,066 |
| Ontario tuning, 16 weeks | 14 | 4,061 / 35,663 | 4,204 / 37,010 |
| Quebec training, 13 weeks | 6 | 1,012 / 13,323 | 1,085 / 14,068 |
| Quebec tuning, 16 weeks | 6 | 5,762 / 41,854 | 5,771 / 41,998 |

For a descriptive sensitivity over this single 29-week winter, pool tests and detections over each centered three-week window and compare the rates. With original pairs, Ontario’s highest pooled rate is 14.28% centered on 24 December. With the 22 April figure pairs, its highest is 14.45% centered on 11 February, seven weeks later. The original February window gives 14.08% and the later figure’s December window gives 13.97%. Quebec’s peak stays centered on 28 January, at 18.54% and 18.48%, respectively. These figure substitutions include revisions from after the training cutoff. This sensitivity leaves the existing multi-winter comparison on the original paired calendar. [Existing matched-cohort timing check](2026-12-09_will_canada_matched_cohort_timing.md)

Will can ask PHAC for the dated inputs behind the 24 December Quebec updates, the March denominator discrepancy and the two Ontario peak windows, with submitting laboratory, assay, care setting, specimen and report week, and revision issue. LSPQ can confirm the Saguenay–Lac-Saint-Jean correction and any matching revision to the Nord-Est group. Torkel’s reporting-geography assessment still needs the dated facility and referral margins. [Qualification tracker #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Stage the 29 English HTML URLs for 8 October 2016 to 22 April 2017 under their filenames in the [early federal source ledger](../data/pilots/canada-rvdss-early/sources.csv). Each is an official PHAC release available under the [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada). The [figure ledger](../data/canada-rvdss-2016-17-figure-sources.csv) records the newly checked full-page and Figure 2 table digests. The replay verifies both the earlier Table 1 digest and the new figure table digest, allowing changes to page HTML outside those tables. It maps the figure’s week number to the native Saturday and preserves the printed date. Eight March and April figures print 9 October for week 40 alongside the original report code for Saturday 8 October.

```sh
python3 -B scripts/audit_canada_rvdss_2016_17_figure_vintages.py "$PHAC_HTML" \
  > results/canada-rvdss-2016-17-figure-vintages.csv
```

Each two-decimal percentage is read as a rounding interval of 0.005 percentage points on either side. An integer numerator compatible with the displayed denominator gives a point only when the interval contains exactly one candidate. Of 3,045 figure rows, 3,007 have one compatible integer, 22 have a range and 16 have none. Those 16 retain the source values and blank bounds. The receipt’s 203 same-issue comparisons give 197 compatible Table 1 pairs, including all Ontario and Quebec rows. The six other pairs differ in denominator or compatible numerator. Canada’s 8 October case uses 2,597 tests in the figure, which matches the six region rows alongside 2,753 in the published national Table 1. [Earlier national subtotal check](../notes/audits/canada-rvdss-early-regions.md#geography-and-reconciliation)

The receipt SHA-256 is `65e1ce3685a54022d10b2caf8a1efa09bf94b87e91ad3ec6aec8cef0f88e8830`. Two replays matched byte for byte. A standard-library HTML parser and integer enumeration independently verified all 3,045 rows against the figure and the pinned original count CSV. SQLite independently reproduced the provincial totals and exact peak dates. The French figure checks use the language links in the five English source pages listed in the 24 December table. The French full-page SHA-256 digests in that order are listed below.

- 2016-12-24 · `f61d7d2bb66a2058ce65d513de556813b06035bfd1fdbd7aa446c1dd4a8704cb`
- 2016-12-31 · `f8110b872ec6756f0eb4bc53b36ec4948006071b93c26449697dfa3ef119134a`
- 2017-01-07 · `fb917344eeabafc8286c37d341e50367288234279e1ef4d5b0e6c079f063298c`
- 2017-03-04 · `d47cb5edd5e6c01218050aba450ec0052dda2f963127cf85c138f36304c44572`
- 2017-04-08 · `de17771ddf127e506bd8791053a9afef03ee23b35acc8e4f15190dfe956769ab`

A changed Figure 2 table failed its pin before output. A changed HTML header with both pinned tables intact gave an identical receipt. Julia 1.11.2 project setup and all 265 Python fixtures passed.
