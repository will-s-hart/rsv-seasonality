# Japan NDB qualitative RSV antigen billing extract

`counts.csv` contains the published counts for billing code `160117610`
(`ＲＳウイルス抗原定性`). It uses the main D検査 worksheets named `外来`
(outpatient) and `入院` (inpatient). The project extracted and normalized
this single code from 13 MHLW NDB Open Data workbooks accessed 3 December
2026. Workbook URLs and SHA-256 pins are in [sources.csv](sources.csv).
[MHLW NDB Open Data catalogue](https://www.mhlw.go.jp/stf/seisakunitsuite/bunya/0000177182.html) ·
[MHLW public data terms](https://www.mhlw.go.jp/chosakuken/)

| Tabulation | Coverage | Rows |
| --- | --- | ---: |
| `national_total` | FY2014–FY2019, two care settings | 12 |
| `prefecture` | FY2014–FY2019, 47 provider prefectures per setting | 564 |
| `sex_age` | FY2014–FY2019, national counts by sex and five-year age band with a 90+ group | 456 |
| `service_month` | April 2019 through March 2020, national counts by care setting | 24 |

Dates use half-open intervals. The four tabulations are overlapping
views of billed services and must be read separately. Prefecture refers
to provider location. The series supplies fiscal-year prefecture counts
and national monthly counts. Weekly testing at designated sentinel sites
requires separate evidence. The main worksheets cover the separately
billed code. Other billing codes and supplementary tables are outside
this extract. [FY2019 workbooks](https://www.mhlw.go.jp/stf/seisakunitsuite/bunya/0000177221_00010.html#HID2_MID0_BID3) ·
[FY2019 guide](https://www.mhlw.go.jp/content/12400000/000821378.pdf)

The extract preserves the 186 source dashes. The FY2019 sheet headers
describe primary suppression of counts below 10 and secondary
suppression of other cells when needed. Read dashes as unavailable;
retain them when joining or summarizing. All prefecture and FY2019
monthly values are reported and sum to their respective national
totals. The sex and age tabs agree on the national totals, and the
reported subtotals reconcile where all cells are present.

Rebuild from the repository root with the pinned workbook reader:

```sh
python -m pip install -r scripts/requirements-demography.txt
python scripts/extract_ndb_rsv_antigen.py /tmp/ndb-rsv-antigen-counts.csv
cmp /tmp/ndb-rsv-antigen-counts.csv data/pilots/ndb-rsv-antigen/counts.csv
(cd data/pilots/ndb-rsv-antigen && sha256sum -c SHA256SUMS)
```
