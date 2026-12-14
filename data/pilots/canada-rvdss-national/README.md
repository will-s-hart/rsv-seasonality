# Early Canadian national RSV tests and detections

`counts.csv` preserves the national RSV fields from five catalogued Public Health Agency of Canada FluWatch releases. The normalized table has 243 consecutive Sunday–Saturday weeks from the week ending 5 January 2013 to the week ending 26 August 2017. `report_week` retains the source’s six-digit surveillance code and `source_season` identifies the underlying release. Counts denote reported tests and detections. The underlying products do not resolve duplicate tests, assay mix or regional catchments. [PHAC historical programme](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada.html)

The first two inputs are the catalogued English spreadsheets, using their `EN` worksheets and `RSV tests total` and `RSV positive` columns. The last three are the catalogued CSVs, using `TotalRSVTests` and `TotalPositiveRSV`. The source CSV footers identify a January 2018 IRIDDS access vintage. The five originals were downloaded from 01:29:28 to 01:31:52 UTC on 6 December 2026. Source names, URLs, catalogue identifiers and file hashes are in [sources.csv](sources.csv). The five catalogue records specify the Open Government Licence – Canada. Attribution is to the Public Health Agency of Canada, FluWatch and RVDSS. [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada)

`overlap-sources.csv` records 104 separately published weekly HTML reports from September 2015 through August 2017, downloaded from 01:29:17 to 01:29:22 UTC on 6 December 2026. For the overlap comparison use each original report’s national Table 1 row. These counts should be interpreted with their source vintage. The overlap output retains both published pairs on each date. [Vintage audit](../../../notes/audits/canada-national-rvdss-vintages.md) · [2015–16 weekly archive](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2015-2016.html) · [2016–17 weekly archive](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017.html)

## Reproduce

The commands use Python 3.12 and the repository’s `openpyxl` workbook reader. The optional HTML overlap audit uses `lxml` 6.1.1. Save each catalogue file under the specified `filename` and verify its source digest. For the optional overlap audit, use the retained exact HTML captures named in [overlap-sources.csv](overlap-sources.csv). Fresh versions of the weekly pages can have different whole-page hashes. The strict overlap command requires the recorded hashes, including when the current Table 1 pairs agree.

```sh
(cd data/pilots/canada-rvdss-national && sha256sum -c SHA256SUMS)
mkdir -p data/processed
python -B scripts/check_canada_rvdss_national.py data/raw/canada-rvdss-national \
    > data/processed/canada_rvdss_national.csv
cmp data/processed/canada_rvdss_national.csv data/pilots/canada-rvdss-national/counts.csv
python -B scripts/check_canada_rvdss_national.py data/raw/canada-rvdss-national \
    --weekly-archive data/raw/canada-rvdss-early-reports \
    > data/processed/canada_rvdss_vintage_overlap.csv
```
