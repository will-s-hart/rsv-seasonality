# Canadian RVDSS weekly RSV archive through August 2017

The Public Health Agency of Canada’s Respiratory Virus Detection Surveillance System published these weekly RSV test and detection counts in each report’s Table 1. The 201 reports cover dates from 28 September 2013 to 26 August 2017 and the source ledger covers all 243 expected Saturday endings from 5 January 2013. The subset retains six regional headings plus the Canada control. These are tests and detections reported by participating laboratories. [PHAC catalogue](https://open.canada.ca/data/en/dataset/6a045376-71df-4221-b059-ba452b70c46f) · [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada)

[`sources.csv`](sources.csv) records the official URL, UTC check time and exact retrieved SHA-256 for each available report. Each unavailable source key records the attempted asset URL and the observed HTTP 404. These responses establish the result for the checked routes. The archive may have additional holdings.

[`counts.csv`](counts.csv) preserves the source’s six-digit week code and uses Sunday–Saturday calendar intervals. The separately recorded printed Table 1 date differs for code `201414`, so any exact-date analysis should flag that row. The `count_status` column distinguishes numeric counts, including a published zero, from an absent regional row and a present row with unavailable counts. Use numeric rows with positive denominators for weekly positivity. National and regional rows overlap. [Coverage and discrepancies](../../../notes/audits/canada-rvdss-early-regions.md)

## Reproduce

Use Python 3.12 with `lxml` 6.1.1 and `pdfplumber` 0.11.9. Save each verified source URL to the ignored raw directory under its ledger filename. Exact document hashes are the default. Fresh HTML retrievals can vary when the provider changes page instrumentation. After obtaining the reports from their recorded URLs, the optional flag verifies the serialized Table 1 element against its own SHA-256 and still checks the printed date and report code. PDF files always require the exact document hash.

```sh
(cd data/pilots/canada-rvdss-early && sha256sum -c SHA256SUMS)
mkdir -p data/processed
python -B scripts/check_canada_rvdss_early_regions.py data/raw/canada-rvdss-early \
    > data/processed/canada_rvdss_early.csv
cmp data/processed/canada_rvdss_early.csv data/pilots/canada-rvdss-early/counts.csv
```

If freshly downloaded HTML pages have a different document digest, rerun with `--accept-equivalent-html`. The replay checks the original reports for observed rows. It does not request the URLs for unavailable reports or fill their missing weeks.
