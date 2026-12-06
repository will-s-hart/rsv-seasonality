# Canadian RVDSS weekly RSV archive subset

The Public Health Agency of Canada’s Respiratory Virus Detection Surveillance System published the RSV tests and detections in this subset. The 854 rows cover 122 consecutive Saturday endings from 2 September 2017 through 28 December 2019 for Atlantic, Quebec, Ontario, Prairies, British Columbia, Territories and Canada. Included observations come from each report’s **Table 1**, with Sunday–Saturday week intervals and native six-digit reporting week codes. Counts represent reported tests and detections. The table supplies no assay breakdown or linkage to unique patients. Source geographies reflect reporting and laboratory networks. The weekly archive does not support a shared local clock for multi-zone regions. [RVDSS catalogue and licence](https://open.canada.ca/data/en/info/6a045376-71df-4221-b059-ba452b70c46f) · [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada)

`counts.csv` retains the published national and six regional rows and normalizes the geographic labels. Use the regional rows or the national control for a given week. The national counts equal the six regional sums on all 122 dates. British Columbia appears under two equivalent display labels. The national row is rendered as `CAN.A.` on 24 and 31 March 2018 and reconciles in both weeks. Quebec reports `0` tests and `0` detections on 1 September 2018, which leaves its positivity undefined that week. The territories’ smallest reported test total is three. [2017–18 archive](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2017-2018.html) · [2018–19 archive](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2018-2019.html) · [2019–20 archive](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2019-2020.html)

The 120 HTML and two PDF originals were downloaded on 6 December 2026 from 01:18:44 to 01:19:36 UTC. The archive supplies the PDF used for 11 August 2018 and the PDF used for 23 November 2019. The first HTML page lacks the weekly count table, and the second supplies only its header. File-level source URLs, formats, Saturday endings and SHA-256 checks are in [sources.csv](sources.csv). The generated subset and source manifest are pinned by [SHA256SUMS](SHA256SUMS).

Table 2 uses season-to-date cumulative values. The national totals at each archive period’s last date exceed the sum of the published weekly Table 1 snapshots. The source warns about retrospective reporting delays, so retain the published week vintages in a historical replay and document any choice to use revised values. [Source assessment](../../../notes/canada-rvdss-archive-2017-2019.md)

## Reproduce

The replay used Python 3.12, `lxml` 6.1.1 and `pdftotext` 25.03.0. Save each source in the ignored archive directory under its `week_end.format` name. The command checks every date and original file digest before emitting results. To download missing originals, use the manifest’s source URLs with a client that handles redirects, such as `curl --fail --location`.

```sh
(cd data/pilots/canada-rvdss && sha256sum -c SHA256SUMS)
mkdir -p data/processed
python -B scripts/check_canada_rvdss_archive.py data/raw/canada-rvdss \
    > data/processed/canada_rvdss_weekly.csv
cmp data/processed/canada_rvdss_weekly.csv data/pilots/canada-rvdss/counts.csv
```
