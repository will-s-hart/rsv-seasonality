# Minnesota adult RSV hospitalizations in the 2018 state and current federal records

14 December 2026 · [Starting main `e09df2bcfcd339fc39ca23af97e87169c451137b`](https://github.com/will-s-hart/rsv-seasonality/commit/e09df2bcfcd339fc39ca23af97e87169c451137b) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

A 2018 Minnesota Department of Health abstract is consistent with **60–62** adult admissions in its 1 October–30 April 2016–17 season, if its printed seasonal shares were rounded to the nearest whole percent. The current federal dashboard's complete-week path implies **59** under the previously tested seven-county population. Its terminal all-adult rate is compatible with **58–59** at that population. The state abstract was published in 2018. The current federal extract uses weekly intervals and can include later revisions. The underlying event dates, eligibility rules and revision records would establish whether the two sources cover the same admissions. [MDH conference abstract, Methods and Results](https://pmc.ncbi.nlm.nih.gov/articles/PMC6254302/) · [Federal rates](https://data.cdc.gov/api/views/29hc-w46k) · [Conditional weekly replay #328](https://github.com/will-s-hart/rsv-seasonality/pull/328)

## State abstract and federal comparison

The abstract reports 355 adult admissions across four seasons, with 42 in 2014–15 and 198 in 2017–18. The two intervening season counts sum to 115, and their printed shares are 15% and 17%. Only three integer pairs satisfy both shares under nearest-whole rounding. The abstract also gives a printed 19% aged 85 or older among the 198 admissions in 2017–18, which allows 37 or 38 over that full state reporting season. The federal 2017–18 data used here end on 30 December and give a conditional 51 all-adult and 10 age-85+ admissions to that date. The state and federal 2017–18 figures describe different spans. [State Results](https://pmc.ncbi.nlm.nih.gov/articles/PMC6254302/) · [Federal scope and replay](https://github.com/will-s-hart/rsv-seasonality/blob/2a5084a7725169b934e3f92c6dfcd550173481b6/Reports/2026-12-12_will_minnesota_rsvnet_cumulative_consistency.md)

| State 2015–16 count | State 2016–17 count | Difference from the federal 2016–17 conditional count |
| ---: | ---: | ---: |
| 53 | 62 | 3 |
| 54 | 61 | 2 |
| 55 | 60 | 1 |

The federal 2016–17 sequence starts with the week ending Saturday 8 October. On the Sunday–Saturday calendar, its first week starts 2 October, leaving 1 October outside the published weeks. The calendar's last federal row ends 6 May and includes only one day inside the abstract's season, 30 April. The 30 complete weeks through 29 April already give 59 under the candidate population. The 6 May edge adds zero conditional admissions in each of the seven disjoint adult age bands. This makes the final edge unable to account for the gap under that calculation. The original opening-day records, exact daily inclusion, cohort definitions and revision history remain open. [Week boundary audit](2026-12-09_will_rsvnet_week_month_boundaries.md) · [Population candidate](2026-12-12_will_minnesota_rsvnet_rate_denominator_compatibility.md)

The abstract describes 23 metro catchment hospitals serving adults. Four hospitals offered respiratory virus panels in 2014–15 and 2015–16, eight in the next two seasons, and 309 of the 355 admissions were reported by the four hospitals offering panels throughout. Those are hospital and cohort controls. The 2024 federal adult burden study separately names Minnesota in both early seasons and reports **NCHS Vintage 2020 bridged-race populations** for surveillance-area counties before October 2020. Its supplement gives participating states by season. The underlying county roster, denominator reference date and exact calculation for each dashboard row remain provider evidence. [State Results](https://pmc.ncbi.nlm.nih.gov/articles/PMC6254302/) · [Federal adult study, Methods](https://pmc.ncbi.nlm.nih.gov/articles/PMC11561688/) · [Federal supplement, eTable 1](https://pmc-oa-opendata.s3.amazonaws.com/PMC11561688.1/jamanetwopen-e2444756-s001.pdf#page=2)

Will can ask MDH and RESP-NET for the 2016–17 adult season totals in the original and currently released editions, the event-date and surveillance inclusion rules around 1 October and 30 April, and the season-specific hospital and residence rosters. The exact applied vintage, publication rounding and revision history for the four #328 age-specific cumulative cells still require RESP-NET confirmation. The 2018–19 timing outcomes are reserved for the separate review. [Draft #328](https://github.com/will-s-hart/rsv-seasonality/pull/328) · [Prespecified timing comparison](../notes/audits/rsvnet-common-winter-protocol.md)

## Verification and reproduction

The 14 December retrieval matched eight content controls across the state abstract's PDF and JATS XML, including the aggregate counts, shares and hospital panel counts. The ordered federal rate extract matched the existing pin byte for byte. Replaying the cumulative audit at its published draft head gave receipt SHA-256 `f1b251e39a8c4bd851cceb3ec2af50b408e2185ae35f22ed348a5d74e363cd9a`. Separately, a streamed AWK tabulation and rational calculation recovered 14 disjoint age-season populations and 308 weekly admission counts. The age-resolved path verifies both edge weeks, the 59 and 51 adult counts and the December 2017 age-85+ count of 10.

| Retrieved public source | SHA-256 |
| --- | --- |
| [MDH 2018 abstract PDF](https://pmc-oa-opendata.s3.amazonaws.com/PMC6254302.1/PMC6254302.1.pdf) | `e1dc6cb3e29015b757ce2ddd109c117973146ddc4df0d3d751764a7a50b34180` |
| [MDH 2018 abstract JATS XML](https://pmc-oa-opendata.s3.amazonaws.com/PMC6254302.1/PMC6254302.1.xml) | `cae780b9bc51ac2d45347e4eef2475f41aacd81b9464c45c9eb6ffceb1872b2a` |
| [Federal 2024 adult study JATS XML](https://pmc-oa-opendata.s3.amazonaws.com/PMC11561688.1/PMC11561688.1.xml) | `2f27d382d2d548963499c8f15afc97290a906563d78d2a0d7206ba9f175e2d16` |
| [Federal 2024 adult study supplement](https://pmc-oa-opendata.s3.amazonaws.com/PMC11561688.1/jamanetwopen-e2444756-s001.pdf) | `be9d940b5b5a003f696275a818475969a78d26c7dd0458d585f598d89fc86604` |
| [Ordered pre-2018 federal rate query](2026-12-12_will_minnesota_rsvnet_rate_denominator_compatibility.md#reproduction) | `0d4c959b3deabe9abb1a3097603247e03d36f6d3cb7b27ad3ca02766729ecbb2` |
| [NCHS Vintage 2020 population ZIP](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/nvss/bridged_race/pcen_v2020_y1020_txt.zip) | `ae210ca9fb2ceb61d690381fbc4ad50119144c131fa0b25b802069e7346201e3` |

Reproduce the conditional federal counts from the [pinned draft](https://github.com/will-s-hart/rsv-seasonality/blob/2a5084a7725169b934e3f92c6dfcd550173481b6/Reports/2026-12-12_will_minnesota_rsvnet_cumulative_consistency.md#reproduction). For the independent leaf-week comparison, sum single-year populations on the seven county keys and the seven disjoint age groups. Join those population totals to the two season prefixes in the pinned extract and enumerate integer counts with an absolute error of at most 0.05 per 100,000 from the printed weekly rate. Include both endpoints for each rounding test. The arithmetic for the published state shares and the federal terminal adult display can be replayed without the underlying source files.

```python
from fractions import Fraction

def compatible(count, total, percent):
    return abs(Fraction(100 * count, total) - percent) <= Fraction(1, 2)

pairs = [(n, 115 - n) for n in range(116)
         if compatible(n, 355, 15) and compatible(115 - n, 355, 17)]
assert pairs == [(53, 62), (54, 61), (55, 60)]
assert [n for n in range(199) if compatible(n, 198, 19)] == [37, 38]

population = 2_346_630
rate = Fraction("2.5")
assert [n for n in range(120)
        if abs(Fraction(100_000 * n, population) - rate) <= Fraction("0.05")] == [58, 59]
```
