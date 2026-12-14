# Quebec’s regional RSV RT-PCR reporting in winter 2014–15

11 December 2026 · [Starting main `a29aefd39d52a9c265b29d4e2c62985791ca7fe6`](https://github.com/will-s-hart/rsv-seasonality/commit/a29aefd39d52a9c265b29d4e2c62985791ca7fe6) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Montréal is the only laboratory region with a positive RT-PCR test lower bound on all 28 available 2014–15 winter issues. It supplied 20,297–20,609 of Quebec’s 32,171 reported RT-PCR tests (63.09–64.06%). On the 27 dates shared with original federal reports, its share was 63.94–64.88%. For the similarly defined 2015–16 winter, its published share was 54.75–55.34%, and Bas-Saint-Laurent and Capitale-Nationale also had positive lower bounds throughout. These shares describe the surveillance streams’ reported tests by laboratory location, on each winter’s available dates. [2015–16 comparison](2026-12-07_will_quebec_regional_rtpcr_support.md)

The 28 original INSPQ reports cover 11 October 2014 through 25 April 2015 apart from 14 February. For every available issue, the 18 page 2 laboratory-region pairs reproduce the six page 1 assay-group totals, the printed page 2 province total and the page 1 province total. Positive all-assay denominators occur in 397 of 504 region-weeks. RT-PCR test lower bounds are positive in 119, and another 158 have a zero lower bound and positive upper bound. The upper bound is zero in 227 region-weeks, including 120 with a positive all-assay denominator. Zero denotes the scope of the printed counts. [Same-issue group and provincial reconciliation](2026-12-10_will_quebec_2014_15_group_assays.md)

| Laboratory region | All-assay tests | RT-PCR tests, attainable bounds | Issues with a positive RT-PCR lower bound |
| --- | ---: | ---: | ---: |
| Montréal | 23,266 | 20,297–20,609 | 28 |
| Saguenay–Lac-Saint-Jean | 2,808 | 2,515–2,807 | 22 |
| Mauricie et Centre-du-Québec | 4,883 | 3,112–4,676 | 22 |
| Bas-Saint-Laurent | 2,628 | 2,300–2,595 | 21 |
| Capitale-Nationale | 3,625 | 106–1,333 | 20 |
| Chaudière-Appalaches | 1,948 | 339–1,566 | 6 |

All 12 other regions have zero RT-PCR lower bounds throughout the available issues. The bounds follow the same group-by-result accounting as the 2015–16 audit. Each region’s positive and negative RT-PCR counts must fit inside the region’s corresponding all-assay counts while the rest of its group supplies the difference. Each endpoint is individually attainable. A joint regional allocation must satisfy the shared group totals because several regions can compete for the same tests. [Derivation](../notes/audits/canada-rvdss-quebec-lab-location.md#rt-pcr-support-by-reporting-region)

The earlier source comparison found 164 Quebec–Chaudière–Appalaches tests in the 13 December INSPQ issue versus 283 in PHAC, and 1,181 Nord-Est tests in the 3 January INSPQ issue versus 559 in PHAC. Page 2 gives 161 of the 164 INSPQ group tests to Capitale-Nationale on 13 December. On 3 January it assigns 903 of 1,181 to Saguenay–Lac-Saint-Jean (892–903 RT-PCR) and 273 to Bas-Saint-Laurent (263–273 RT-PCR). These are allocations within the INSPQ issues. PHAC’s group rows leave the affected facilities and revision dates unresolved. Will can request those two named group records with report week, specimen week, performing laboratory, assay, care setting and patient residence or referral margins. Torkel can evaluate the reporting footprint when those margins are available. [13 December regional page](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-50.pdf#page=2) · [3 January regional page](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2014-53.pdf#page=2) · [Federal comparison](2026-12-10_will_quebec_2014_15_group_assays.md#same-issue-reconciliation)

Keep the 27 December 2014 INSPQ issue separate from the common federal calendar. The 14 February 2015 INSPQ URL still served a `Page introuvable` HTML body, with HTTP 200 and a PDF content type, on 11 December 2026. Its 18 regional rows record `unavailable` with blank counts, while printed zeros retain their numeric values. This audit uses training dates and leaves the original federal pairs and inclusion rules in place. [Missing provincial URL](https://www.inspq.qc.ca/sites/default/files/documents/influenza/20142015/2015-06.pdf) · [December federal reporting gap](2026-12-10_will_canada_rvdss_2014_holiday.md)

## Reproduce the audit

Retrieve the 28 original PDFs with URL, filename and SHA-256 from the source ledger. The replay verifies each digest, reads the rightmost count column from the 21 text PDFs using Poppler, checks the seven image transcriptions, and joins the verified page 1 group margins from the published 2014–15 group audit. The ledger and results keep the publisher’s original week-ending dates in ISO format. [2014–15 PDF ledger](../data/canada-rvdss-quebec-2014-15-assay-receipt.csv) · [Page 2 image transcriptions](../data/canada-rvdss-quebec-2014-15-region-image-rows.csv) · [Group margins](../data/canada-rvdss-quebec-2014-15-assay-group-rows.csv)

```sh
python3 -B scripts/audit_canada_rvdss_quebec_2014_15_region_naat.py "$INSPQ_RVDSS_2014_15" \
  > results/quebec-2014-15-regional-rtpcr.csv
```

The 522-row receipt has SHA-256 `0854fabfe0d72af914a348b64620f1b472e5266974625ef6de8bd3595b5b7255`. MuPDF independently matched all 399 count pairs from the 21 text PDFs. Cell-by-cell Tesseract extraction supported 129 of the 133 image pairs, and the four remaining pairs were checked against the rendered cells. A separate optimization constrained every assay and region margin and checked all 2,016 endpoints. SQLite reproduced the seasonal test totals and Montréal’s bounds on the available provincial and common federal calendars. A second replay matched byte for byte. Replacing a source PDF with a different issue failed the digest check before it wrote any rows. All 265 Python fixtures, Julia 1.11.2 setup, and Git whitespace checks passed.
