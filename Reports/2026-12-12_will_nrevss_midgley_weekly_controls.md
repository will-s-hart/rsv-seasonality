# Weekly PCR counts in Midgley’s original NREVSS charts

12 December 2026 · [Starting main `4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa`](https://github.com/will-s-hart/rsv-seasonality/commit/4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The exact plotted PCR tests and detections in Midgley et al.’s published supplement reproduce both national counts in the legacy NREVSS export for **114 of 260 common native weeks**. All 52 weeks in 2011–12 match. In each of the other four seasons the published study has more tests and detections, including **274,454 tests and 28,432 detections** in 2012–13 versus **273,583 and 28,361** in the legacy export. The comparison establishes weekly agreement and differences between two products from the same surveillance system. The articles and exports do not identify which submissions changed or when those weekly values first became public. [Article DOI and dates](https://doi.org/10.1093/infdis/jix275) · [CDC public supplement](https://stacks.cdc.gov/view/cdc/50468/cdc_50468_DS2.docx) · [Pinned legacy export](../scripts/surveillance_sources.sha256)

## Native-week comparison

I read the published chart values for the West, Midwest, Northeast and South from Figures S2A and S2B and checked each pair with Figure S2C. All figures use laboratories that met the paper’s consistent-reporting rule for the relevant assay and surveillance season. The comparison sums the four Census regions and uses the legacy export’s ten HHS regions for the other national sum. It keeps flagged legacy rows and uses the complete five 52-week seasons from 10 July 2010 through 27 June 2015. The chart placeholders for week 53 in the first four seasons are blank. The 2014 W53 entry is present and corresponds to the week ending 3 January 2015. [Source methods and supplement access](https://stacks.cdc.gov/view/cdc/50468) · [Native week validation](../scripts/check_surveillance_sources.py)

| Surveillance season | Both weekly counts match | Published tests | Legacy tests | Published detections | Legacy detections |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2010–11 | 22/52 | 132,438 | 132,114 | 11,129 | 11,015 |
| 2011–12 | 52/52 | 129,209 | 129,209 | 10,589 | 10,589 |
| 2012–13 | 8/52 | 274,454 | 273,583 | 28,432 | 28,361 |
| 2013–14 | 15/52 | 205,710 | 205,311 | 16,944 | 16,921 |
| 2014–15 | 17/52 | 378,864 | 378,206 | 30,254 | 30,160 |

Tests agree for 114 weeks and detections for 190. For every week the excess in published tests is at least as large as the excess in published detections, and both are nonnegative. Those arithmetic conditions would hold if all legacy tests appeared in the older series alongside additional tests, but the same counts can arise with different contributors, scope or revisions. The largest test difference is 61 at 2 February 2013, when the study shows 11,476 and the export shows 11,415. The largest detection difference is 17 at 12 March 2011, when the study shows 644 and the export shows 627. This comparison cannot establish individual report identity or weekly completeness in Regions 1 and 5. [Historical catchment limits](../notes/audits/surveillance-audit-2013-2019.md#published-pcr-test-totals)

## Resolve the South chart labels

The South test chart places the first plotted value of each of these five seasons at the printed week 26 slot, while the South detections and positivity begin at week 27. I paired the 52 plotted South test counts in order with the 52 common native weeks in its detection and positivity figures. This reproduces every South positivity to within `1e-8` percentage points. For example, its 2013 W27 has two detections and about 0.52356021% positivity. The implied denominator is 382 tests, the first value in the test panel. The count at its literal W27 slot is 396. The West, Midwest and Northeast panels reproduce positivity under their literal week labels. [Original Figures S2A–C](https://stacks.cdc.gov/view/cdc/50468/cdc_50468_DS2.docx)

An independent XML read took the plotted values in season order and reproduced all 260 national comparison rows. Dividing detections by positivity recovered the exact integer denominator within `1e-8` on all 989 nonzero Census-region observations. The other 51 pairs have zero detections and published zero positivity. As a separate source check, all 229 calendar weeks overlapping the full-scale national raw markers in Figure S5 match the sum of the four regional detection series. [Original Figure S5](https://stacks.cdc.gov/view/cdc/50468/cdc_50468_DS2.docx)

## Reproduction and next source request

The source is the Supplementary Appendix to Midgley et al., *The Journal of Infectious Diseases* 216(3), 345–355. Crossref records 2 June 2017 for online publication and 1 August 2017 for the journal issue. The author manuscript record gives 1 August 2018 for its public repository release. These dates identify the paper and the public manuscript. The version of the underlying NREVSS submissions is still unverified. I accessed the CDC Stacks supplement on 12 December 2026. Two downloads reproduced SHA-256 `5b9c533d8c1f53e05e7f95bb9d48db1d0e1f6bdd5ab0efc99e58b9ce57875b73`. The project contains the replay and derived comparison, without copies of the published files. [Crossref record](https://api.crossref.org/works/10.1093/infdis/jix275) · [Public manuscript record](https://pmc.ncbi.nlm.nih.gov/articles/PMC5712458/)

```sh
curl -fsSL 'https://stacks.cdc.gov/view/cdc/50468/cdc_50468_DS2.docx' -o "$archive_dir/midgley.docx"
python3 -B scripts/check_nrevss_midgley_weekly.py "$archive_dir/midgley.docx" \
    "$archive_dir/nrevss.csv" > "$archive_dir/midgley-weekly.json"
sha256sum "$archive_dir/midgley-weekly.json"
```

Use the existing SHA-pinned historical `nrevss.csv`. The replay checks the expected native week in every PCR region, both input digests, each plotted pair against positivity, and the native-week alignment. The resulting JSON SHA-256 is `62b3f71fdadd0c1dfec3d4f9576b4e847cb53bf97086cdde5b64ac2505a40de1`. [Replay](../scripts/check_nrevss_midgley_weekly.py) · [Legacy download provenance](2026-12-04_will_nrevss_source_replay.md)

Will can ask CDC which extraction and inclusion rule produced the 2017 paper’s plotted counts and which source changes account for the 146 weekly differences from the later public-use release. Request the original report dates and revisions together with aggregate weekly coverage and contributor scope for HHS Regions 1 and 5. Will and Torkel still need those dated records and corresponding predictor availability before any historical as-of policy. The pilot retains the pinned retrospective export. [Cutoff tracker](https://github.com/will-s-hart/rsv-seasonality/issues/34)
