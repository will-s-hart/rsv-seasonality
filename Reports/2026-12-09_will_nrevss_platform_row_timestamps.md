# Platform timestamps for the historical NREVSS export

9 December 2026 · Starting main `dea8246cd4e5c04e3da0039005aade3c980a3299` · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

All 10,313 historical NREVSS records returned by the CDC resource endpoint have distinct Socrata row IDs and one shared creation and update timestamp, **21 October 2022 at 13:28:12.659 UTC**. All eight published fields match the ordered project pin and the complete June 2023 CDC archive by assay, HHS region and Saturday week end. The October 2022 archived catalogue gives row-update and publication times later in the same minute. [CDC resource](https://data.cdc.gov/resource/52kb-ccu2) · [Archived catalogue and CSV](2026-12-08_will_nrevss_official_archive_vintage.md)

| Recorded event | UTC timestamp | Evidence |
| --- | --- | --- |
| Platform row creation and update | 21 Oct 2022, 13:28:12.659 | Current Socrata system fields for each row |
| Dataset row update | 21 Oct 2022, 13:28:18 | October 2022 archived catalogue |
| Dataset publication | 21 Oct 2022, 13:28:24 | October 2022 archived catalogue |
| Complete archived data capture | 2 Jun 2023, 02:42:19 | Full CDC export with all eight fields verified |

The platform timestamps describe the records in the catalogue. The June 2023 capture establishes the earliest complete row values verified here. Will can ask CDC when the original weekly aggregates first became available, which fields were corrected before the portal release, and whether records of corrections and the supplied flag are available by reporting week. Those records would support a historical as-of comparison. [Socrata timestamp definitions and replacement behavior](https://dev.socrata.com/docs/system-fields.html) · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Two full resource requests reproduced SHA-256 `0ac11d128f9258879ffcb73b8c0aa0bc8b742a5bd312195aadcb48c2ddc986d2`. A separate server aggregation returned one timestamp pair with 10,313 rows. An independent SQLite comparison found zero differences in either direction across all eight published fields and verified the unique row IDs. The extended checker reproduces these results, keeps the previous command's output byte for byte and rejects an altered metadata file before printing a receipt. Julia 1.11.2 setup, all 222 Python fixtures and the Git whitespace check passed. [Download and replay](../notes/audits/nrevss-replication-vintage.md#platform-row-metadata)
