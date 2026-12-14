# Quebec’s continuous RSV surveillance season totals

9 December 2026 · Starting main `b3c1c6b9733e65ebf82ff40c63ecd0d4fb9f825b` · [Canadian comparator qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Raad and colleagues analyzed the INSPQ-coordinated continuous RSV stream from July 2013 through March 2022. Their methods describe year-round reporting of positive test results and tested samples by sentinel hospital laboratories to LSPQ, with onward reporting to INSPQ and PHAC. The study included recorded cases of all ages. The source lists culture, immunofluorescence, antigen tests and more recent monoplex or multiplex RT-PCR targeting RSV in nasopharyngeal specimens. The methods leave facility-specific eligibility, repeat-specimen handling, collection and reporting week definitions, and active contributors unresolved. [Paper, data sources and design](https://pmc.ncbi.nlm.nih.gov/articles/PMC12684828/#Sec3)

## Published season controls and original weekly pairs

Table 1 gives nine labelled season pairs totalling 53,458 positives and 661,026 tests. The study period and the week-25 axis of Figure 1 motivate two explicit calendar checks. For each season, sum the original PHAC Quebec pairs on Saturday endings in July through the following June. Repeat from the PHAC reporting year’s week 25 to the Saturday before next year’s week 25, carrying week 53 when present. The paper leaves the exact first and last weeks of each Table 1 row unresolved. These two checks establish how the public weekly pairs compare under documented boundaries. [Paper Table 1](https://pmc.ncbi.nlm.nih.gov/articles/PMC12684828/#Tab1) · [Figure 1](https://pmc.ncbi.nlm.nih.gov/articles/PMC12684828/#Fig1) · [Season total receipt](../data/canada-rvdss-quebec-rsv-season-controls.csv) · [Original archive coverage](../notes/audits/canada-rvdss-native-week-support.md)

| Season | Study positives / tests | Original July–June positives / tests | Study minus original | Original weeks |
| --- | ---: | ---: | ---: | ---: |
| 2013–14 | 3,794 / 42,695 | 3,563 / 40,701 | +231 / +1,994 | 51 / 52 |
| 2014–15 | 5,158 / 57,100 | 4,881 / 54,390 | +277 / +2,710 | 51 / 52 |
| 2015–16 | 4,742 / 61,901 | 4,602 / 59,984 | +140 / +1,917 | 52 / 52 |
| 2016–17 | 7,113 / 70,790 | 7,018 / 69,277 | +95 / +1,513 | 52 / 52 |
| 2017–18 | 7,711 / 109,108 | 7,610 / 108,815 | +101 / +293 | 53 / 53 |
| 2018–19 | 9,013 / 106,629 | 8,391 / 99,857 | +622 / +6,772 | 52 / 52 |

Both calendars preserve the two missing federal releases on 21 December 2013 and 27 December 2014. Both preserve the published Quebec `0/0` pairs on 28 December 2013 and 1 September 2018. Across the four seasons with all original PHAC issues available, the study controls exceed the original sums on both calendars. The study has 293–7,085 more tests and 88–626 more positives across those eight complete-calendar rows. The printed counts and these boundary checks leave the effect of exact study dates, revisions and reporting scope unresolved. The repository’s verified provincial weekly archive ends in December 2019. The three later study rows are recorded for source identity and future comparison. [Federal archive method](../notes/audits/canada-rvdss-early-regions.md) · [Later provincial coverage](../data/pilots/canada-rvdss/README.md)

## Provider routes for dated eligibility and participation

The 2015–16 LSPQ activity report defines the routine reporting network as 45 hospital sentinel laboratories in 16 of 18 health regions. The same report describes separate central LSPQ testing for outbreaks, influenza subtyping and an INSPQ hospital study. Annex 6 lists 807, 1,901 and 1,672 central respiratory multiplex analyses for 2013–14 through 2015–16. The 24 March 2016 *Flash Grippe* bulletin documents increasing influenza NAAT use, from 39% of laboratories in 2010 to nearly 70% in 2016, and a corresponding change in how expected influenza positivity was calculated. The season review describes 774 specimens from seven family medicine practices in the outpatient vaccine-effectiveness network. These records identify distinct testing and reporting scopes. The RSV sentinel denominator still requires its own facility-level eligibility and participation records. [Activity report, pages 18 and 25](https://www.inspq.qc.ca/sites/default/files/publications/2212_rapport_activites_laboratoire_sante_publique.pdf#page=18) · [Annex 6, PDF page 29](https://www.inspq.qc.ca/sites/default/files/publications/2212_rapport_activites_laboratoire_sante_publique_annexes.pdf#page=29) · [March bulletin, page 2](https://web.archive.org/web/20220120054053id_/https://publications.msss.gouv.qc.ca/msss/fichiers/flashGrippe/FlashGrippe_vol6_no4.pdf#page=2) · [Season review, page 4](https://web.archive.org/web/20220120055621id_/https://publications.msss.gouv.qc.ca/msss/fichiers/flashGrippe/FlashGrippe_vol6_no7.pdf#page=4)

The study says the data are available on request to the corresponding author. Will can request the exact seasonal bounds, the weekly test/positive extract and revision dates used in Table 1, and the crosswalk to LSPQ submissions and original PHAC issues. LSPQ can provide the dated RSV facility and assay roster, specimen and repeat-test rules, and eligibility by care setting and geography. Will can reconcile the returned records to the pinned original issues before Torkel tests weather coverage on a defined reporting footprint. [Data availability](https://pmc.ncbi.nlm.nih.gov/articles/PMC12684828/#notes3) · [Qualification tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduce the comparison

Save the linked PubMed Central article’s full-text HTML. The replay checks its DOI, printed Table 1 fields, all nine study pairs and the reported grand total. It verifies each of the three original PHAC archive count pins and the Sunday-to-Saturday calendar. Reported zeros and missing dates remain explicit.

```sh
python3 -B scripts/audit_canada_rvdss_quebec_season_controls.py "$QUEBEC_RSV_ARTICLE_HTML" \
  > results/canada-quebec-rsv-season-controls.csv
```

The 12-row comparison reproduced from a second PubMed Central retrieval at SHA-256 `c869374b2ee94736499eda3838a12fbd85e4f0d318dee9b0debd2aeb66ba5f4b`. An independent SQLite comparison reproduced all tests, positives and observed weeks on both calendars. A changed study total failed validation before output. Julia 1.11.2 setup and Git whitespace checks passed.
