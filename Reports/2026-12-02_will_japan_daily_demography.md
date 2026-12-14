# Daily Japan population and births for the pilot

2 December 2026 · Run starting commit `1c12d8c57f96e5c9898887b272c49446321777e8` · Branch parent `02ec1219ec166511154ca1d0bf672f0cfcbf71e3`

The runner recovered the 25 pinned Japan demographic inputs, validated 329 annual population rows and 3,948 monthly birth totals, and ran the daily adapter in both modes for Hokkaido and Okinawa. Linear versus flat extrapolation changes the initial population at the illustrative 2008 burn-in start by +2.76% and −2.05% respectively. The two modes agree on the birth rates. [Daily check and reproduction](../notes/audits/daily-demography-japan-pilot.md).

Independent rational arithmetic checked the four 4,047-row series, including terminal day starts, and all four input and output checksum records. This measures the effect on model inputs. Will can repeat the comparison on the audited US population and natality panels on department. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions).

## 6 December refresh

I fetched and verified all 11 population and 14 natality originals, rebuilt 329 prefecture-year populations and 3,948 birth months, and reproduced the two normalized source digests. Julia 1.11.2 ran both extrapolation modes for Hokkaido and Okinawa. An independent rational calculation matched 16,188 daily and terminal records and all four sidecars. The 2008 start is a sensitivity. The staged pilot uses its native dates, and the 2012 demographic supplement is a separate option. Will can assess the epidemiological opening after Torkel delivers verified continuous weather. [January-to-December source conventions and exact replay](../notes/audits/daily-demography-japan-pilot.md) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)
