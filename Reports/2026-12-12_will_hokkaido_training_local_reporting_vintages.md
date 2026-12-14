# Hokkaido’s archived health-centre reporting during training

12 December 2026 · Starting main `4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Hokkaido’s legacy surveillance site preserves separate weekly report counts and rates for seven health-centre areas in 21 archived tables captured between May 2013 and March 2016. The RSV count and rate cells, including the printed dashes, agree with the current Hokkaido area tables over **762 distinct area-weeks**. Nine other paediatric disease tables identify a unique site count for 758 of those weeks. The other four are in Esashi and have no positive control rate. The two source versions agree on all ten disease pairs across all 906 captured area-week rows, including 144 area-week keys seen in two captures. [Capture and current-source ledger](../data/hokkaido-local-weekly-vintage-sources.csv) · [CDX index](https://web.archive.org/cdx/search/cdx?url=www.iph.pref.hokkaido.jp%2Fkansen%2F%2A&from=2013&to=2016&output=json&filter=statuscode%3A200) · [Current prefectural series](https://www.iph.pref.hokkaido.jp/kansen/613/data.html)

| Health-centre area | Distinct captured weeks | Weeks with unique site count | Recovered site count | Sum of reported RSV counts |
| --- | ---: | ---: | ---: | ---: |
| Asahikawa City | 19 | 19 | 8 | 51 |
| Esashi | 113 | 109 | 2 | 37 |
| Municipal Hakodate | 146 | 146 | 7 | 566 |
| Kutchan | 124 | 124 | 3 | 180 |
| Kushiro | 165 | 165 | 7 | 1,444 |
| Oshima | 94 | 94 | 4 | 65 |
| Yakumo | 101 | 101 | 2 | 141 |

The [19 May 2013 Asahikawa City capture](https://web.archive.org/web/20130519045425id_/http://www.iph.pref.hokkaido.jp:80/kansen/asahikawa/weekunitdata2013.csv) gives eight reporting sites throughout W01–W19 and records 11 RSV reports at 1.38 per site in W11. The count and rate series agree with the present area table. All seven areas have archived rows for these first 19 weeks, assembled from different captured editions, and total 33 inferred sites each week. The separate current prefectural controls imply 143 sites each week, giving these areas about 23% of the prefectural site count over this span. Local site counts give a check on publication and reporting exposure. Patient catchments, ascertainment and redistribution of the prefectural weather weights still require separate evidence. [Prefectural site controls](../notes/audits/japan-regional-sentinel-denominators.md) · [Pilot observation scope](../notes/audits/japan-observation-comparability-2013-2019.md)

The 2013 W01 diagnosis interval crosses the retrospective opening. Of the 755 distinct area-weeks within complete training intervals, 751 have unique site counts. Captures establish coverage by their archive dates. Several are full-year files preserved in a later year. First serving dates and changes between unobserved editions remain open. The parent prefectural denominator and all-area counts in the historical pilot still come from the pinned national series. [Retrospective cutoff rule](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

## Reproduction

Use the source ledger to download the 21 exact archive CSVs and 40 current disease-year CSVs under their listed filenames. All archive bodies match their SHA-1 digests in the CDX index and all 61 source files match the recorded SHA-256 values. The archive dates record capture UTC. Retrieval was 12 December 2026. The replay reads both sections of each archive file and matches each area and week to the published full-year CSVs. It verifies the start and end dates of each complete native diagnosis interval and that it ended before or on the capture date in Japan. Site bounds use the nine non-RSV disease pairs and the published rate precision. The separate RSV pair tests compatibility with those bounds. Dashes remain missing pairs in the emitted CSV.

```sh
python3 -B scripts/check_hokkaido_local_weekly_vintages.py "$SOURCES" \
  > results/hokkaido-local-weekly-vintages.csv
```

Two replays produced the same SHA-256 `ee52b09340a37863f3b5eec869198e11f7841ed4f22c8cad3bc60704c8dc04e6`. An independent read of the two data layouts and exact-fraction enumeration of compatible site counts reproduced all 906 comparison rows. An altered archive CSV failed its SHA-256 check before producing output. All 265 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed. Will can use the verified local labels and dates to request joint weekly reporting-site and testing records, including the four ambiguous Esashi weeks, and extend the check beyond the seven recovered areas. The pilot’s coverage sensitivity still depends on the reporting and catchment evidence and the joint methods decision. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
