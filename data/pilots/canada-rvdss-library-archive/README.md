# Historical Canadian regional RSV reports recovered from the web archive

These 40 weekly tables were published by the Public Health Agency of Canada (PHAC) and captured by Library and Archives Canada (LAC). The subset adds reports that returned HTTP 404 on the PHAC PDF route. It contains regional and national RSV test and detection counts with the source's missing-row status. Archive capture timestamps do not establish publication timestamps. [Government of Canada Web Archive](https://webarchiveweb.bac-lac.canada.ca/en/collection/1/) · [PHAC data catalogue and licence](https://open.canada.ca/data/en/dataset/6a045376-71df-4221-b059-ba452b70c46f)

`counts.csv` follows the earlier regional subset's schema. `sources.csv` identifies the effective archive capture URLs, raw page hashes, Table 1 cell hashes and two omitted links. The 5 April 2014 source appears as a date control only because its count pair is already in the earlier subset. [Earlier weekly subset](https://github.com/will-s-hart/rsv-seasonality/pull/97) · [Recovery report](../../../Reports/2026-12-06_will_canada_rvdss_library_archive.md)

The source tables use report weeks ending Saturday. Tests and detections are integer counts as published, and British Columbia, Ontario and Quebec are reporting regions as grouped by PHAC. A missing Territories row is retained with `row_absent`. Cumulative totals and seasonal download values are separate vintages. Raw archive HTML remains outside Git. [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada)

To replay, save each `table_capture_url` with a `verified` or `date_control` status under its `table_filename`. The script requires Python and `lxml`. Run it from the repository root. Its default requires the pinned full-page bytes. If the archive wrapper changes, use `--accept-equivalent-html` to verify the printed date, report week and SHA-256 of the normalized Table 1 cells.

```sh
python -B scripts/check_canada_rvdss_library_archive.py "$LAC_TABLE_DIR"
(cd data/pilots/canada-rvdss-library-archive && sha256sum -c SHA256SUMS)
```
