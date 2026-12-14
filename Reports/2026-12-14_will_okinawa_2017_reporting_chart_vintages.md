# Okinawa’s RSV reporting charts at the 2017 cutoff

14 December 2026 · [Starting main `ea6a874a85271cdaefcdc0f9f5a11e7e2f747dd3`](https://github.com/will-s-hart/rsv-seasonality/commit/ea6a874a85271cdaefcdc0f9f5a11e7e2f747dd3) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Okinawa’s archived surveillance index records that the prefecture compiled its 2017 W52 bulletin on **6 January 2018**, six days before the national rapid notice. The preserved end-of-year prefectural and national charts show different vintages. The 52 Okinawa rates agree with the final workbooks and prefectural yearbook. The 52 national rates agree with the paired rapid counts and reconstructed exposures, with 11 rates differing from final. Both preserved charts contain W52 and have January 2018 PDF metadata. [Okinawa January index capture](https://web.archive.org/web/20180119174350id_/http://www.pref.okinawa.jp:80/site/hoken/eiken/kikaku/kansenjouhou/home.html) · [National W52 notice](https://id-info.jihs.go.jp/niid/ja/data/7755-idwr-sokuho-data-j-1752.html)

## Release records

On 12 December 2017 Japan time, the captured Okinawa index displayed diagnosis week W48, 27 November–3 December. It records the prefectural W48 compilation on 6 December and links `syuuho2948.pdf`, `syuuho2948.zip` and the two 2017 annual charts. The same-week national rapid notice is dated 12 December. The January capture carries the W52 notice as a past update and displays 2018 W02. The listed dates establish the chronology of the index notices. First delivery of the W48 and W52 weekly attachments remains unverified in the checked routes. [Okinawa December index capture](https://web.archive.org/web/20171211235343id_/http://www.pref.okinawa.jp:80/site/hoken/eiken/kikaku/kansenjouhou/home.html) · [National W48 notice](https://id-info.jihs.go.jp/niid/ja/data/7709-idwr-sokuho-data-j-1748.html)

The national PDF `grafitiran2017zen.pdf` records creation on 6 January at 12:37:05 JST. The prefectural `grafitiran2017oki.pdf` records creation on 10 January at 11:55:31 JST. Both preserved payloads were served to the archive on 16 April 2020 and carry a 9 April 2020 origin modification date. The December index identifies the chart routes in use by the cutoff, while the preserved files document the later W52 editions. The first public serving times of the January chart bytes and the chart content visible at the December cutoff remain open. [Prefectural chart capture](https://web.archive.org/web/20200416114853id_/https://www.pref.okinawa.jp/site/hoken/eiken/kikaku/kansenjouhou/documents/grafitiran2017oki.pdf) · [National chart capture](https://web.archive.org/web/20200416115016id_/https://www.pref.okinawa.jp/site/hoken/eiken/kikaku/kansenjouhou/documents/grafitiran2017zen.pdf) · [Capture receipt](../data/okinawa-2017-reporting-chart-captures.csv)

## Same-week count and exposure controls

Read the red line in each PDF’s RSV panel at the 52 native diagnosis weeks. Convert its vertical positions to hundredths using the printed axis. Derive rapid-series RSV rates from the published counts and the compatible site totals implied by nine other paediatric disease pairs in the same week. The sum of the prefectural intervals identifies one national site count in each week. Read the final pair directly from the pinned national workbooks and compare the displayed rates in the prefectural yearbook. All counts and sites in the table come from those source tables. The charts supply the plotted rates. [Exposure reconstruction](../notes/japan-preliminary-sentinel-sites-2013-2019.md) · [Okinawa yearbook source receipt](../data/japan-regional-sentinel-sources.csv)

| Area and week | Preserved chart rate | Rapid reports / sites | Final reports / sites | Final and yearbook rate |
| --- | ---: | ---: | ---: | ---: |
| Japan W32 | 1.66 | 4,956 / 2,991 | 5,288 / 3,099 | 1.71 |
| Okinawa W34 | 1.12 | 37 / 34 | 38 / 34 | 1.12 |
| Japan W50 | 0.72 | 2,266 / 3,161 | 2,275 / 3,164 | 0.72 |
| Japan W52 | 0.70 | 2,132 / 3,063 | 2,226 / 3,124 | 0.71 |
| Okinawa W52 | 0.35 | 12 / 34 | 12 / 34 | 0.35 |

Okinawa W34 is the sole prefectural difference from the derived rapid rates. The 11 national differences from the final and yearbook rates occur in W03, W04, W13, W31, W32, W34, W38, W39, W40, W42 and W52. Equal displayed rates can mask differences in reports and exposure, as at national W50. The exact prefectural values publicly available by 31 December still require a served copy or provider record.

Will can ask Okinawa for the original W48–W52 bulletins and same-edition tables, the first-served annual chart files, and the local update history for the extra W34 report. JIHS can identify the national W52 counts and contemporaneous sites referenced by the chart. The current retrospective analysis uses the accepted pinned final vintage. A separate as-of comparison still requires the jointly selected release policy and matched US and predictor evidence. [Retrospective decision](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7671813448)

## Reproduction

Stage the four captured response bodies under the names in the capture receipt. Save the 52 pinned 2017 rapid CSVs as `2017-Wnn.csv`, the two pinned final workbooks as `2017-8-1.xlsx` and `2017-14-1.xlsx`, and the 2017 prefectural yearbook ZIP as `ok-2017-3.zip`. The replay uses PyMuPDF, lxml, openpyxl and Poppler’s `pdftotext`. [Capture receipt](../data/okinawa-2017-reporting-chart-captures.csv) · [Rapid CSV manifest](../data/japan-idwr-preliminary-2013-2019.csv) · [Final workbook URLs and checksums](../data/japan-idwr-annual-workbook-vintages.csv) · [Yearbook source pin](../data/japan-regional-sentinel-sources.csv)

```sh
python3 -B scripts/check_okinawa_2017_reporting_charts.py "$IDWR_SOURCES"
```

The receipt has 104 rows and SHA-256 `12cfaf96ea1e08982920abe3617a07de9814fcfbfc0abce5476702129cdddc48`. A separate Poppler SVG read measured the square marker centers and matched all 104 plotted values. Exact fractions and direct XLSX XML reads independently reproduced the rapid and final counts and exposure intervals used in the comparison. The four archive bodies matched their response timestamps and payload digests on repeated fetches. Changing one byte failed the checksum check before the replay wrote a row. The repository records source provenance and aggregate verification. [JIHS archive terms](https://id-info.jihs.go.jp/usage-contract.html)
