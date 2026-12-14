# Canadian RSV testing archive through December 2019

6 December 2026 · Started from `502af720c573cd8828ca0a0000262ab7e99e005d`.

PHAC’s official archive supplies RSV tests and detections for six regions and a national control in every week from 2 September 2017 through 28 December 2019. All 122 national rows equal the geographic sum. Quebec has a source-present zero-test week, and the Territories have weeks with as few as three tests. Two official alternative PDFs supplied the weekly tables for dates with incomplete HTML. [Archive subset](../data/pilots/canada-rvdss/) · [Coverage and source comparison](../notes/audits/canada-rvdss-archive-2017-2019.md)

The replay verified the 122 original file hashes. An independent read matched all 854 geographic rows, all 122 national sums and every expected Saturday. Three separately checked cumulative national tables exceeded their sums of weekly postings by 4,228–18,724 tests. The current FluWatch+ lab download returned the September–November 2026 portion of the current season. Julia 1.11.2 setup and 135 Python fixtures passed. [Replay](../scripts/check_canada_rvdss_archive.py) · [PHAC source catalogue](https://open.canada.ca/data/en/info/6a045376-71df-4221-b059-ba452b70c46f)

Will can establish the earlier regional coverage and select a weekly vintage and comparable observation catchments before Canada enters a model comparison. This archive audit describes publicly reported tests and detections. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#initial-data-and-held-out-design)
