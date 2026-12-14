# Ontario’s 2016–17 and 2017–18 seasonal reporting boundaries

8 December 2026 · Starting main `cb046e53a64152e5ae1a174a5ce257de957ed2ea` · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Public Health Ontario’s 2016–17 cumulative RSV total matches the original federal season-end table on the identical 52 weeks. The 2017–18 Ontario bulletin includes 1 September 2018, one week after the original federal season closes. Adding that original federal weekly pair, 441 tests and two detections, reconciles Ontario’s cumulative total exactly. The same week begins the next federal cumulative series. [2016–17 federal season end](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2016-2017/respiratory-virus-detections-isolations-week-34-ending-august-26-2017.html) · [2017–18 federal season end](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2017-2018/respiratory-virus-detections-isolations-week-34-ending-august-25-2018.html) · [1 September 2018 original issue](https://www.canada.ca/en/public-health/services/surveillance/respiratory-virus-detections-canada/2018-2019/respiratory-virus-detections-isolations-week-35-ending-september-1-2018.html)

| Ontario Table 2 period | Original weeks | Sum of weekly tests / detections | Federal season end tests / detections | Ontario cumulative tests / detections |
| --- | ---: | ---: | ---: | ---: |
| 28 Aug 2016–26 Aug 2017 | 52 of 52 | 69,461 / 5,710 | 73,777 / 5,947 | 73,777 / 5,947 |
| 27 Aug 2017–1 Sep 2018 | 53 of 53 | 52,601 / 2,159 | 61,741 / 2,591 | 62,182 / 2,593 |

On those printed intervals, the cumulative publication contains 4,316 more tests and 237 more detections in 2016–17, and 9,581 more tests and 434 more detections in 2017–18, than the sum of the original issues. All 105 original provincial pairs have positive denominators. The provincial bulletins cite federal snapshots dated 30 August 2017 and 5 September 2018 and count specimens tested across assay methods from 16 Ontario laboratories. Specimens are grouped by report date and may include more than one per patient. The two cumulative publications share the same federal submissions. [Ontario 2016–17, page 11](https://web.archive.org/web/20221006051013id_/https://www.publichealthontario.ca/-/media/Documents/Surveillance-Reports/ORPB/2017/orpb-season-summary-2016-17.pdf#page=11) · [Ontario 2017–18, page 11](https://web.archive.org/web/20221006053554id_/https://www.publichealthontario.ca/-/media/Documents/Surveillance-Reports/ORPB/2018/orpb-season-summary-2017-18.pdf#page=11)

## Source verification

Two complete archived downloads for each provincial bulletin matched byte for byte. The [source ledger](../data/canada-rvdss-ontario-seasonal-bulletins.csv) records the PDF digests and both boundaries. The fresh federal HTML wrappers differ from the ledger’s archived page digests. Each relevant Table 1 or Table 2 matched its parsed-table digest and the corresponding preserved federal file. A separate extraction of the 105 original federal reports, including the 11 August 2018 PDF, matched every provincial pair in the repository’s verified subsets. SQLite independently reproduced both weekly sums. [Second 2016–17 capture](https://web.archive.org/web/20221026173226id_/https://www.publichealthontario.ca/-/media/Documents/Surveillance-Reports/ORPB/2017/orpb-season-summary-2016-17.pdf?la=en&rev=135986cc1af84441896d8549c69604a4&sc_lang=en&hash=8981637CE3B4F0258633A68BCEF189FC) · [Second 2017–18 capture](https://web.archive.org/web/20221206033850id_/https://www.publichealthontario.ca/-/media/Documents/Surveillance-Reports/ORPB/2018/orpb-season-summary-2017-18.pdf?la=en&rev=30e24d446b854268b798785c4d0b18ff&sc_lang=en&hash=0BA85DD1B61EE23641A27A36386A778A)

Place the two named Ontario PDFs and the federal HTML files for 26 August 2017, 25 August 2018 and 1 September 2018 in their source directories. The PDF input directory is used when selecting earlier seasons with federal PDFs. The two-row receipt’s SHA-256 is `af684bc19bdd523af7572e6ac0095dbfec022a2cce7f73d3a99bc2873838c6d1`. The default three-season replay reproduced its published bytes. [Early federal ledger](../data/pilots/canada-rvdss-early/sources.csv) · [Later federal ledger](../data/pilots/canada-rvdss/sources.csv)

```sh
python3 -B scripts/audit_canada_rvdss_ontario_bulletins.py "$PHO_BULLETINS" "$PHAC_PDFS" "$PHAC_HTML" \
  --accept-equivalent-html --season 2016-17 2017-18 > results/ontario-2016-18-bulletin-controls.csv
```

A modified Ontario PDF and a changed federal table each failed verification before writing any receipt. All 221 Python fixtures, Julia 1.11.2 setup and the Git whitespace check passed.

Will can retain these totals as publication-vintage controls and use the original weekly pairs for the Canadian reporting comparison. A comparable testing denominator and an exposure footprint still require dated assay, eligibility, and patient-residence or referral evidence. [Ontario vintage notes](../notes/audits/canada-rvdss-ontario-reporting-vintages.md) · [Qualification tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)
