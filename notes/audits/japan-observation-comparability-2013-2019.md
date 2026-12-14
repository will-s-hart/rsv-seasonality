# Japan RSV observation comparability, 2013–2019

Checked on 3 December 2026. The Japan pilot prefectures differ in the age mix of their reported cases. Hospital records collected separately from NESID corroborate the timing of some peaks. Weekly reporting participation, testing volume at sentinel sites, and the population served by those sites remain unmeasured.

## Sentinel designation and test eligibility

The [historical reporting audit](japan-sentinel-reporting-history-2013-2019.md) checks the pre- and post-2018 notifications, the introduction of published per-site rates, and the available local site rosters and weekly coverage. Okinawa's total of 34 designations masks address changes, and both prefectures' recorded sites drop in the accession holiday week.

The September 2013 Ministry of Health, Labour and Welfare (MHLW) circular lists RSV among diseases assigned to sentinel facilities primarily providing paediatric care. It asks prefectures to select sites with medical associations, as randomly as practicable, considering the distribution of the population and medical facilities. The indicative count applies to the population in each public health centre jurisdiction. It is one site below 30,000 residents, two from 30,000 to below 75,000, and `3 + (population − 75,000) / 50,000` from 75,000 upward. These counts describe network design. They give neither catchment populations for particular sites nor the share of eligible patients seen at those sites. An earlier study of other paediatric sentinel diseases found that the selected facilities saw more outpatients per day than the full facility pool in 1999–2000. That result gives an example of selection bias under the earlier network. It supplies no RSV correction factor for 2013–2019. [MHLW September 2013 circular, sections 2 and 5](https://www.mhlw.go.jp/web/t_doc?dataId=00tb9642&dataType=1) · [English NESID summary, section 6](https://id-info.jihs.go.jp/surveillance/idss/nesid-program-summary/nesid_en.pdf#page=11) · [Hashimoto et al.](https://doi.org/10.2188/jea.13.136)

The original MHLW antigen-test billing notice applied from 17 October 2011. It lists patients with suspected RSV who are hospitalized, infants, or patients eligible for palivizumab. Insurance eligibility and NESID notification criteria apply at different steps. NESID records clinically suspected and laboratory-diagnosed patients at the designated sites and publishes counts above infancy. A difference-in-differences study using influenza sentinel reporting as its control estimated a rise in measured RSV reports after the funding change. Its estimate depends on the influenza counterfactual and does not measure weekly access to tests, including in the pilot prefectures. The reimbursement expansion itself predates the panel. [Original MHLW notice](https://www.mhlw.go.jp/web/t_doc?dataId=00tb7830&dataType=1&pageNo=1) · [2014 IASR account](https://id-info.jihs.go.jp/niid/en/iasr/4769-tpc412.html) · [Jung et al., methods and Table 1](https://pmc.ncbi.nlm.nih.gov/articles/PMC7723552/)

## Age mix in the final tables

All 28 official workbooks and the historical CDC export matched the project SHA-256 pins. To compare Hokkaido (01) and Okinawa (47), sum the final table 12-1 both-sex bins for 0–5 months, 6–11 months and age 1, then divide by each prefecture's all-age report total. For each area-year, the age bins sum to the 12-1 total and the total reconciles to the sum of weekly 8-1 counts. The pooled percentages divide pooled age counts by pooled reports. [Final archive and workbook conventions](surveillance-audit-2013-2019.md#final-annual-tables-checked) · [Pinned workbooks](../../scripts/surveillance_sources.sha256)

| Diagnosis year | Hokkaido under 2 / all reports | Okinawa under 2 / all reports | Japan under 2 / all reports |
| --- | ---: | ---: | ---: |
| 2013 | 3,902 / 5,728 (68.1%) | 1,306 / 1,499 (87.1%) | 71,573 / 96,625 (74.1%) |
| 2014 | 3,630 / 5,433 (66.8%) | 1,223 / 1,370 (89.3%) | 72,861 / 100,394 (72.6%) |
| 2015 | 4,745 / 7,061 (67.2%) | 1,595 / 1,863 (85.6%) | 86,998 / 120,049 (72.5%) |
| 2016 | 3,616 / 5,185 (69.7%) | 1,496 / 1,679 (89.1%) | 78,202 / 104,703 (74.7%) |
| 2017 | 4,235 / 6,346 (66.7%) | 1,969 / 2,315 (85.1%) | 99,835 / 139,557 (71.5%) |
| 2018 | 4,434 / 6,795 (65.3%) | 2,124 / 2,494 (85.2%) | 88,856 / 120,743 (73.6%) |
| 2019 | 4,663 / 7,233 (64.5%) | 2,101 / 2,569 (81.8%) | 98,463 / 140,093 (70.3%) |
| Pooled | 29,225 / 43,781 (66.8%) | 11,814 / 13,789 (85.7%) | 596,788 / 822,164 (72.6%) |

The annual age shares have disjoint ranges across the two prefectures. The national age tables describe the mix of notifications at annual resolution. The [Hokkaido training replay](hokkaido-weekly-notification-age-mix.md) adds the prefectural weekly age counts on matching diagnosis intervals. An equivalent Okinawa weekly age series is needed to compare age-specific timing across the two prefectures.

## Clinical timing references

- **Okinawa.** Fukuoka–Araki et al. took cases from four hospitals' records for children under five hospitalized with antigen-confirmed RSV from April 2017 to March 2021. The hospitals span the main island, Miyako and Yaeyama. The authors report June–August peaks in each of 2017–2019. The final prefecture-wide NESID cases per site peak at diagnosis weeks 27 and 28 (tie), 24, and 28 in those years, also within June–August. The published count of 1,373 under-two admissions among 1,541 hospitalized under-fives pools all four years. The authors report that the hospital records are unavailable publicly and provide no link to the NESID reports. [Study methods, Figures 2–3 and data availability](https://pmc.ncbi.nlm.nih.gov/articles/PMC12607051/)
- **Hokkaido.** Fukuda et al. followed new admissions of children aged 0–15 across 18 hospitals from July 2019, using antigen-confirmed cases for the original report. Their 795 RSV admissions cover July 2019 through February 2020. The study documents rising RSV admissions in the latter part of 2019 and a decline from the end of the year. The final Hokkaido series peaks in week 51 of 2019, but the published admission total crosses the panel endpoint and supplies no exact matched-window count. The earlier years are outside this study. [Fukuda et al., methods, Table 1 and Figure 1](https://www.jiac-j.com/article/S1341321X21002130/pdf)
- **Fukushima.** Hosoya et al. collected 2014–2019 hospitalization counts for RSV antigen-positive lower respiratory tract illness from 16 hospitals with paediatric inpatient facilities. Their separate local NESID analysis reports the timing shift from a December peak in 2014 to a September peak in 2017–2019. The final national workbooks for Fukushima peak at week 50 in 2014 and 37, 36 and 37 in 2017–2019 by cases per site. Hospital reports broadly track the local sentinel timing in the published figure. Their annual sentinel control is 2–18 cases lower than the pinned final release in every year, so retain both provenances. The public paper gives annual totals and a weekly figure. The underlying records are available by request according to the authors. [Hosoya et al., Figure 2 and Table 2](https://pmc.ncbi.nlm.nih.gov/articles/PMC12509787/)
- **Japan nationally.** Kitamura, Kimura and Kamigaki describe earlier season starts from fiscal 2016 in nationally aggregated clinical insurance diagnoses from April 2014 to March 2023. The study uses diagnosis codes and a rule for repeated claims. This is a separate input for seasonal timing. It shares eligibility and care-seeking influences with sentinel reports and does not supply matching prefecture-week data. [JIHS claims study, methods and Figure 2](https://id-info.jihs.go.jp/surveillance/iasr/IASR/Vol46/544/544r09.html)

| Fukushima year | Study sentinel reports | Final NESID reports | Final minus study | Study admissions / final reports |
| --- | ---: | ---: | ---: | ---: |
| 2014 | 2,523 | 2,530 | 7 | 1,140 / 2,530 (45.1%) |
| 2015 | 3,477 | 3,479 | 2 | 1,426 / 3,479 (41.0%) |
| 2016 | 2,535 | 2,553 | 18 | 998 / 2,553 (39.1%) |
| 2017 | 2,941 | 2,946 | 5 | 1,256 / 2,946 (42.6%) |
| 2018 | 3,103 | 3,113 | 10 | 1,148 / 3,113 (36.9%) |
| 2019 | 3,449 | 3,455 | 6 | 1,092 / 3,455 (31.6%) |

The last column compares separately collected counts with different inclusion criteria. The studies do not link people or establish which admissions also appear in the sentinel tables. This ratio is neither the probability that a notified child is hospitalized nor the fraction of infections reported.

## Observation implications and next evidence

Keep the weekly reported count and the designated site count as separate inputs. Use the hospital studies to check the direction and season of timing differences on overlapping windows and keep their count scale separate. The observed age shares support testing location-specific reporting scales and checking whether timing findings survive plausible age-composition differences. Annual age shares cannot supply weekly age weights. A weekly coverage adjustment needs linked participation or testing data from the designated network, preferably with age, facility type and catchment.

The MHLW National Database of Health Insurance Claims and Specific Health Checkups (NDB) Open Data catalogue lists clinical test billing counts by sex and age or provider prefecture from fiscal 2014, and a separate service-month table in the fiscal 2019 release. The qualitative RSV antigen billing code to check is `160117610`. These tables count billed services, and prefecture is the provider's location. Age and prefecture are separate marginals in the main tables. Fiscal 2019 includes January–March 2020. The original comparability audit read the catalogue and guide. Its direct request for the workbooks returned proxy CONNECT HTTP 403 with zero bytes. The later [verified billing subset](../../data/pilots/ndb-rsv-antigen/) pins the official workbook inputs and records extract coverage and suppression. [The proposed billing comparison](https://github.com/will-s-hart/rsv-seasonality/pull/59) tests the reported patterns at the published resolution. Weekly testing and catchment corrections require independent sentinel participation, testing and catchment evidence. [NDB catalogue](https://www.mhlw.go.jp/stf/seisakunitsuite/bunya/0000177182.html) · [FY2014 release](https://www.mhlw.go.jp/stf/seisakunitsuite/bunya/0000139390.html) · [FY2019 release, D検査](https://www.mhlw.go.jp/stf/seisakunitsuite/bunya/0000177221_00010.html) · [FY2019 guide, table 1-3](https://www.mhlw.go.jp/content/12400000/000821378.pdf#page=16) · [Billing code cross-reference, Table 3](https://pmc.ncbi.nlm.nih.gov/articles/PMC13158352/)

### Reproduce the pinned NESID comparison

Follow the [source audit retrieval](surveillance-audit-2013-2019.md#reproduce-the-tabulations), then run this from the repository root. The source audit also independently checks the national, area and week controls, including the 2015 53-week year. The routine below compares the selected prefectures and retains ties at the maximum weekly ratio of reports to designated sites.

```sh
PYTHONPATH=scripts python -B - <<'PY'
from fractions import Fraction
from pathlib import Path
from unicodedata import normalize

import check_surveillance_sources as audit

root = Path('data/raw/surveillance-audit')
audit.verify_inputs(root)
for year in audit.YEARS:
    with audit.workbook(root, year, '12-1') as (_, read_ages):
        ages = read_ages(audit.RSV, 55)
    audit.check_areas(ages[7:55], str(year))
    total_col, _ = audit.check_ages(ages, str(year))
    age_labels = [normalize('NFKC', str(label)) for label in ages[4]]
    age_bins = [i for i, label in enumerate(age_labels)
                if label in audit.AGE_LABELS and label != audit.AGE_TOTAL]
    under_two = [i for i, label in enumerate(age_labels) if label in audit.UNDER_TWO]
    assert len(under_two) == 3
    weeks, sites = audit.read_nesid_sites(root, year)
    with audit.workbook(root, year, '8-1') as (names, read_cases):
        rows = list(audit.nesid_week_counts(year, weeks, sites, names, read_cases))
    for area in (0, 1, 7, 47):
        age_row = ages[7 + area]
        count = sum(row[2][area] for row in rows)
        assert count == age_row[total_col] == sum(age_row[i] for i in age_bins)
        young = int(sum(age_row[i] for i in under_two))
        rates = [Fraction(cases[area], denominators[area])
                 for _, _, cases, denominators in rows]
        peak = max(rates)
        peak_weeks = [w for w, rate in enumerate(rates, start=1) if rate == peak]
        print(year, f'{area:02d}', young, count, f'{young / count:.1%}', peak_weeks)
PY
```
