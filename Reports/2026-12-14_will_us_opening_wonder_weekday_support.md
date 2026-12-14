# December 2012 weekend and weekday births in the US pilot regions

14 December 2026 · Starting main `48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The public CDC WONDER Natality 2007–2025 collection provides December 2012 weekend and weekday birth counts by maternal residence. Both regions’ totals agree with the pinned opening inputs. Since June 2022 the public Weekday field has grouped Saturday and Sunday together and Monday through Friday together. The available cells leave both the separate Sunday and Monday totals and the counts on 30 and 31 December unidentified in every pilot state and region. [WONDER request form](https://wonder.cdc.gov/natality-current.html) · [Weekday definition](https://wonder.cdc.gov/wonder/help/natality.html#Weekday) · [June 2022 change](https://wonder.cdc.gov/wonder/help/natality.html#Privacy-Policy-Updates) · [Opening input receipt](../data/pilots/demography/README.md#december-2012-opening-inputs)

| Maternal residence | Weekend births | Weekday births | December births | Weekend share |
| --- | ---: | ---: | ---: | ---: |
| HHS Region 1, CT, ME, MA, NH, RI, VT | 3,042 | 9,080 | 12,122 | 25.09% |
| HHS Region 5, IL, IN, MI, MN, OH, WI | 12,277 | 38,490 | 50,767 | 24.18% |
| 50 states and DC | 76,620 | 247,632 | 324,252 | 23.63% |

The 30th was one of five Sundays and the 31st was one of five Mondays in December 2012. The weekend total covers ten days and the weekday total covers 21. Even separate Sunday and Monday totals for the month would need a day-of-month breakdown for the two opening dates. The expanded natality collection begins in 2016. Will can request the 24 aggregate cells for 30–31 December 2012 and the twelve pilot states of maternal residence under the final-file scope, with late corrections documented. The earlier national weekday allocation remains a sensitivity based on a separate source. [Expanded collection](https://wonder.cdc.gov/natality-expanded-current.html) · [Prior weekday allocation](2026-12-12_will_us_december_2012_weekday_birth_allocation.md)

## Verification and reproduction

Query births for all characteristics, December 2012, with **State / Year / Month / Weekday**, **HHS Region / Year / Month / Weekday**, and **Year / Month / Weekday**. Select all maternal-residence locations, show totals, leave zero and suppressed values off, and export each result as TSV. Codes `1` and `2` denote Weekend and Weekday. The location is the mother’s legal residence recorded on the birth certificate. [Grouping options](https://wonder.cdc.gov/wonder/help/natality.html#Step1) · [Residence definition](https://wonder.cdc.gov/wonder/help/natality.html#Locations) · [Data-use terms](https://wonder.cdc.gov/datause.html)

The state and regional tables returned 102 and 20 detailed rows. The sums by category across all 51 state/DC and ten region results matched both national cells. The six-state sums matched each direct pilot region result in both categories. All twelve state totals matched the opening supplement independently. The national December total matched the prior public-use replay. [Pinned state inputs](../data/pilots/demography/opening-2012.csv) · [National public-use source and replay](2026-12-12_will_us_december_2012_weekday_birth_allocation.md#reproduction)

Python’s TSV reader and Awk independently extracted the detailed rows and produced matching digests. To reproduce each digest, skip the header, subtotals and footer. Use three comma-separated fields with LF endings, sorted lexicographically. Take the geography code as printed, or `US` for the national request, followed by the weekday category code and the integer count. Two state downloads had identical detailed records and capture-specific timestamps in the footer.

| Normalized detailed rows | SHA-256 |
| --- | --- |
| State / DC | `b8914b96a94310f4a0513de5faee957739ef1d23196a6e4d3d64991b79ddb6f4` |
| HHS region | `0f171d26ebbaf3811af835aa739b550f0cbe400db7a512641f4ef884fa58710f` |
| National | `ecbb9839e6a46d6ebe8e5eb2791b3845b99d861829007f659385f5c35cfaf0f9` |
