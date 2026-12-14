# Japan’s public bulletin dates at the pilot boundaries

10 December 2026 · Starting GitHub main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1`

Japan’s two last diagnosis weeks before the pilot opened on 31 December 2012 had both ended by that date. Their national rapid tables carry posting notices dated 8 and 11 January 2013. The corresponding printed bulletins were issued 11 and 18 January. The final 2012 workbooks supply paired prefectural counts and paediatric site counts for a possible retrospective run-in. The publication dates constrain any use of those observations as information available at the opening. [2012 rapid index](https://id-info.jihs.go.jp/niid/ja/idwr/rapid/2012.html) · [2012 bulletin index](https://id-info.jihs.go.jp/niid/ja/idwr-dl/2012.html) · [Final annual table index](https://id-info.jihs.go.jp/niid/ja/allarticles/surveillance/4307-syulist2012.html)

## Dated weekly counterparts

Each date below is local to the publisher. The rapid HTML gives the posting date and links the matching CSV, whose header gives the compilation date. The separate bulletin archive index and the original PDF colophon give the bulletin issue date. The eight weekly tables match in all 384 national and prefectural RSV counts and all accompanying paediatric control pairs. The 2019 editions also match in all 96 published RSV rates. The 2012 W49 PDF prints a trailing period in one Okinawa gastroenteritis count, which reads numerically as 152 in both formats. [Exact documents and digests](../data/japan-idwr-boundary-bulletin-sources.csv)

| Diagnosis week | Diagnosis dates | Rapid CSV compilation | Rapid posting notice | Bulletin issue |
| --- | --- | --- | --- | --- |
| 2012 W49 | 3–9 December 2012 | 12 December | 18 December | 21 December |
| 2012 W50 | 10–16 December 2012 | 19 December | 25 December | 28 December |
| 2012 W51 | 17–23 December 2012 | 26 December | 8 January 2013 | 11 January 2013 |
| 2012 W52 | 24–30 December 2012 | 8 January 2013 | 11 January 2013 | 18 January 2013 |
| 2013 W01 | 31 December 2012–6 January 2013 | 10 January 2013 | 15 January 2013 | 25 January 2013 |
| 2013 W02 | 7–13 January 2013 | 16 January 2013 | 22 January 2013 | 25 January 2013 |
| 2019 W51 | 16–22 December 2019 | 25 December | 7 January 2020 | 10 January 2020 |
| 2019 W52 | 23–29 December 2019 | 8 January 2020 | 15 January 2020 | 20 January 2020 |

The combined January 2013 bulletin contains separate W01 and W02 tables with the same diagnosis dates as the rapid files. The 31 December opening date falls on W01’s first diagnosis day. Among the four pre-opening weeks checked, the official rapid and bulletin dates place W49 and W50 before the opening and W51–W52 after it. In 2019 both closing weeks fit entirely inside the retrospective holdout, with each national edition dated after 31 December. The December compilation date for W51 does not establish a December public release. [2013 joint issue](https://id-info.jihs.go.jp/surveillance/idwr/idwr/2013/idwr2013-01-02.pdf) · [2019 W51 rapid notice](https://id-info.jihs.go.jp/niid/ja/data/9272-idwr-sokuho-data-j-1951.html) · [2019 W52 rapid notice](https://id-info.jihs.go.jp/niid/ja/data/9289-idwr-sokuho-data-j-1952.html) · [2019 bulletin index](https://id-info.jihs.go.jp/surveillance/idwr/idwr/2019/index.html)

## Counts and reporting exposure

The rapid and bulletin editions use the same count and rate pairs for nine other paediatric conditions. These pairs identify a unique reporting denominator for both pilot prefectures on all eight selected weeks. The final workbook gives the same site counts on seven, with Hokkaido 2013 W02 increasing from 142 to 143 alongside an increase from 141 to 150 RSV reports. The 2012 W52 pair is 320 reports on 143 sites in Hokkaido and 12 on 34 in Okinawa in the rapid, bulletin and final editions. In both late 2019 weeks the rapid, bulletin and final counts and site denominators agree in the two pilot prefectures. National counts increase from 1,702 to 1,707 in 2019 W51 and from 1,766 to 1,772 in W52 from the rapid version to final. [Weekly and annual source pins](../data/japan-idwr-boundary-bulletin-sources.csv) · [Site reconstruction](../notes/audits/japan-regional-sentinel-denominators.md#reconstruction-and-comparison)

The 2012 final workbook has 52 consecutive Monday–Sunday weeks. All 2,496 national and prefectural week pairs have nonnegative RSV counts and positive site counts, with national rows equal to the sums across the 47 prefectures. The 98,010 national notifications sum to the annual counts in both the weekly and age workbooks. The foreword dates the final compilation’s reporting cutoff to 9 November 2013. That edition can supply a retrospective observation history if an earlier start is agreed and the matching weather, demography, and other locations are verified. [2012 final foreword](https://id-info.jihs.go.jp/niid/ja/allarticles/surveillance/4306-foward2012.html) · [Current opening design](../notes/modelling-methodology.md#first-pilot-inputs)

## Replay and open decisions

The checker verifies a 30-file source ledger and the four baseline final workbook pins for 2013 and 2019. It verifies the eight diagnosis periods in the rapid page, CSV, bulletin cover and annual keys. Poppler reads the weekly tables and publication colophons. A separate PyMuPDF read reproduces the 384 RSV rows and all seven colophons, and exact fractions reproduce the twelve pilot site denominators in the pre-2018 rapid files. Two runs emitted identical JSON at SHA-256 `e44190efa15ce43dada428d80a175819fd1d87f305a615f1d5e5224101e6032b`. An altered posting page failed verification before emitting output. All 223 Python fixtures, the Julia 1.11.2 setup check and Git whitespace checks passed. [Replay command source](../scripts/check_japan_boundary_bulletins.py) · [Original source ledger](../data/japan-idwr-boundary-bulletin-sources.csv)

Download the ledger’s files under their listed names. Use the existing annual filenames for the pinned 2013 and 2019 case and site files. The command requires Python with lxml, xlrd and openpyxl, and Poppler’s `pdftotext`. [Pinned final workbook retrieval](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python -B scripts/check_japan_boundary_bulletins.py "$BOUNDARY_SOURCES" "$FINAL_WORKBOOKS" \
  > results/japan-boundary-bulletins.json
```

Will can use the exact publication references to request dated copies of the first national versions, intervening corrections and any earlier prefectural issues. The matching current copies establish that the dated bulletins and the preserved rapid tables carry the same selected fields. First-posted bytes, within-day timing and earlier alternate releases remain open. Will and Torkel can use these dates when specifying an as-of lag and contemporaneous predictor policy. The retrospective panel continues to use its pinned 2013–2019 sources. [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
